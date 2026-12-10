import { ForbiddenException } from '@nestjs/common';
import { Role } from '@prisma/client';
import { VideosService } from './videos.service';

describe('VideosService permissions and storage integration', () => {
  const teacher = { id: 2, role: Role.TEACHER, fullName: 'Teacher' };
  const ownVideo = {
    id: 7,
    teacherId: 2,
    subjectId: 4,
    topicId: 9,
    lessonId: null,
    storageKey: 'videos/lesson.mp4',
    isPublished: true,
  };

  it('verifies the upload and infers the subject from the topic when creating a video', async () => {
    const prisma: any = {
      topic: {
        findUnique: jest.fn().mockResolvedValue({ id: 9, subjectId: 4 }),
      },
      video: { create: jest.fn().mockResolvedValue({ id: 7 }) },
    };
    const storage: any = {
      verifyUpload: jest
        .fn()
        .mockResolvedValue({ sizeBytes: 12, mimeType: 'video/mp4' }),
    };
    const service = new VideosService(prisma, storage, {} as any, {} as any);
    await expect(
      service.create(
        {
          title: 'Lesson',
          topicId: 9,
          storageKey: 'videos/lesson.mp4',
          durationSeconds: 10,
        },
        teacher,
      ),
    ).resolves.toEqual({ id: 7 });
    expect(storage.verifyUpload).toHaveBeenCalledWith(
      'video',
      'videos/lesson.mp4',
    );
    expect(prisma.video.create.mock.calls[0][0].data).toMatchObject({
      subjectId: 4,
      teacherId: 2,
      mimeType: 'video/mp4',
      sizeBytes: 12,
    });
  });

  it('prevents a teacher from editing another teacher’s video', async () => {
    const prisma: any = {
      video: {
        findUnique: jest.fn().mockResolvedValue({ ...ownVideo, teacherId: 12 }),
        update: jest.fn(),
      },
    };
    const service = new VideosService(prisma, {} as any, {} as any, {} as any);
    await expect(
      service.update(7, { title: 'Hijacked' }, teacher),
    ).rejects.toBeInstanceOf(ForbiddenException);
    expect(prisma.video.update).not.toHaveBeenCalled();
  });

  it('deletes the R2 object and video metadata for its owner', async () => {
    const prisma: any = {
      video: {
        findUnique: jest.fn().mockResolvedValue(ownVideo),
        delete: jest.fn().mockResolvedValue({}),
      },
    };
    const storage: any = { delete: jest.fn().mockResolvedValue(undefined) };
    const service = new VideosService(prisma, storage, {} as any, {} as any);
    await expect(service.remove(7, teacher)).resolves.toEqual({
      deleted: true,
      id: 7,
    });
    expect(storage.delete).toHaveBeenCalledWith(ownVideo.storageKey);
    expect(prisma.video.delete).toHaveBeenCalledWith({ where: { id: 7 } });
  });
});
