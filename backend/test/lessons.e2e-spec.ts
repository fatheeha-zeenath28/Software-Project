import request = require('supertest');import { randomUUID } from 'crypto';
import { ActivityType } from '@prisma/client';
import { createTestApp } from './test-app';

describe('Lessons API (e2e) - AILP-89', () => {
  let ctx: Awaited<ReturnType<typeof createTestApp>>;
  let http: ReturnType<typeof request>;
  let topicId: number;
  let lessonId: number;
  let subjectId: number;
  let missingTopicId: number;

  beforeAll(async () => {
    ctx = await createTestApp();
    http = request(ctx.app.getHttpServer());
    subjectId = (
      await ctx.prisma.subject.create({
        data: { code: `E2E-${randomUUID().slice(0, 8)}`, name: 'E2E ICT' },
      })
    ).id;
    topicId = (
      await ctx.prisma.topic.create({ data: { subjectId, title: 'SQL' } })
    ).id;
    missingTopicId =
      ((await ctx.prisma.topic.aggregate({ _max: { id: true } }))._max.id ??
        0) + 1;
  });
  afterAll(async () => {
    if (!ctx) return;
    try {
      if (topicId) await ctx.prisma.lesson.deleteMany({ where: { topicId } });
      if (topicId)
        await ctx.prisma.topic.deleteMany({ where: { id: topicId } });
      if (subjectId)
        await ctx.prisma.subject.deleteMany({ where: { id: subjectId } });
      await ctx.cleanup();
    } finally {
      await ctx.app.close();
    }
  });

  it('teacher creates a lesson', async () => {
    const res = await http
      .post('/api/lessons')
      .set(ctx.as(ctx.teacher.id))
      .send({ topicId, title: 'SELECT basics' })
      .expect(201);
    lessonId = res.body.id;
  });
  it('rejects a missing topic', () =>
    http
      .post('/api/lessons')
      .set(ctx.as(ctx.teacher.id))
      .send({ topicId: missingTopicId, title: 'X' })
      .expect(400));
  it('students cannot create lessons', () =>
    http
      .post('/api/lessons')
      .set(ctx.as(ctx.student.id))
      .send({ topicId, title: 'X' })
      .expect(403));
  it('another teacher cannot edit it', () =>
    http
      .patch(`/api/lessons/${lessonId}`)
      .set(ctx.as(ctx.teacher2.id))
      .send({ title: 'Hacked' })
      .expect(403));
  it('owner can edit', () =>
    http
      .patch(`/api/lessons/${lessonId}`)
      .set(ctx.as(ctx.teacher.id))
      .send({ title: 'SELECT & WHERE' })
      .expect(200));
  it('admin can update a teacher-owned lesson', () =>
    http
      .patch(`/api/lessons/${lessonId}`)
      .set(ctx.as(ctx.admin.id))
      .send({ title: 'Admin correction' })
      .expect(200));
  it('logs a student lesson view once within the deduplication window', async () => {
    await http
      .get(`/api/lessons/${lessonId}`)
      .set(ctx.as(ctx.student.id))
      .expect(200);
    await http
      .get(`/api/lessons/${lessonId}`)
      .set(ctx.as(ctx.student.id))
      .expect(200);
    const events = await ctx.prisma.learningActivity.findMany({
      where: {
        userId: ctx.student.id,
        type: ActivityType.LESSON_VIEW,
        refId: lessonId,
      },
    });
    expect(events).toHaveLength(1);
  });
  it('unpublished lessons are hidden from students', async () => {
    await http
      .patch(`/api/lessons/${lessonId}`)
      .set(ctx.as(ctx.teacher.id))
      .send({ isPublished: false })
      .expect(200);
    await http
      .get(`/api/lessons/${lessonId}`)
      .set(ctx.as(ctx.student.id))
      .expect(404);
  });
  it('owner deletes the lesson', () =>
    http
      .delete(`/api/lessons/${lessonId}`)
      .set(ctx.as(ctx.teacher.id))
      .expect(200));
});
