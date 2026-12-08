import { BadRequestException, Controller, Get, ParseIntPipe, Query } from '@nestjs/common';
import { ActivityType } from '@prisma/client';
import { AuthUser, CurrentUser } from '../common/auth/current-user.decorator';
import { ActivityService } from './activity.service';

@Controller('activity')
export class ActivityController {
  constructor(private readonly activity: ActivityService) {}
  @Get('me')
  findMine(@CurrentUser() user: AuthUser, @Query('limit', new ParseIntPipe({ optional: true })) limit = 20, @Query('type') type?: string) {
    if (limit < 1 || limit > 100) throw new BadRequestException('limit must be between 1 and 100');
    if (type && !Object.values(ActivityType).includes(type as ActivityType)) throw new BadRequestException('Invalid activity type');
    return this.activity.findMine(user.id, limit, type as ActivityType | undefined);
  }
}
