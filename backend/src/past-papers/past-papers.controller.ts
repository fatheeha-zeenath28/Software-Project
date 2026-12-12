import {
  BadRequestException, Body, Controller, Delete, Get, Param, ParseIntPipe, Patch, Post, Query,
} from '@nestjs/common';
import { ApiQuery, ApiTags } from '@nestjs/swagger';
import { PaperType, Role } from '@prisma/client';
import { Roles } from '../common/auth/roles.decorator';
import { AuthUser, CurrentUser } from '../common/auth/current-user.decorator';
import { PastPapersService } from './past-papers.service';
import { CreatePastPaperDto } from './dto/create-past-paper.dto';
import { UpdatePastPaperDto } from './dto/update-past-paper.dto';

const toInt = (v?: string) => (v && /^\d+$/.test(v) ? Number(v) : undefined);

@ApiTags('Past papers')
@Controller('past-papers')
export class PastPapersController {
  constructor(private readonly papers: PastPapersService) {}

  @Roles(Role.ADMIN)
  @Post()
  create(@Body() dto: CreatePastPaperDto) {
    return this.papers.create(dto);
  }

  @ApiQuery({ name: 'subjectId', required: false, type: Number })
  @ApiQuery({ name: 'year', required: false, type: Number })
  @ApiQuery({ name: 'paperType', required: false, enum: PaperType })
  @ApiQuery({ name: 'topicId', required: false, type: Number })
  @ApiQuery({ name: 'search', required: false })
  @Get()
  findAll(
    @CurrentUser() user: AuthUser,
    @Query('subjectId') subjectId?: string,
    @Query('year') year?: string,
    @Query('paperType') paperType?: string,
    @Query('topicId') topicId?: string,
    @Query('search') search?: string,
  ) {
    if (paperType && !Object.values(PaperType).includes(paperType as PaperType)) {
      throw new BadRequestException(`paperType must be one of ${Object.keys(PaperType).join(', ')}`);
    }
    return this.papers.findAll(
      {
        subjectId: toInt(subjectId),
        year: toInt(year),
        paperType: paperType as PaperType | undefined,
        topicId: toInt(topicId),
        search: search?.trim() || undefined,
      },
      user,
    );
  }

  // Must stay above ':id', or Nest would read "years" as an id.
  @Get('years')
  years(@CurrentUser() user: AuthUser) {
    return this.papers.years(user);
  }

  @Get(':id')
  findOne(@Param('id', ParseIntPipe) id: number, @CurrentUser() user: AuthUser) {
    return this.papers.findOne(id, user);
  }

  @ApiQuery({ name: 'part', required: false, enum: ['paper', 'scheme'] })
  @ApiQuery({ name: 'download', required: false, type: Boolean })
  @Get(':id/file-url')
  fileUrl(
    @Param('id', ParseIntPipe) id: number,
    @CurrentUser() user: AuthUser,
    @Query('part') part = 'paper',
    @Query('download') download?: string,
  ) {
    if (part !== 'paper' && part !== 'scheme') throw new BadRequestException('part must be paper or scheme');
    return this.papers.fileUrl(id, part, download === 'true', user);
  }

  @Roles(Role.ADMIN)
  @Patch(':id')
  update(@Param('id', ParseIntPipe) id: number, @Body() dto: UpdatePastPaperDto) {
    return this.papers.update(id, dto);
  }

  @Roles(Role.ADMIN)
  @Delete(':id')
  remove(@Param('id', ParseIntPipe) id: number) {
    return this.papers.remove(id);
  }
}