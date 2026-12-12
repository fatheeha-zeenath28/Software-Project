import { ForbiddenException } from '@nestjs/common';
import { Role } from '@prisma/client';
import { LearningService } from './learning.service';

describe('LearningService', () => {
  it('returns all four student summary counts', async () => {
    const prisma: any = {
      videoProgress: { count: jest.fn().mockResolvedValue(4) },
      learningActivity: {
        count: jest
          .fn()
          .mockResolvedValueOnce(5)
          .mockResolvedValueOnce(2)
          .mockResolvedValueOnce(3),
      },
    };
    const service = new LearningService(prisma);
    await expect(
      service.summary({ id: 3, role: Role.STUDENT, fullName: 'Student' }),
    ).resolves.toEqual({
      videosCompleted: 4,
      lessonsViewed: 5,
      resourcesDownloaded: 2,
      pastPapersViewed: 3,
    });
  });

  it('restricts student learning summaries to students', async () => {
    const service = new LearningService({} as any);
    await expect(
      service.summary({ id: 2, role: Role.TEACHER, fullName: 'Teacher' }),
    ).rejects.toBeInstanceOf(ForbiddenException);
  });

  it('returns the most recently updated unfinished published video for continuing', async () => {
    const progress = {
      userId: 3,
      videoId: 11,
      lastPositionSeconds: 37,
      completedAt: null,
      video: { id: 11, title: 'Relational databases', isPublished: true },
    };
    const prisma: any = {
      videoProgress: { findFirst: jest.fn().mockResolvedValue(progress) },
    };
    const service = new LearningService(prisma);

    await expect(
      service.continueLearning({
        id: 3,
        role: Role.STUDENT,
        fullName: 'Student',
      }),
    ).resolves.toEqual({
      id: 11,
      title: 'Relational databases',
      isPublished: true,
      progress: {
        userId: 3,
        videoId: 11,
        lastPositionSeconds: 37,
        completedAt: null,
      },
    });
    expect(prisma.videoProgress.findFirst.mock.calls[0][0].orderBy).toEqual({
      updatedAt: 'desc',
    });
  });
});
