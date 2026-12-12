import { Module } from '@nestjs/common';
import { ActivityModule } from '../activity/activity.module';
import { PastPapersController } from './past-papers.controller';
import { PastPapersService } from './past-papers.service';

// StorageService comes from Member 4's global StorageModule.
// ActivityModule (Member 4, C3) gives us ActivityService for logging student views.
@Module({ imports: [ActivityModule], controllers: [PastPapersController], providers: [PastPapersService] })
export class PastPapersModule {}