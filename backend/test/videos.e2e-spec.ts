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
  const activities: any[] = [];
  const video = {
    id: 1,
    durationSeconds: 100,
    isPublished: true,
    title: 'Test video',
    storageKey: 'videos/test.mp4',
  };
  const session: any = { id: 1, endedAt: null };
  const prisma = {
    user: {
      findUnique: jest.fn(async () => ({
        id: 3,
        role: Role.STUDENT,
        fullName: 'Test Student',
        isActive: true,
      })),
    },
    video: { findUnique: jest.fn(async () => video) },
    videoProgress: {
      findUnique: jest.fn(async () => progress),
      upsert: jest.fn(async ({ create, update }: any) => {
        progress = { ...(progress ?? create), ...update };
        return progress;
      }),
    },
    videoSession: {
      create: jest.fn(async () => ({ id: ++nextSessionId })),
      findFirst: jest.fn(async () => session),
      update: jest.fn(async ({ data }: any) => {
        if (data.endedAt) session.endedAt = data.endedAt;
        return session;
      }),
    },
    learningActivity: {
      findFirst: jest.fn(async ({ where }: any) =>
        activities.some(
          (entry) =>
            entry.userId === where.userId &&
            entry.type === where.type &&
            entry.refId === where.refId,
        )
          ? { id: 1 }
          : null,
      ),
      create: jest.fn(async ({ data }: any) => {
        activities.push(data);
        if (data.type === ActivityType.VIDEO_COMPLETE) completions++;
        return data;
      }),
      findMany: jest.fn(async () =>
        activities.length
          ? activities
          : [{ id: 1, type: ActivityType.LESSON_VIEW, title: 'Sample lesson' }],
      ),
    },
    resource: {
      findUnique: jest.fn(async () => ({
        id: 8,
        title: 'Revision notes',
        storageKey: 'resources/notes.pdf',
        fileName: 'notes.pdf',
        isPublished: true,
        isDownloadable: true,
      })),
    },
    pastPaper: {
      findUnique: jest.fn(async () => ({
        id: 9,
        title: '2025 ICT Paper',
        paperKey: 'past-papers/2025.pdf',
        isPublished: true,
      })),
    },
  };
  const storage = {
    verifyUpload: jest.fn(),
    getDownloadUrl: jest.fn(async (key: string) => ({
      url: `https://storage.test/${key}`,
      expiresIn: 3600,
    })),
    delete: jest.fn(),
  };

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({ imports: [AppModule] })
      .overrideProvider(PrismaService)
      .useValue(prisma)
      .overrideProvider(StorageService)
      .useValue(storage)
      .compile();
    app = moduleRef.createNestApplication();
    app.setGlobalPrefix('api');
    app.useGlobalPipes(
      new ValidationPipe({
        whitelist: true,
        forbidNonWhitelisted: true,
        transform: true,
      }),
    );
    await app.init();
  });
  beforeEach(() => {
    progress = undefined;
    completions = 0;
    activities.length = 0;
    nextSessionId = 0;
    session.endedAt = null;
    jest.useFakeTimers({ now: new Date('2026-01-01T00:00:00Z') });
  });
  afterEach(() => jest.useRealTimers());
  afterAll(async () => app.close());

  it('does not count a seek to the end as completion', async () => {
    const start = await request(app.getHttpServer())
      .post('/api/videos/1/progress')
      .set('x-user-id', '3')
      .send({ event: 'START', positionSeconds: 0 })
      .expect(201);
    const end = await request(app.getHttpServer())
      .post('/api/videos/1/progress')
      .set('x-user-id', '3')
      .send({
        event: 'END',
        positionSeconds: 100,
        sessionId: start.body.sessionId,
      })
      .expect(201);
    expect(end.body.completed).toBe(false);
    expect(end.body.completionPercent).toBe(0);
  });

  it('returns the current student activity history', async () => {
    const response = await request(app.getHttpServer())
      .get('/api/activity/me?limit=20')
      .set('x-user-id', '3')
      .expect(200);
    expect(response.body).toEqual([
      expect.objectContaining({
        type: ActivityType.LESSON_VIEW,
        title: 'Sample lesson',
      }),
    ]);
  });

  it('logs resource downloads and past-paper views, suppressing repeated events', async () => {
    const resourceUrl = await request(app.getHttpServer())
      .post('/api/activity/resources/8/download')
      .set('x-user-id', '3')
      .expect(201);
    await request(app.getHttpServer())
      .post('/api/activity/resources/8/download')
      .set('x-user-id', '3')
      .expect(201);
    const paperUrl = await request(app.getHttpServer())
      .post('/api/activity/past-papers/9/view')
      .set('x-user-id', '3')
      .expect(201);
    expect(resourceUrl.body.url).toContain('resources/notes.pdf');
    expect(paperUrl.body.url).toContain('past-papers/2025.pdf');
    expect(
      activities.filter((item) => item.type === ActivityType.RESOURCE_DOWNLOAD),
    ).toHaveLength(1);
    expect(
      activities.filter((item) => item.type === ActivityType.PAST_PAPER_VIEW),
    ).toHaveLength(1);
  });

  it('applies the 90 percent threshold and records completion only once', async () => {
    const start = await request(app.getHttpServer())
      .post('/api/videos/1/progress')
      .set('x-user-id', '3')
      .send({ event: 'START', positionSeconds: 0 })
      .expect(201);
    let result: any;
    for (let i = 0; i < 5; i++) {
      jest.advanceTimersByTime(18_000);
      result = await request(app.getHttpServer())
        .post('/api/videos/1/progress')
        .set('x-user-id', '3')
        .send({
          event: 'HEARTBEAT',
          positionSeconds: 18 * (i + 1),
          sessionId: start.body.sessionId,
        })
        .expect(201);
      if (i < 4) expect(result.body.completed).toBe(false);
    }
    expect(result.body.completionPercent).toBe(90);
    expect(result.body.completed).toBe(true);

    jest.advanceTimersByTime(20_000);
    await request(app.getHttpServer())
      .post('/api/videos/1/progress')
      .set('x-user-id', '3')
      .send({
        event: 'HEARTBEAT',
        positionSeconds: 99,
        sessionId: start.body.sessionId,
      })
      .expect(201);
    expect(completions).toBe(1);
    const saved = await request(app.getHttpServer())
      .get('/api/videos/1/progress/me')
      .set('x-user-id', '3')
      .expect(200);
    expect(saved.body.lastPositionSeconds).toBe(99);
  });

  it('does not reset the credit timer for short heartbeats and caps credit at 20 seconds', async () => {
    const start = await request(app.getHttpServer())
      .post('/api/videos/1/progress')
      .set('x-user-id', '3')
      .send({ event: 'START', positionSeconds: 0 })
      .expect(201);
    jest.advanceTimersByTime(4_000);
    await request(app.getHttpServer())
      .post('/api/videos/1/progress')
      .set('x-user-id', '3')
      .send({
        event: 'HEARTBEAT',
        positionSeconds: 4,
        sessionId: start.body.sessionId,
      })
      .expect(201);
    expect(progress.watchedSeconds).toBe(0);
    jest.advanceTimersByTime(4_000);
    await request(app.getHttpServer())
      .post('/api/videos/1/progress')
      .set('x-user-id', '3')
      .send({
        event: 'HEARTBEAT',
        positionSeconds: 8,
        sessionId: start.body.sessionId,
      })
      .expect(201);
    // The first four-second interval is ignored; position movement since that
    // event also caps the next credit at four seconds.
    expect(progress.watchedSeconds).toBe(4);
    jest.advanceTimersByTime(45_000);
    await request(app.getHttpServer())
      .post('/api/videos/1/progress')
      .set('x-user-id', '3')
      .send({
        event: 'HEARTBEAT',
        positionSeconds: 53,
        sessionId: start.body.sessionId,
      })
      .expect(201);
    expect(progress.watchedSeconds).toBe(24);
  });

  it('does not credit paused playback when the position stays still', async () => {
    const start = await request(app.getHttpServer())
      .post('/api/videos/1/progress')
      .set('x-user-id', '3')
      .send({ event: 'START', positionSeconds: 0 })
      .expect(201);
    jest.advanceTimersByTime(8_000);
    await request(app.getHttpServer())
      .post('/api/videos/1/progress')
      .set('x-user-id', '3')
      .send({
        event: 'PAUSE',
        positionSeconds: 0,
        sessionId: start.body.sessionId,
      })
      .expect(201);
    expect(progress.watchedSeconds).toBe(0);
    jest.advanceTimersByTime(20_000);
    await request(app.getHttpServer())
      .post('/api/videos/1/progress')
      .set('x-user-id', '3')
      .send({
        event: 'HEARTBEAT',
        positionSeconds: 0,
        sessionId: start.body.sessionId,
      })
      .expect(201);
    expect(progress.watchedSeconds).toBe(0);
    jest.advanceTimersByTime(5_000);
    await request(app.getHttpServer())
      .post('/api/videos/1/progress')
      .set('x-user-id', '3')
      .send({
        event: 'HEARTBEAT',
        positionSeconds: 5,
        sessionId: start.body.sessionId,
      })
      .expect(201);
    expect(progress.watchedSeconds).toBe(5);
  });

  it('stores whole credited seconds when events arrive at fractional-second intervals', async () => {
    const start = await request(app.getHttpServer())
      .post('/api/videos/1/progress')
      .set('x-user-id', '3')
      .send({ event: 'START', positionSeconds: 0 })
      .expect(201);
    jest.advanceTimersByTime(5_500);
    await request(app.getHttpServer())
      .post('/api/videos/1/progress')
      .set('x-user-id', '3')
      .send({
        event: 'HEARTBEAT',
        positionSeconds: 6,
        sessionId: start.body.sessionId,
      })
      .expect(201);
    expect(progress.watchedSeconds).toBe(5);
    expect(Number.isInteger(progress.watchedSeconds)).toBe(true);
  });
});
