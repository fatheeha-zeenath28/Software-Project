import { BadRequestException, INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import request = require('supertest');
import { Role } from '@prisma/client';
import { AppModule } from '../src/app.module';
import { configureApp } from '../src/main';
import { PrismaService } from '../src/prisma/prisma.service';
import { StorageService } from '../src/storage/storage.service';

/** Fake R2 so the tests never touch the real bucket. Keys containing "missing" act as not uploaded. */
class FakeStorage {
  deleted: string[] = [];
  async createUploadUrl(kind: string, fileName: string) {
    return { key: `${kind}/test/${fileName}`, uploadUrl: 'https://fake-r2.test/upload', expiresIn: 900, headers: {} };
  }
  async verifyUpload(_kind: string, key: string) {
    if (key.includes('missing')) throw new BadRequestException('File not found in storage. Upload it first.');
    return { sizeBytes: 123456, mimeType: 'application/pdf' };
  }
  async getDownloadUrl(key: string) {
    return { url: `https://fake-r2.test/${key}`, expiresIn: 3600 };
  }
  async delete(key: string) {
    this.deleted.push(key);
  }
}

describe('Past papers API (e2e) - AILP-105', () => {
  const tag = Date.now();
  const storage = new FakeStorage();
  let app: INestApplication;
  let prisma: PrismaService;
  let http: ReturnType<typeof request>;
  let admin: number, student: number, subjectId: number, topicId: number, paperId: number;
  const as = (id: number) => ({ 'x-user-id': String(id) });
  const paperKey = `past-papers/2026/test-${tag}.pdf`;
  const schemeKey = `marking-schemes/2026/test-${tag}.pdf`;

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({ imports: [AppModule] })
      .overrideProvider(StorageService).useValue(storage)
      .compile();
    app = moduleRef.createNestApplication();
    configureApp(app);
    await app.init();
    prisma = app.get(PrismaService);
    http = request(app.getHttpServer());

    admin = (await prisma.user.create({
      data: { fullName: 'PP Test Admin', email: `pp-admin-${tag}@test.local`, role: Role.ADMIN },
    })).id;
    student = (await prisma.user.create({
      data: { fullName: 'PP Test Student', email: `pp-student-${tag}@test.local`, role: Role.STUDENT },
    })).id;
    subjectId = (await prisma.subject.create({ data: { code: `PP${tag % 1000000}`, name: 'PP Test ICT' } })).id;
    topicId = (await prisma.topic.create({ data: { subjectId, title: 'Databases' } })).id;
  });

  afterAll(async () => {
    await prisma.pastPaper.deleteMany({ where: { subjectId } });
    await prisma.topic.deleteMany({ where: { subjectId } });
    await prisma.subject.delete({ where: { id: subjectId } });
    await prisma.learningActivity.deleteMany({ where: { userId: { in: [admin, student] } } });
    await prisma.user.deleteMany({ where: { id: { in: [admin, student] } } });
    await app.close();
  });

  const body = () => ({
    subjectId, title: '2001 A/L ICT Paper I', year: 2001, paperType: 'PAST_PAPER',
    paperPart: 'PAPER_I', medium: 'SINHALA', topicIds: [topicId], paperKey, schemeKey,
  });

  it('admin creates a past paper with a marking scheme', async () => {
    const res = await http.post('/api/past-papers').set(as(admin)).send(body()).expect(201);
    paperId = res.body.id;
    expect(res.body.hasScheme).toBe(true);
    expect(res.body.topics).toEqual([{ id: topicId, title: 'Databases' }]);
    expect(res.body.paperKey).toBeUndefined();
  });

  it('the same year, type, part and medium twice gives a clear error', async () => {
    const res = await http.post('/api/past-papers').set(as(admin))
      .send({ ...body(), paperKey: `past-papers/2026/dup-${tag}.pdf`, schemeKey: undefined }).expect(409);
    expect(res.body.message).toContain('already exists');
  });

  it('students cannot create past papers', () =>
    http.post('/api/past-papers').set(as(student)).send(body()).expect(403));

  it('a file that was never uploaded is rejected', () =>
    http.post('/api/past-papers').set(as(admin))
      .send({ ...body(), year: 2002, paperKey: 'past-papers/2026/missing.pdf', schemeKey: undefined })
      .expect(400));

  it('students can list and filter papers', async () => {
    const all = await http.get(`/api/past-papers?subjectId=${subjectId}`).set(as(student)).expect(200);
    expect(all.body).toHaveLength(1);
    const byTopic = await http.get(`/api/past-papers?topicId=${topicId}`).set(as(student)).expect(200);
    expect(byTopic.body.map((p: { id: number }) => p.id)).toContain(paperId);
    const none = await http.get(`/api/past-papers?subjectId=${subjectId}&year=1999`).set(as(student)).expect(200);
    expect(none.body).toHaveLength(0);
  });

  it('lists the available years', async () => {
    const res = await http.get('/api/past-papers/years').set(as(student)).expect(200);
    expect(res.body).toContain(2001);
  });

  it('student opens the paper and the view is logged', async () => {
    const res = await http.get(`/api/past-papers/${paperId}/file-url?part=paper`).set(as(student)).expect(200);
    expect(res.body.url).toContain(paperKey);
    const logged = await prisma.learningActivity.count({
      where: { userId: student, type: 'PAST_PAPER_VIEW', refId: paperId },
    });
    expect(logged).toBe(1);
  });

  it('student opens the marking scheme', async () => {
    const res = await http.get(`/api/past-papers/${paperId}/file-url?part=scheme`).set(as(student)).expect(200);
    expect(res.body.url).toContain(schemeKey);
  });

  it('download can be turned off, but preview still works', async () => {
    await http.patch(`/api/past-papers/${paperId}`).set(as(admin)).send({ isDownloadable: false }).expect(200);
    await http.get(`/api/past-papers/${paperId}/file-url?download=true`).set(as(student)).expect(403);
    await http.get(`/api/past-papers/${paperId}/file-url`).set(as(student)).expect(200);
  });

  it('unpublished papers are hidden from students', async () => {
    await http.patch(`/api/past-papers/${paperId}`).set(as(admin)).send({ isPublished: false }).expect(200);
    await http.get(`/api/past-papers/${paperId}`).set(as(student)).expect(404);
    await http.get(`/api/past-papers/${paperId}`).set(as(admin)).expect(200);
  });

  it('admin removes the marking scheme and its file is deleted', async () => {
    const res = await http.patch(`/api/past-papers/${paperId}`).set(as(admin)).send({ schemeKey: null }).expect(200);
    expect(res.body.hasScheme).toBe(false);
    expect(storage.deleted).toContain(schemeKey);
  });

  it('admin deletes the paper and its file is deleted', async () => {
    await http.delete(`/api/past-papers/${paperId}`).set(as(admin)).expect(200);
    expect(storage.deleted).toContain(paperKey);
    await http.get(`/api/past-papers/${paperId}`).set(as(admin)).expect(404);
  });
});