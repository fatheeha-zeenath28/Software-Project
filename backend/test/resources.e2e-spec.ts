import { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { ActivityType, Role } from '@prisma/client';
import request = require('supertest');
import { AppModule } from '../src/app.module';
import { configureApp } from '../src/main';
import { PrismaService } from '../src/prisma/prisma.service';
import { StorageService } from '../src/storage/storage.service';

/**
 * Runs the real controllers, guard, validation and ResourcesService
 * against an in-memory fake database and a fake R2 (no network, no Postgres).
 */
describe('Resources (e2e)', () => {
  let app: INestApplication;
  const TEACHER = 2;
  const STUDENT = 3;
  const OTHER_TEACHER = 5;

  const users: Record<number, any> = {
    [TEACHER]: { id: TEACHER, role: Role.TEACHER, fullName: 'Teacher', isActive: true },
    [STUDENT]: { id: STUDENT, role: Role.STUDENT, fullName: 'Student', isActive: true },
    [OTHER_TEACHER]: { id: OTHER_TEACHER, role: Role.TEACHER, fullName: 'Other', isActive: true },
  };
  let resources: any[] = [];
  let bookmarks: any[] = [];
  let activities: any[] = [];
  let lastFindManyWhere: any;

  const baseResource = (over: any = {}) => ({
    id: 1,
    subjectId: 1,
    topicId: 10,
    teacherId: TEACHER,
    title: 'SQL notes',
    description: null,
    type: 'NOTE',
    storageKey: 'resources/2026/a.pdf',
    fileName: 'SQL notes.pdf',
    mimeType: 'application/pdf',
    sizeBytes: 1000,
    isDownloadable: true,
    isPublished: true,
    createdAt: new Date(),
    ...over,
  });

  const prisma = {
    user: { findUnique: jest.fn(async ({ where }: any) => users[where.id] ?? null) },
    subject: { findUnique: jest.fn(async ({ where }: any) => (where.id === 1 || where.id === 2 ? { id: where.id } : null)) },
    // Topic 10 belongs to subject 1, topic 20 to subject 2.
    topic: { findUnique: jest.fn(async ({ where }: any) => ({ 10: { id: 10, subjectId: 1 }, 20: { id: 20, subjectId: 2 } } as any)[where.id] ?? null) },
    resource: {
      create: jest.fn(async ({ data }: any) => {
        const r = baseResource({ ...data, id: resources.length + 1 });
        resources.push(r);
        return r;
      }),
      findUnique: jest.fn(async ({ where }: any) => resources.find((r) => r.id === where.id) ?? null),
      findMany: jest.fn(async ({ where, include }: any) => {
        lastFindManyWhere = where;
        const uid = include?.bookmarks?.where?.userId;
        return resources.map((r) => ({
          ...r,
          bookmarks: bookmarks.filter((b) => b.resourceId === r.id && b.userId === uid),
        }));
      }),
      update: jest.fn(async ({ where, data }: any) => Object.assign(resources.find((r) => r.id === where.id), data)),
      delete: jest.fn(async ({ where }: any) => {
        resources = resources.filter((r) => r.id !== where.id);
      }),
    },
    resourceBookmark: {
      findUnique: jest.fn(async ({ where }: any) =>
        bookmarks.find((b) => b.userId === where.userId_resourceId.userId && b.resourceId === where.userId_resourceId.resourceId) ?? null),
      upsert: jest.fn(async ({ create }: any) => {
        if (!bookmarks.some((b) => b.userId === create.userId && b.resourceId === create.resourceId))
          bookmarks.push({ ...create, createdAt: new Date() });
      }),
      deleteMany: jest.fn(async ({ where }: any) => {
        bookmarks = bookmarks.filter((b) => !(b.userId === where.userId && b.resourceId === where.resourceId));
      }),
      findMany: jest.fn(async ({ where }: any) =>
        bookmarks
          .filter((b) => b.userId === where.userId)
          .map((b) => ({ ...b, resource: resources.find((r) => r.id === b.resourceId) }))),
    },
    learningActivity: {
      findFirst: jest.fn(async () => null),
      create: jest.fn(async ({ data }: any) => {
        activities.push(data);
        return data;
      }),
    },
  };

  const storage = {
    verifyUpload: jest.fn(async () => ({ sizeBytes: 2048, mimeType: 'application/pdf' })),
    getDownloadUrl: jest.fn(async (key: string, name?: string) => ({
      url: `https://r2.test/${key}${name ? `?name=${name}` : ''}`,
      expiresIn: 3600,
    })),
    delete: jest.fn(async () => undefined),
  };

  const as = (userId: number) => ({ 'x-user-id': String(userId) });

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({ imports: [AppModule] })
      .overrideProvider(PrismaService)
      .useValue(prisma)
      .overrideProvider(StorageService)
      .useValue(storage)
      .compile();
    app = moduleRef.createNestApplication();
    configureApp(app);
    await app.init();
  });

  beforeEach(() => {
    resources = [baseResource()];
    bookmarks = [];
    activities = [];
    jest.clearAllMocks();
  });

  afterAll(async () => app.close());

  it('teacher creates a resource after the upload is verified in storage', async () => {
    const res = await request(app.getHttpServer())
      .post('/api/resources')
      .set(as(TEACHER))
      .send({ title: 'Networking notes', subjectId: 1, topicId: 10, type: 'NOTE', storageKey: 'resources/2026/b.pdf', fileName: 'net.pdf', isDownloadable: false })
      .expect(201);
    expect(storage.verifyUpload).toHaveBeenCalledWith('resource', 'resources/2026/b.pdf');
    expect(res.body).toMatchObject({ teacherId: TEACHER, sizeBytes: 2048, mimeType: 'application/pdf', isDownloadable: false });
  });

  it('rejects a topic from another subject', async () => {
    await request(app.getHttpServer())
      .post('/api/resources')
      .set(as(TEACHER))
      .send({ title: 'Wrong', subjectId: 1, topicId: 20, storageKey: 'resources/2026/c.pdf', fileName: 'c.pdf' })
      .expect(400);
    expect(storage.verifyUpload).not.toHaveBeenCalled();
  });

  it('students cannot create resources', async () => {
    await request(app.getHttpServer())
      .post('/api/resources')
      .set(as(STUDENT))
      .send({ title: 'X', subjectId: 1, storageKey: 'resources/2026/x.pdf', fileName: 'x.pdf' })
      .expect(403);
  });

  it('student list shows published only and marks bookmarked items', async () => {
    bookmarks.push({ userId: STUDENT, resourceId: 1, createdAt: new Date() });
    const res = await request(app.getHttpServer()).get('/api/resources?type=NOTE&search=sql').set(as(STUDENT)).expect(200);
    expect(lastFindManyWhere.AND).toEqual(expect.arrayContaining([{ isPublished: true }, { type: 'NOTE' }]));
    expect(res.body[0].isBookmarked).toBe(true);
    expect(res.body[0].bookmarks).toBeUndefined();
  });

  it('rejects an unknown type filter', async () => {
    await request(app.getHttpServer()).get('/api/resources?type=VIDEO').set(as(STUDENT)).expect(400);
  });

  it('preview logs RESOURCE_VIEW; download logs RESOURCE_DOWNLOAD with the file name', async () => {
    await request(app.getHttpServer()).get('/api/resources/1/file-url').set(as(STUDENT)).expect(200);
    const dl = await request(app.getHttpServer()).get('/api/resources/1/file-url?download=true').set(as(STUDENT)).expect(200);
    expect(dl.body.url).toContain('name=SQL notes.pdf');
    expect(activities.map((a) => a.type)).toEqual([ActivityType.RESOURCE_VIEW, ActivityType.RESOURCE_DOWNLOAD]);
  });

  it('refuses download of a view-only resource but still allows preview', async () => {
    resources[0].isDownloadable = false;
    await request(app.getHttpServer()).get('/api/resources/1/file-url?download=true').set(as(STUDENT)).expect(403);
    await request(app.getHttpServer()).get('/api/resources/1/file-url').set(as(STUDENT)).expect(200);
  });

  it('hides unpublished resources from students', async () => {
    resources[0].isPublished = false;
    await request(app.getHttpServer()).get('/api/resources/1').set(as(STUDENT)).expect(404);
    await request(app.getHttpServer()).get('/api/resources/1/file-url').set(as(STUDENT)).expect(404);
  });

  it('another teacher cannot delete; the owner delete also removes the R2 file', async () => {
    await request(app.getHttpServer()).delete('/api/resources/1').set(as(OTHER_TEACHER)).expect(403);
    expect(storage.delete).not.toHaveBeenCalled();
    await request(app.getHttpServer()).delete('/api/resources/1').set(as(TEACHER)).expect(200);
    expect(storage.delete).toHaveBeenCalledWith('resources/2026/a.pdf');
    expect(resources).toHaveLength(0);
  });

  it('bookmark, list and remove; the bookmarks/me route is not mistaken for an id', async () => {
    await request(app.getHttpServer()).post('/api/resources/1/bookmark').set(as(STUDENT)).expect(201);
    await request(app.getHttpServer()).post('/api/resources/1/bookmark').set(as(STUDENT)).expect(201); // repeat is safe
    const mine = await request(app.getHttpServer()).get('/api/resources/bookmarks/me').set(as(STUDENT)).expect(200);
    expect(mine.body).toHaveLength(1);
    expect(mine.body[0]).toMatchObject({ id: 1, isBookmarked: true });
    await request(app.getHttpServer()).delete('/api/resources/1/bookmark').set(as(STUDENT)).expect(200);
    const after = await request(app.getHttpServer()).get('/api/resources/bookmarks/me').set(as(STUDENT)).expect(200);
    expect(after.body).toHaveLength(0);
  });

  it('teachers cannot bookmark', async () => {
    await request(app.getHttpServer()).post('/api/resources/1/bookmark').set(as(TEACHER)).expect(403);
  });
});