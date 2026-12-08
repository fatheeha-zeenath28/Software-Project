import { Injectable } from '@nestjs/common';
import { ActivityType, Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class ActivityService {
  constructor(private readonly prisma: PrismaService) {}

  async log(userId: number, type: ActivityType, refId: number | null, title: string, meta?: Prisma.InputJsonValue) {
    const since = new Date(Date.now() - 10 * 60 * 1000);
    const duplicate = await this.prisma.learningActivity.findFirst({
      where: { userId, type, refId, createdAt: { gte: since } }, select: { id: true },
    });
    if (duplicate) return duplicate;
    return this.prisma.learningActivity.create({ data: { userId, type, refId, title, ...(meta ? { meta } : {}) } });
  }

  findMine(userId: number, limit: number, type?: ActivityType) {
    return this.prisma.learningActivity.findMany({
      where: { userId, ...(type ? { type } : {}) }, orderBy: { createdAt: 'desc' }, take: limit,
    });
  }
}
