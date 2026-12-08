import { IsInt, IsNotEmpty, IsOptional, IsString, MaxLength, Min } from 'class-validator';
export class CreateVideoDto {
  @IsString() @IsNotEmpty() @MaxLength(200) title!: string;
  @IsOptional() @IsString() description?: string;
  @IsInt() @Min(1) topicId!: number;
  @IsOptional() @IsInt() @Min(1) lessonId?: number;
  @IsString() @IsNotEmpty() storageKey!: string;
  @IsOptional() @IsInt() @Min(0) durationSeconds = 0;
}
