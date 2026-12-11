import { Injectable } from '@nestjs/common';
import { Role } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';

type RecentType = 'LESSON' | 'VIDEO' | 'RESOURCE' | 'PAST_PAPER';

@Injectable()
export class StatsService {
  constructor(private readonly prisma: PrismaService) {}

  async overview() {
    const db = this.prisma;
    const [students, teachers, subjects, courses, classes, lessons, videos, resources, pastPapers] =
      await Promise.all([
        db.user.count({ where: { role: Role.STUDENT, isActive: true } }),
        db.user.count({ where: { role: Role.TEACHER, isActive: true } }),
        db.subject.count(),
        db.course.count(),
        db.classGroup.count(),
        db.lesson.count(),
        db.video.count(),
        db.resource.count(),
        db.pastPaper.count(),
      ]);

    const pick = { id: true, title: true, createdAt: true } as const;
    const [newLessons, newVideos, newResources, newPapers] = await Promise.all([
      db.lesson.findMany({ select: pick, orderBy: { createdAt: 'desc' }, take: 5 }),
      db.video.findMany({ select: pick, orderBy: { createdAt: 'desc' }, take: 5 }),
      db.resource.findMany({ select: pick, orderBy: { createdAt: 'desc' }, take: 5 }),
      db.pastPaper.findMany({ select: pick, orderBy: { createdAt: 'desc' }, take: 5 }),
    ]);

    const tag = (type: RecentType) => (r: { id: number; title: string; createdAt: Date }) => ({ ...r, type });
    const recent = [
      ...newLessons.map(tag('LESSON')),
      ...newVideos.map(tag('VIDEO')),
      ...newResources.map(tag('RESOURCE')),
      ...newPapers.map(tag('PAST_PAPER')),
    ]
      .sort((a, b) => b.createdAt.getTime() - a.createdAt.getTime())
      .slice(0, 8);

    return {
      counts: { students, teachers, subjects, courses, classes, lessons, videos, resources, pastPapers },
      recent,
    };
  }
}