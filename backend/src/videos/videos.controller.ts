import { Body, Controller, Delete, Get, Param, ParseIntPipe, Patch, Post, Query } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { Role } from '@prisma/client';
import { AuthUser, CurrentUser } from '../common/auth/current-user.decorator';
import { Roles } from '../common/auth/roles.decorator';
import { CreateVideoDto } from './dto/create-video.dto';
import { UpdateVideoDto } from './dto/update-video.dto';
import { VideoProgressDto } from './dto/video-progress.dto';
import { VideosService } from './videos.service';

@ApiTags('Videos')
@Controller('videos')
export class VideosController {
  constructor(private readonly videos: VideosService) {}
  @Roles(Role.TEACHER, Role.ADMIN) @Post() create(@Body() dto: CreateVideoDto, @CurrentUser() user: AuthUser) { return this.videos.create(dto, user); }
  @Get() findAll(@CurrentUser() user: AuthUser, @Query('subjectId') subjectId?: string, @Query('topicId') topicId?: string, @Query('lessonId') lessonId?: string, @Query('mine') mine?: string) {
    return this.videos.findAll(user, { subjectId: subjectId ? Number(subjectId) : undefined, topicId: topicId ? Number(topicId) : undefined, lessonId: lessonId ? Number(lessonId) : undefined, mine: mine === 'true' });
  }
  @Get(':id') findOne(@Param('id', ParseIntPipe) id: number, @CurrentUser() user: AuthUser) { return this.videos.findOne(id, user); }
  @Get(':id/stream-url') stream(@Param('id', ParseIntPipe) id: number, @CurrentUser() user: AuthUser) { return this.videos.streamUrl(id, user); }
  @Roles(Role.TEACHER, Role.ADMIN) @Patch(':id') update(@Param('id', ParseIntPipe) id: number, @Body() dto: UpdateVideoDto, @CurrentUser() user: AuthUser) { return this.videos.update(id, dto, user); }
  @Roles(Role.TEACHER, Role.ADMIN) @Delete(':id') remove(@Param('id', ParseIntPipe) id: number, @CurrentUser() user: AuthUser) { return this.videos.remove(id, user); }
  @Post(':id/progress') progress(@Param('id', ParseIntPipe) id: number, @Body() dto: VideoProgressDto, @CurrentUser() user: AuthUser) { return this.videos.recordProgress(id, dto, user); }
  @Get(':id/progress/me') myProgress(@Param('id', ParseIntPipe) id: number, @CurrentUser() user: AuthUser) { return this.videos.myProgress(id, user); }
}
