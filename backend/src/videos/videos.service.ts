import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { ActivityType, Prisma, Role } from '@prisma/client';
import { ConfigService } from '@nestjs/config';
import { PrismaService } from '../prisma/prisma.service';
import { StorageService } from '../storage/storage.service';
import { AuthUser } from '../common/auth/current-user.decorator';
import { ActivityService } from '../activity/activity.service';
import { CreateVideoDto } from './dto/create-video.dto';
import { UpdateVideoDto } from './dto/update-video.dto';
import { VideoProgressDto } from './dto/video-progress.dto';

@Injectable()
export class VideosService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly storage: StorageService,
    private readonly activity: ActivityService,
    private readonly config: ConfigService,
  ) {}
  private readonly include = {
    topic: { select: { id: true, title: true } },
    lesson: { select: { id: true, title: true } },
    subject: { select: { id: true, name: true } },
    teacher: { select: { id: true, fullName: true } },
  } satisfies Prisma.VideoInclude;
  private async visibleOrFail(id: number, user: AuthUser) {
    const video = await this.prisma.video.findUnique({
      where: { id },
      include: this.include,
    });
    if (!video || (user.role === Role.STUDENT && !video.isPublished))
      throw new NotFoundException(`Video ${id} not found`);
    return video;
  }
  private async ownedOrFail(id: number, user: AuthUser) {
    const video = await this.visibleOrFail(id, user);
    if (user.role === Role.TEACHER && video.teacherId !== user.id)
      throw new ForbiddenException('You can only change your own videos');
    return video;
  }
  async create(dto: CreateVideoDto, user: AuthUser) {
    const topic = await this.prisma.topic.findUnique({
      where: { id: dto.topicId },
    });
    if (!topic) throw new BadRequestException('Topic does not exist');
    if (dto.lessonId) {
      const lesson = await this.prisma.lesson.findUnique({
        where: { id: dto.lessonId },
      });
      if (!lesson || lesson.topicId !== topic.id)
        throw new BadRequestException(
          'Lesson must belong to the selected topic',
        );
    }
    const file = await this.storage.verifyUpload('video', dto.storageKey);
    return this.prisma.video.create({
      data: {
        ...dto,
        subjectId: topic.subjectId,
        teacherId: user.id,
        mimeType: file.mimeType,
        sizeBytes: file.sizeBytes,
      },
      include: this.include,
    });
  }
  async findAll(
    user: AuthUser,
    filter: {
      subjectId?: number;
      topicId?: number;
      lessonId?: number;
      mine: boolean;
    },
  ) {
    const videos = await this.prisma.video.findMany({
      where: {
        ...(user.role === Role.STUDENT ? { isPublished: true } : {}),
        ...(filter.subjectId ? { subjectId: filter.subjectId } : {}),
        ...(filter.topicId ? { topicId: filter.topicId } : {}),
        ...(filter.lessonId ? { lessonId: filter.lessonId } : {}),
        ...(filter.mine && user.role === Role.TEACHER
          ? { teacherId: user.id }
          : {}),
      },
      include: {
        ...this.include,
        progress: {
          where: { userId: user.id },
          select: {
            lastPositionSeconds: true,
            watchedSeconds: true,
            completionPercent: true,
            completedAt: true,
          },
        },
      },
      orderBy: { createdAt: 'desc' },
    });
    return videos.map(({ progress, ...video }) => ({
      ...video,
      myProgress: progress[0] ?? null,
    }));
  }
  findOne(id: number, user: AuthUser) {
    return this.visibleOrFail(id, user);
  }
  async streamUrl(id: number, user: AuthUser) {
    const video = await this.visibleOrFail(id, user);
    return this.storage.getDownloadUrl(video.storageKey);
  }
  async update(id: number, dto: UpdateVideoDto, user: AuthUser) {
    const existing = await this.ownedOrFail(id, user);
    let subjectId = existing.subjectId;
    if (dto.topicId) {
      const topic = await this.prisma.topic.findUnique({
        where: { id: dto.topicId },
      });
      if (!topic) throw new BadRequestException('Topic does not exist');
      subjectId = topic.subjectId;
    }
    const nextTopicId = dto.topicId ?? existing.topicId;
    const nextLessonId =
      dto.lessonId !== undefined
        ? dto.lessonId
        : dto.topicId !== undefined
          ? existing.lessonId
          : undefined;
    if (nextLessonId) {
      const lesson = await this.prisma.lesson.findUnique({
        where: { id: nextLessonId },
      });
      if (!lesson || lesson.topicId !== nextTopicId)
        throw new BadRequestException(
          'Lesson must belong to the selected topic',
        );
    }
    return this.prisma.video.update({
      where: { id },
      data: { ...dto, subjectId },
      include: this.include,
    });
  }
  async remove(id: number, user: AuthUser) {
    const video = await this.ownedOrFail(id, user);
    await this.storage.delete(video.storageKey);
    await this.prisma.video.delete({ where: { id } });
    return { deleted: true, id };
  }
  async myProgress(id: number, user: AuthUser) {
    await this.visibleOrFail(id, user);
    return this.prisma.videoProgress.findUnique({
      where: { userId_videoId: { userId: user.id, videoId: id } },
    });
  }
  async recordProgress(id: number, dto: VideoProgressDto, user: AuthUser) {
    if (user.role !== Role.STUDENT)
      throw new ForbiddenException(
        'Only students can record playback progress',
      );
    const video = await this.visibleOrFail(id, user);
    let sessionId = dto.sessionId;
    if (dto.event === 'START') {
      const session = await this.prisma.videoSession.create({
        data: { userId: user.id, videoId: id },
      });
      sessionId = session.id;
      await this.activity.log(
        user.id,
        ActivityType.VIDEO_START,
        id,
        video.title,
      );
    } else if (sessionId) {
      const session = await this.prisma.videoSession.findFirst({
        where: { id: sessionId, userId: user.id, videoId: id, endedAt: null },
      });
      if (!session)
        throw new BadRequestException('Invalid or ended playback session');
    }
    if (!sessionId)
      throw new BadRequestException('sessionId is required after START');
    const now = new Date();
    const current = await this.prisma.videoProgress.findUnique({
      where: { userId_videoId: { userId: user.id, videoId: id } },
    });
    const secondsSince = current?.lastEventAt
      ? (now.getTime() - current.lastEventAt.getTime()) / 1000
      : 0;
    const positionDelta = Math.max(
      0,
      dto.positionSeconds -
        (current?.lastPositionSeconds ?? dto.positionSeconds),
    );
    const positionAdvanced = positionDelta > 0;
    const eventTooSoon = dto.event !== 'START' && secondsSince < 5;
    const credited =
      dto.event === 'START' || eventTooSoon || !positionAdvanced
        ? 0
        : Math.min(20, Math.max(0, Math.floor(secondsSince)), positionDelta);
    const watchedSeconds = (current?.watchedSeconds ?? 0) + credited;
    const completionPercent =
      video.durationSeconds > 0
        ? Math.min(
            100,
            Math.floor((watchedSeconds / video.durationSeconds) * 100),
          )
        : 0;
    const threshold = Number(
      this.config.get('VIDEO_COMPLETION_THRESHOLD') ?? 0.9,
    );
    const newlyCompleted =
      !current?.completedAt &&
      video.durationSeconds > 0 &&
      watchedSeconds / video.durationSeconds >= threshold;
    const progress = await this.prisma.videoProgress.upsert({
      where: { userId_videoId: { userId: user.id, videoId: id } },
      create: {
        userId: user.id,
        videoId: id,
        lastPositionSeconds: dto.positionSeconds,
        watchedSeconds,
        completionPercent,
        lastEventAt: now,
        ...(newlyCompleted ? { completedAt: now } : {}),
      },
      update: {
        lastPositionSeconds: dto.positionSeconds,
        watchedSeconds,
        completionPercent,
        // Short advancing heartbeats do not move the timer anchor, so frequent
        // requests cannot starve the 5-second window. Stationary events always
        // move it, preventing paused time from being credited after playback resumes.
        ...(dto.event === 'START' || !eventTooSoon || !positionAdvanced
          ? { lastEventAt: now }
          : {}),
        ...(newlyCompleted ? { completedAt: now } : {}),
      },
    });
    if (credited > 0)
      await this.prisma.videoSession.update({
        where: { id: sessionId },
        data: { watchedSeconds: { increment: credited } },
      });
    if (dto.event === 'END')
      await this.prisma.videoSession.update({
        where: { id: sessionId },
        data: { endedAt: now },
      });
    if (newlyCompleted)
      await this.activity.log(
        user.id,
        ActivityType.VIDEO_COMPLETE,
        id,
        video.title,
      );
    return {
      sessionId,
      lastPositionSeconds: progress.lastPositionSeconds,
      completionPercent: progress.completionPercent,
      completed: Boolean(progress.completedAt),
    };
  }
}
