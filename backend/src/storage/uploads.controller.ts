import { Body, Controller, Post } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { Role } from '@prisma/client';
import { Roles } from '../common/auth/roles.decorator';
import { PresignUploadDto } from './dto/presign-upload.dto';
import { StorageService } from './storage.service';

@ApiTags('Uploads')
@Controller('uploads')
export class UploadsController {
  constructor(private readonly storage: StorageService) {}
  @Roles(Role.TEACHER, Role.ADMIN)
  @Post('presign')
  presign(@Body() dto: PresignUploadDto) { return this.storage.createUploadUrl(dto.kind, dto.fileName, dto.contentType, dto.sizeBytes); }
}
