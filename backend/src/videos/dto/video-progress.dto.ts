import { IsIn, IsInt, IsOptional, Min } from 'class-validator';
export class VideoProgressDto {
  @IsIn(['START', 'HEARTBEAT', 'PAUSE', 'END']) event!: 'START' | 'HEARTBEAT' | 'PAUSE' | 'END';
  @IsInt() @Min(0) positionSeconds!: number;
  @IsOptional() @IsInt() @Min(1) sessionId?: number;
}
