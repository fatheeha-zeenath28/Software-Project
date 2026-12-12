import { BadRequestException, ForbiddenException } from '@nestjs/common';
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

  it('allows the owning teacher to update video metadata', async () => {
    const prisma: any = {
      video: {
        findUnique: jest.fn().mockResolvedValue(ownVideo),
        update: jest
          .fn()
          .mockResolvedValue({ ...ownVideo, title: 'Updated lesson' }),
      },
    };
    const service = new VideosService(prisma, {} as any, {} as any, {} as any);
    await expect(
      service.update(7, { title: 'Updated lesson' }, teacher),
    ).resolves.toMatchObject({ title: 'Updated lesson' });
    expect(prisma.video.update).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: 7 },
        data: { title: 'Updated lesson', subjectId: 4 },
      }),
    );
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

  it('rejects changing a video topic while retaining a lesson from another topic', async () => {
    const existing = { ...ownVideo, lessonId: 31 };
    const prisma: any = {
      video: {
        findUnique: jest.fn().mockResolvedValue(existing),
        update: jest.fn(),
      },
      topic: {
        findUnique: jest.fn().mockResolvedValue({ id: 10, subjectId: 4 }),
      },
      lesson: {
        findUnique: jest.fn().mockResolvedValue({ id: 31, topicId: 9 }),
      },
    };
    const service = new VideosService(prisma, {} as any, {} as any, {} as any);
    await expect(
      service.update(7, { topicId: 10 }, teacher),
    ).rejects.toBeInstanceOf(BadRequestException);
    expect(prisma.video.update).not.toHaveBeenCalled();
  });

  it('allows an admin to update another teacher’s video', async () => {
    const admin = { id: 1, role: Role.ADMIN, fullName: 'Admin' };
    const prisma: any = {
      video: {
        findUnique: jest.fn().mockResolvedValue({ ...ownVideo, teacherId: 12 }),
        update: jest.fn().mockResolvedValue({
          ...ownVideo,
          teacherId: 12,
          title: 'Updated by admin',
        }),
      },
    };
    const service = new VideosService(prisma, {} as any, {} as any, {} as any);
    await expect(
      service.update(7, { title: 'Updated by admin' }, admin),
    ).resolves.toMatchObject({ title: 'Updated by admin' });
  });

  it('filters student video results to published videos and attaches saved progress', async () => {
    const prisma: any = {
      video: {
        findMany: jest
          .fn()
          .mockResolvedValue([
            {
              ...ownVideo,
              progress: [{ lastPositionSeconds: 15, completionPercent: 10 }],
            },
          ]),
      },
    };
    const service = new VideosService(prisma, {} as any, {} as any, {} as any);
    const student = { id: 3, role: Role.STUDENT, fullName: 'Student' };
    const videos = await service.findAll(student, {
      subjectId: 4,
      mine: false,
    });
    expect(prisma.video.findMany.mock.calls[0][0].where).toMatchObject({
      subjectId: 4,
      isPublished: true,
    });
    expect(videos[0].myProgress).toEqual({
      lastPositionSeconds: 15,
      completionPercent: 10,
    });
  });

  it('returns a signed stream URL only for a visible video', async () => {
    const prisma: any = {
      video: { findUnique: jest.fn().mockResolvedValue(ownVideo) },
    };
    const storage: any = {
      getDownloadUrl: jest
        .fn()
        .mockResolvedValue({ url: 'signed', expiresIn: 3600 }),
    };
    const service = new VideosService(prisma, storage, {} as any, {} as any);
    await expect(
      service.streamUrl(7, { id: 3, role: Role.STUDENT, fullName: 'Student' }),
    ).resolves.toEqual({ url: 'signed', expiresIn: 3600 });
    expect(storage.getDownloadUrl).toHaveBeenCalledWith(ownVideo.storageKey);
  });
});
