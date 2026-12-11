import { ResourceType } from '@prisma/client';
import {
  IsBoolean,
  IsEnum,
  IsInt,
  IsNotEmpty,
  IsOptional,
  IsString,
  MaxLength,
  Min,
} from 'class-validator';

export class CreateResourceDto {
  @IsString() @IsNotEmpty() @MaxLength(200) title!: string;
  @IsOptional() @IsString() @MaxLength(2000) description?: string;
  @IsOptional() @IsEnum(ResourceType) type?: ResourceType;
  @IsInt() @Min(1) subjectId!: number;
  @IsOptional() @IsInt() @Min(1) topicId?: number;
  @IsString() @IsNotEmpty() storageKey!: string;
  @IsString() @IsNotEmpty() @MaxLength(200) fileName!: string;
  @IsOptional() @IsBoolean() isDownloadable?: boolean;
  @IsOptional() @IsBoolean() isPublished?: boolean;
}