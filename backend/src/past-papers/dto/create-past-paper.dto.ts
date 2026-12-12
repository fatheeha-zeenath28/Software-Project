import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import {
  ArrayMaxSize, IsArray, IsBoolean, IsEnum, IsInt, IsNotEmpty, IsOptional, IsString, Max, MaxLength, Min,
} from 'class-validator';
import { Medium, PaperPart, PaperType } from '@prisma/client';

const trim = ({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value);

export class CreatePastPaperDto {
  @ApiProperty({ example: 1 })
  @IsInt() @Min(1)
  subjectId!: number;

  @ApiProperty({ example: '2024 A/L ICT Paper I' })
  @Transform(trim) @IsString() @IsNotEmpty() @MaxLength(200)
  title!: string;

  @ApiProperty({ example: 2024 })
  @IsInt() @Min(1990) @Max(2100)
  year!: number;

  @ApiPropertyOptional({ enum: PaperType, default: PaperType.PAST_PAPER })
  @IsOptional() @IsEnum(PaperType)
  paperType?: PaperType;

  @ApiPropertyOptional({ enum: PaperPart, default: PaperPart.FULL })
  @IsOptional() @IsEnum(PaperPart)
  paperPart?: PaperPart;

  @ApiPropertyOptional({ enum: Medium, default: Medium.SINHALA })
  @IsOptional() @IsEnum(Medium)
  medium?: Medium;

  @ApiPropertyOptional({ type: [Number], description: 'Syllabus topics this paper covers' })
  @IsOptional() @IsArray() @ArrayMaxSize(50) @IsInt({ each: true }) @Min(1, { each: true })
  topicIds?: number[];

  @ApiProperty({ description: 'R2 key returned by POST /uploads/presign (kind: past-paper)' })
  @IsString() @IsNotEmpty()
  paperKey!: string;

  @ApiPropertyOptional({ description: 'R2 key (kind: marking-scheme). Send null on update to remove it.' })
  @IsOptional() @IsString() @IsNotEmpty()
  schemeKey?: string | null;

  @ApiPropertyOptional({ default: true })
  @IsOptional() @IsBoolean()
  isDownloadable?: boolean;

  @ApiPropertyOptional({ default: true })
  @IsOptional() @IsBoolean()
  isPublished?: boolean;
}