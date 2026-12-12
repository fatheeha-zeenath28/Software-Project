import { ResourceType } from '@prisma/client';
import {
  IsBoolean,
  IsEnum,
  IsInt,
  IsOptional,
  IsString,
  MaxLength,
  Min,
} from 'class-validator';

/** The file itself (storageKey) can't be swapped. Upload a new resource instead. */
export class UpdateResourceDto {
  @IsOptional() @IsString() @MaxLength(200) title?: string;
  @IsOptional() @IsString() @MaxLength(2000) description?: string;
  @IsOptional() @IsEnum(ResourceType) type?: ResourceType;
  @IsOptional() @IsInt() @Min(1) subjectId?: number;
  @IsOptional() @IsInt() @Min(1) topicId?: number;
  @IsOptional() @IsBoolean() isDownloadable?: boolean;
  @IsOptional() @IsBoolean() isPublished?: boolean;
}