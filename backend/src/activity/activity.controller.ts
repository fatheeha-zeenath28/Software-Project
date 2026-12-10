import {
  BadRequestException,
  Controller,
  Get,
  Param,
  ParseIntPipe,
  Post,
  Query,
} from '@nestjs/common';
import { ActivityType } from '@prisma/client';
import { AuthUser, CurrentUser } from '../common/auth/current-user.decorator';
import { ActivityService } from './activity.service';

@Controller('activity')
export class ActivityController {
  constructor(private readonly activity: ActivityService) {}
  @Get('me')
  findMine(
    @CurrentUser() user: AuthUser,
    @Query('limit', new ParseIntPipe({ optional: true })) limit = 20,
    @Query('type') type?: string,
  ) {
    if (limit < 1 || limit > 100)
      throw new BadRequestException('limit must be between 1 and 100');
    if (type && !Object.values(ActivityType).includes(type as ActivityType))
      throw new BadRequestException('Invalid activity type');
    return this.activity.findMine(
      user.id,
      limit,
      type as ActivityType | undefined,
    );
  }

  @Post('resources/:id/download')
  downloadResource(
    @Param('id', ParseIntPipe) id: number,
    @CurrentUser() user: AuthUser,
  ) {
    return this.activity.downloadResource(id, user);
  }

  @Post('past-papers/:id/view')
  viewPastPaper(
    @Param('id', ParseIntPipe) id: number,
    @CurrentUser() user: AuthUser,
  ) {
    return this.activity.viewPastPaper(id, user);
  }
}
