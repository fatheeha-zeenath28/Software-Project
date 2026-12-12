import {
  BadRequestException,
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseIntPipe,
  Patch,
  Post,
  Query,
} from '@nestjs/common';
import { ApiQuery, ApiTags } from '@nestjs/swagger';
import { ResourceType, Role } from '@prisma/client';
import { AuthUser, CurrentUser } from '../common/auth/current-user.decorator';
import { Roles } from '../common/auth/roles.decorator';
import { CreateResourceDto } from './dto/create-resource.dto';
import { UpdateResourceDto } from './dto/update-resource.dto';
import { ResourcesService } from './resources.service';

@ApiTags('Resources')
@Controller('resources')
export class ResourcesController {
  constructor(private readonly resources: ResourcesService) {}

  @Roles(Role.TEACHER, Role.ADMIN)
  @Post()
  create(@Body() dto: CreateResourceDto, @CurrentUser() user: AuthUser) {
    return this.resources.create(dto, user);
  }

  @ApiQuery({ name: 'subjectId', required: false, type: Number })
  @ApiQuery({ name: 'topicId', required: false, type: Number })
  @ApiQuery({ name: 'type', required: false, enum: ResourceType })
  @ApiQuery({ name: 'search', required: false })
  @ApiQuery({ name: 'mine', required: false, type: Boolean })
  @Get()
  findAll(
    @CurrentUser() user: AuthUser,
    @Query('subjectId') subjectId?: string,
    @Query('topicId') topicId?: string,
    @Query('type') type?: string,
    @Query('search') search?: string,
    @Query('mine') mine?: string,
  ) {
    if (type && !Object.values(ResourceType).includes(type as ResourceType))
      throw new BadRequestException(`type must be one of ${Object.values(ResourceType).join(', ')}`);
    return this.resources.findAll(user, {
      subjectId: subjectId ? Number(subjectId) : undefined,
      topicId: topicId ? Number(topicId) : undefined,
      type: type as ResourceType | undefined,
      search: search?.trim() || undefined,
      mine: mine === 'true',
    });
  }

  // Must stay ABOVE @Get(':id'), otherwise "bookmarks" is parsed as an id and fails with 400.
  @Roles(Role.STUDENT)
  @Get('bookmarks/me')
  myBookmarks(@CurrentUser() user: AuthUser) {
    return this.resources.myBookmarks(user);
  }

  @Get(':id')
  findOne(@Param('id', ParseIntPipe) id: number, @CurrentUser() user: AuthUser) {
    return this.resources.findOne(id, user);
  }

  @ApiQuery({ name: 'download', required: false, type: Boolean })
  @Get(':id/file-url')
  fileUrl(
    @Param('id', ParseIntPipe) id: number,
    @CurrentUser() user: AuthUser,
    @Query('download') download?: string,
  ) {
    return this.resources.fileUrl(id, user, download === 'true');
  }

  @Roles(Role.TEACHER, Role.ADMIN)
  @Patch(':id')
  update(
    @Param('id', ParseIntPipe) id: number,
    @Body() dto: UpdateResourceDto,
    @CurrentUser() user: AuthUser,
  ) {
    return this.resources.update(id, dto, user);
  }

  @Roles(Role.TEACHER, Role.ADMIN)
  @Delete(':id')
  remove(@Param('id', ParseIntPipe) id: number, @CurrentUser() user: AuthUser) {
    return this.resources.remove(id, user);
  }

  @Roles(Role.STUDENT)
  @Post(':id/bookmark')
  bookmark(@Param('id', ParseIntPipe) id: number, @CurrentUser() user: AuthUser) {
    return this.resources.bookmark(id, user);
  }

  @Roles(Role.STUDENT)
  @Delete(':id/bookmark')
  unbookmark(@Param('id', ParseIntPipe) id: number, @CurrentUser() user: AuthUser) {
    return this.resources.unbookmark(id, user);
  }
}