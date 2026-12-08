import { Module } from '@nestjs/common';
import { LessonsController } from './lessons.controller';
import { LessonsService } from './lessons.service';
import { ActivityModule } from '../activity/activity.module';

@Module({ imports: [ActivityModule], controllers: [LessonsController], providers: [LessonsService] })
export class LessonsModule {}
