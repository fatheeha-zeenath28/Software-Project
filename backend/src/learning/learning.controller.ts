import { Controller, Get } from '@nestjs/common';
import { Role } from '@prisma/client';
import { AuthUser, CurrentUser } from '../common/auth/current-user.decorator';
import { LearningService } from './learning.service';

@Controller('learning')
export class LearningController {
  constructor(private readonly learning: LearningService) {}
  @Get('continue') continue(@CurrentUser() user: AuthUser) { return this.learning.continueLearning(user); }
  @Get('summary') summary(@CurrentUser() user: AuthUser) { return this.learning.summary(user); }
}
