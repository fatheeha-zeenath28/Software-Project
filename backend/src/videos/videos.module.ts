import { Module } from '@nestjs/common';
import { ActivityModule } from '../activity/activity.module';
import { VideosController } from './videos.controller';
import { VideosService } from './videos.service';
@Module({ imports: [ActivityModule], controllers: [VideosController], providers: [VideosService] })
export class VideosModule {}
