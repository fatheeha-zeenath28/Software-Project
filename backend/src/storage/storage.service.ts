import { BadRequestException, Injectable, ServiceUnavailableException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { DeleteObjectCommand, GetObjectCommand, HeadObjectCommand, PutObjectCommand, S3Client } from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { randomUUID } from 'crypto';
import { extname } from 'path';
import { UPLOAD_RULES, UploadKind } from './storage.rules';

@Injectable()
export class StorageService {
  private s3?: S3Client;
  private readonly bucket: string;
  private readonly uploadTtl: number;
  private readonly downloadTtl: number;

  constructor(private readonly config: ConfigService) {
    this.bucket = config.get<string>('R2_BUCKET') ?? 'alict-media';
    this.uploadTtl = Number(config.get('UPLOAD_URL_TTL_SECONDS') ?? 900);
    this.downloadTtl = Number(config.get('DOWNLOAD_URL_TTL_SECONDS') ?? 3600);
  }

  private client() {
    if (this.s3) return this.s3;
    const accountId = this.config.get<string>('R2_ACCOUNT_ID');
    const accessKeyId = this.config.get<string>('R2_ACCESS_KEY_ID');
    const secretAccessKey = this.config.get<string>('R2_SECRET_ACCESS_KEY');
    if (!accountId || !accessKeyId || !secretAccessKey) throw new ServiceUnavailableException('R2 storage is not configured');
    this.s3 = new S3Client({
      region: 'auto', endpoint: `https://${accountId}.r2.cloudflarestorage.com`,
      credentials: { accessKeyId, secretAccessKey },
    });
    return this.s3;
  }

  async createUploadUrl(kind: UploadKind, fileName: string, contentType: string, sizeBytes: number) {
    const rule = UPLOAD_RULES[kind];
    if (!rule) throw new BadRequestException('Unknown upload kind');
    if (!rule.types.includes(contentType)) throw new BadRequestException(`File type ${contentType} is not allowed for ${kind}`);
    if (!Number.isSafeInteger(sizeBytes) || sizeBytes <= 0 || sizeBytes > rule.maxBytes) {
      throw new BadRequestException(`File too large. Maximum for ${kind} is ${rule.maxBytes / (1024 * 1024)} MB`);
    }
    const ext = extname(fileName).toLowerCase().replace(/[^.a-z0-9]/g, '').slice(0, 10);
    const key = `${rule.folder}/${new Date().getFullYear()}/${randomUUID()}${ext}`;
    const uploadUrl = await getSignedUrl(this.client(), new PutObjectCommand({ Bucket: this.bucket, Key: key, ContentType: contentType }), { expiresIn: this.uploadTtl });
    return { key, uploadUrl, expiresIn: this.uploadTtl, headers: { 'Content-Type': contentType } };
  }

  async verifyUpload(kind: UploadKind, key: string) {
    const rule = UPLOAD_RULES[kind];
    if (!rule || !key.startsWith(`${rule.folder}/`) || key.includes('..')) throw new BadRequestException('Invalid storage key');
    let head;
    try { head = await this.client().send(new HeadObjectCommand({ Bucket: this.bucket, Key: key })); }
    catch { throw new BadRequestException('File not found in storage. Upload it first.'); }
    const size = head.ContentLength ?? 0;
    const type = head.ContentType ?? '';
    if (size <= 0 || size > rule.maxBytes || !rule.types.includes(type)) {
      await this.delete(key);
      throw new BadRequestException('Uploaded file breaks the upload rules and was removed');
    }
    return { sizeBytes: size, mimeType: type };
  }

  async getDownloadUrl(key: string, downloadName?: string) {
    const safeName = downloadName?.replace(/[^\w.\- ]/g, '_');
    const url = await getSignedUrl(this.client(), new GetObjectCommand({
      Bucket: this.bucket, Key: key,
      ...(safeName ? { ResponseContentDisposition: `attachment; filename="${safeName}"` } : {}),
    }), { expiresIn: this.downloadTtl });
    return { url, expiresIn: this.downloadTtl };
  }

  async delete(key: string) { await this.client().send(new DeleteObjectCommand({ Bucket: this.bucket, Key: key })); }
}
