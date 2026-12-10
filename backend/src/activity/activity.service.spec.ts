import { ActivityType, Role } from '@prisma/client';
import { ActivityService } from './activity.service';

describe('ActivityService', () => {
  it('suppresses a duplicate event for the same user, type and reference', async () => {
    const prisma: any = {
      learningActivity: {
        findFirst: jest
          .fn()
          .mockResolvedValueOnce(null)
          .mockResolvedValueOnce({ id: 17 }),
        create: jest.fn().mockResolvedValue({ id: 17 }),
      },
    };
    const service = new ActivityService(prisma, {} as any);
    await service.log(3, ActivityType.LESSON_VIEW, 12, 'Lesson');
    const duplicate = await service.log(
      3,
      ActivityType.LESSON_VIEW,
      12,
      'Lesson',
    );
    expect(duplicate).toEqual({ id: 17 });
    expect(prisma.learningActivity.create).toHaveBeenCalledTimes(1);
    expect(
      prisma.learningActivity.findFirst.mock.calls[1][0].where,
    ).toMatchObject({ userId: 3, type: ActivityType.LESSON_VIEW, refId: 12 });
  });

  it('logs and returns a signed resource download', async () => {
    const prisma: any = {
      resource: {
        findUnique: jest
          .fn()
          .mockResolvedValue({
            id: 5,
            title: 'Notes',
            storageKey: 'resources/notes.pdf',
            fileName: 'notes.pdf',
            isPublished: true,
            isDownloadable: true,
          }),
      },
      learningActivity: {
        findFirst: jest.fn().mockResolvedValue(null),
        create: jest.fn().mockResolvedValue({}),
      },
    };
    const storage: any = {
      getDownloadUrl: jest
        .fn()
        .mockResolvedValue({ url: 'signed', expiresIn: 3600 }),
    };
    const service = new ActivityService(prisma, storage);
    await expect(
      service.downloadResource(5, {
        id: 3,
        role: Role.STUDENT,
        fullName: 'Student',
      }),
    ).resolves.toEqual({ url: 'signed', expiresIn: 3600 });
    expect(prisma.learningActivity.create.mock.calls[0][0].data).toMatchObject({
      type: ActivityType.RESOURCE_DOWNLOAD,
      refId: 5,
    });
    expect(storage.getDownloadUrl).toHaveBeenCalledWith(
      'resources/notes.pdf',
      'notes.pdf',
    );
  });
});
