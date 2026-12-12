import {
  IsBoolean,
  IsInt,
  IsOptional,
  IsString,
  MaxLength,
  Min,
} from 'class-validator';
export class UpdateVideoDto {
  @IsOptional() @IsString() @MaxLength(200) title?: string;
  @IsOptional() @IsString() description?: string;
  @IsOptional() @IsInt() @Min(1) topicId?: number;
  @IsOptional() @IsInt() @Min(1) lessonId?: number | null;
  @IsOptional() @IsInt() @Min(0) durationSeconds?: number;
  @IsOptional() @IsBoolean() isPublished?: boolean;
}
