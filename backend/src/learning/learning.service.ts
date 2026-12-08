import { ForbiddenException, Injectable } from '@nestjs/common';
import { ActivityType, Role } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AuthUser } from '../common/auth/current-user.decorator';

@Injectable()
export class LearningService {
  constructor(private readonly prisma: PrismaService) {}
  private ensureStudent(user: AuthUser) { if (user.role !== Role.STUDENT) throw new ForbiddenException('This endpoint is for students'); }
  async continueLearning(user: AuthUser) {
    this.ensureStudent(user);
    const progress = await this.prisma.videoProgress.findFirst({
      where: { userId: user.id, completedAt: null, video: { isPublished: true } },
      include: { video: { include: { lesson: true, topic: true, subject: true } } },
      orderBy: { updatedAt: 'desc' },
    });
    if (!progress) return null;
    const { video, ...savedProgress } = progress;
    return { ...video, progress: savedProgress };
  }
  async summary(user: AuthUser) {
    this.ensureStudent(user);
    const [videosCompleted, lessonsViewed, resourcesDownloaded, pastPapersViewed] = await Promise.all([
      this.prisma.videoProgress.count({ where: { userId: user.id, completedAt: { not: null } } }),
      this.prisma.learningActivity.count({ where: { userId: user.id, type: ActivityType.LESSON_VIEW } }),
      this.prisma.learningActivity.count({ where: { userId: user.id, type: ActivityType.RESOURCE_DOWNLOAD } }),
      this.prisma.learningActivity.count({ where: { userId: user.id, type: ActivityType.PAST_PAPER_VIEW } }),
    ]);
    return { videosCompleted, lessonsViewed, resourcesDownloaded, pastPapersViewed };
  }
}
