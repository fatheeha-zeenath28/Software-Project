import { Module } from '@nestjs/common';
import { ActivityModule } from '../activity/activity.module';
import { ResourcesController } from './resources.controller';
import { ResourcesService } from './resources.service';

// StorageModule is @Global, so StorageService is injected without importing it here.
@Module({
  imports: [ActivityModule],
  controllers: [ResourcesController],
  providers: [ResourcesService],
})
export class ResourcesModule {}