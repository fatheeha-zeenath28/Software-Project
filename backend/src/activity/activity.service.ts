import { Injectable, NotFoundException } from '@nestjs/common';
import { ActivityType, Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AuthUser } from '../common/auth/current-user.decorator';
import { Role } from '@prisma/client';
import { StorageService } from '../storage/storage.service';

@Injectable()
export class ActivityService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly storage: StorageService,
  ) {}

  async log(
    userId: number,
    type: ActivityType,
    refId: number | null,
    title: string,
    meta?: Prisma.InputJsonValue,
  ) {
    const since = new Date(Date.now() - 10 * 60 * 1000);
    const duplicate = await this.prisma.learningActivity.findFirst({
      where: { userId, type, refId, createdAt: { gte: since } },
      select: { id: true },
    });
    if (duplicate) return duplicate;
    return this.prisma.learningActivity.create({
      data: { userId, type, refId, title, ...(meta ? { meta } : {}) },
    });
  }

  findMine(userId: number, limit: number, type?: ActivityType) {
    return this.prisma.learningActivity.findMany({
      where: { userId, ...(type ? { type } : {}) },
      orderBy: { createdAt: 'desc' },
      take: limit,
    });
  }

  async downloadResource(id: number, user: AuthUser) {
    const resource = await this.prisma.resource.findUnique({ where: { id } });
    if (!resource || (user.role === Role.STUDENT && !resource.isPublished))
      throw new NotFoundException('Resource not found');
    if (!resource.isDownloadable)
      throw new NotFoundException('Resource is not downloadable');
    await this.log(user.id, ActivityType.RESOURCE_DOWNLOAD, id, resource.title);
    return this.storage.getDownloadUrl(resource.storageKey, resource.fileName);
  }

  async viewPastPaper(id: number, user: AuthUser) {
    const paper = await this.prisma.pastPaper.findUnique({ where: { id } });
    if (!paper || (user.role === Role.STUDENT && !paper.isPublished))
      throw new NotFoundException('Past paper not found');
    await this.log(user.id, ActivityType.PAST_PAPER_VIEW, id, paper.title);
    return this.storage.getDownloadUrl(paper.paperKey, `${paper.title}.pdf`);
  }
}
