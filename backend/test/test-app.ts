import { randomUUID } from 'crypto';
import { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { Role, User } from '@prisma/client';
import { AppModule } from '../src/app.module';
import { configureApp } from '../src/main';
import { PrismaService } from '../src/prisma/prisma.service';

export interface TestAppContext {
  app: INestApplication;
  prisma: PrismaService;
  admin: User;
  teacher: User;
  teacher2: User;
  student: User;
  as(userId: number): Record<string, string>;
  cleanup(): Promise<void>;
}

/**
 * Build the real Nest application with its guards, Prisma provider, pipes,
 * prefix, and exception filter. This intentionally uses the configured test
 * database because lesson E2E scenarios exercise actual persistence.
 */
export async function createTestApp(): Promise<TestAppContext> {
  const moduleFixture = await Test.createTestingModule({
    imports: [AppModule],
  }).compile();
  const app = moduleFixture.createNestApplication();
  configureApp(app);
  app.enableCors({
    origin: (process.env.CORS_ORIGINS ?? 'http://localhost:5173').split(','),
  });

  try {
    await app.init();
    const prisma = app.get(PrismaService);
    const suffix = randomUUID();
    const [admin, teacher, teacher2, student] = await Promise.all([
      prisma.user.create({
        data: {
          fullName: 'E2E Admin',
          email: `e2e-admin-${suffix}@example.test`,
          role: Role.ADMIN,
        },
      }),
      prisma.user.create({
        data: {
          fullName: 'E2E Teacher',
          email: `e2e-teacher-${suffix}@example.test`,
          role: Role.TEACHER,
        },
      }),
      prisma.user.create({
        data: {
          fullName: 'E2E Teacher 2',
          email: `e2e-teacher2-${suffix}@example.test`,
          role: Role.TEACHER,
        },
      }),
      prisma.user.create({
        data: {
          fullName: 'E2E Student',
          email: `e2e-student-${suffix}@example.test`,
          role: Role.STUDENT,
        },
      }),
    ]);

    return {
      app,
      prisma,
      admin,
      teacher,
      teacher2,
      student,
      as: (userId) => ({ 'x-user-id': String(userId) }),
      cleanup: async () => {
        await prisma.user.deleteMany({
          where: {
            id: { in: [admin.id, teacher.id, teacher2.id, student.id] },
          },
        });
      },
    };
  } catch (error) {
    await app.close();
    throw error;
  }
}
