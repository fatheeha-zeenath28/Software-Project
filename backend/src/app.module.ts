import { Module } from '@nestjs/common';
import { APP_GUARD } from '@nestjs/core';
import { ConfigModule } from '@nestjs/config';
import { ClassesModule } from './classes/classes.module';
import { TopicsModule } from './topics/topics.module';
import { AppController } from './app.controller';
import { AppService } from './app.service';
import { HealthController } from './health/health.controller';
import { PrismaModule } from './prisma/prisma.module';
import { MockUserGuard } from './common/auth/mock-user.guard';
import { LessonsModule } from './lessons/lessons.module';
import { SubjectsModule } from './subjects/subjects.module';
import { CoursesModule } from './courses/courses.module';
import { TeachersModule } from './teachers/teachers.module';
// Sprint 02
import { StorageModule } from './storage/storage.module';
import { ActivityModule } from './activity/activity.module';
import { VideosModule } from './videos/videos.module';
import { LearningModule } from './learning/learning.module';
import { ResourcesModule } from './resources/resources.module';
import { StatsModule } from './stats/stats.module';
import { PastPapersModule } from './past-papers/past-papers.module';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    PrismaModule,
    LessonsModule,
    SubjectsModule,
    CoursesModule,
    ClassesModule,
    TopicsModule,
    TeachersModule,
    // Sprint 02
    StorageModule,
    ActivityModule,
    VideosModule,
    LearningModule,
    ResourcesModule,
    StatsModule,
    PastPapersModule,
  ],
  controllers: [AppController, HealthController],
  providers: [AppService, { provide: APP_GUARD, useClass: MockUserGuard }],
})
export class AppModule {}