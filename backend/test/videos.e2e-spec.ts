import { INestApplication, ValidationPipe } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { ActivityType, Role } from '@prisma/client';
import request = require('supertest');
import { AppModule } from '../src/app.module';
import { PrismaService } from '../src/prisma/prisma.service';
import { StorageService } from '../src/storage/storage.service';

describe('Video progress (e2e)', () => {
  let app: INestApplication;
  let progress: any;
  let completions = 0;
  let nextSessionId = 0;
  const video = { id: 1, durationSeconds: 100, isPublished: true, title: 'Test video', storageKey: 'videos/test.mp4' };
  const session: any = { id: 1, endedAt: null };
  const prisma = {
    user: { findUnique: jest.fn(async () => ({ id: 3, role: Role.STUDENT, fullName: 'Test Student', isActive: true })) },
    video: { findUnique: jest.fn(async () => video) },
    videoProgress: {
      findUnique: jest.fn(async () => progress),
      upsert: jest.fn(async ({ create, update }: any) => { progress = { ...(progress ?? create), ...update }; return progress; }),
    },
    videoSession: {
      create: jest.fn(async () => ({ id: ++nextSessionId })),
      findFirst: jest.fn(async () => session),
      update: jest.fn(async ({ data }: any) => { if (data.endedAt) session.endedAt = data.endedAt; return session; }),
    },
    learningActivity: {
      findFirst: jest.fn(async ({ where }: any) => where.type === ActivityType.VIDEO_COMPLETE && completions ? { id: 1 } : null),
      create: jest.fn(async ({ data }: any) => { if (data.type === ActivityType.VIDEO_COMPLETE) completions++; return data; }),
      findMany: jest.fn(async () => [{ id: 1, type: ActivityType.LESSON_VIEW, title: 'Sample lesson' }]),
    },
  };

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({ imports: [AppModule] })
      .overrideProvider(PrismaService).useValue(prisma)
      .overrideProvider(StorageService).useValue({ verifyUpload: jest.fn(), getDownloadUrl: jest.fn(), delete: jest.fn() })
      .compile();
    app = moduleRef.createNestApplication();
    app.setGlobalPrefix('api');
    app.useGlobalPipes(new ValidationPipe({ whitelist: true, forbidNonWhitelisted: true, transform: true }));
    await app.init();
  });
  beforeEach(() => { progress = undefined; completions = 0; nextSessionId = 0; session.endedAt = null; jest.useFakeTimers({ now: new Date('2026-01-01T00:00:00Z') }); });
  afterEach(() => jest.useRealTimers());
  afterAll(async () => app.close());

  it('does not count a seek to the end as completion', async () => {
    const start = await request(app.getHttpServer()).post('/api/videos/1/progress').set('x-user-id', '3').send({ event: 'START', positionSeconds: 0 }).expect(201);
    const end = await request(app.getHttpServer()).post('/api/videos/1/progress').set('x-user-id', '3').send({ event: 'END', positionSeconds: 100, sessionId: start.body.sessionId }).expect(201);
    expect(end.body.completed).toBe(false);
    expect(end.body.completionPercent).toBe(0);
  });

  it('returns the current student activity history', async () => {
    const response = await request(app.getHttpServer()).get('/api/activity/me?limit=20').set('x-user-id', '3').expect(200);
    expect(response.body).toEqual([expect.objectContaining({ type: ActivityType.LESSON_VIEW, title: 'Sample lesson' })]);
  });

  it('applies the 90 percent threshold and records completion only once', async () => {
    const start = await request(app.getHttpServer()).post('/api/videos/1/progress').set('x-user-id', '3').send({ event: 'START', positionSeconds: 0 }).expect(201);
    let result: any;
    for (let i = 0; i < 5; i++) {
      jest.advanceTimersByTime(18_000);
      result = await request(app.getHttpServer()).post('/api/videos/1/progress').set('x-user-id', '3').send({ event: 'HEARTBEAT', positionSeconds: 18 * (i + 1), sessionId: start.body.sessionId }).expect(201);
      if (i < 4) expect(result.body.completed).toBe(false);
    }
    expect(result.body.completionPercent).toBe(90);
    expect(result.body.completed).toBe(true);

    jest.advanceTimersByTime(20_000);
    await request(app.getHttpServer()).post('/api/videos/1/progress').set('x-user-id', '3').send({ event: 'HEARTBEAT', positionSeconds: 99, sessionId: start.body.sessionId }).expect(201);
    expect(completions).toBe(1);
  });
});
