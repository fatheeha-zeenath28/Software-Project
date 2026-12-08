import { IsIn, IsInt, IsNotEmpty, IsString, MaxLength, Min } from 'class-validator';
import { UPLOAD_KINDS, UploadKind } from '../storage.rules';

export class PresignUploadDto {
  @IsIn(UPLOAD_KINDS) kind!: UploadKind;
  @IsString() @IsNotEmpty() @MaxLength(200) fileName!: string;
  @IsString() @IsNotEmpty() contentType!: string;
  @IsInt() @Min(1) sizeBytes!: number;
}
