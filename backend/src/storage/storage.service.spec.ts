import { BadRequestException } from '@nestjs/common';
import { S3Client } from '@aws-sdk/client-s3';
import { StorageService } from './storage.service';

describe('StorageService', () => {
  const config: any = {
    get: (key: string) =>
      ({
        R2_ACCOUNT_ID: 'account',
        R2_ACCESS_KEY_ID: 'access',
        R2_SECRET_ACCESS_KEY: 'secret',
        R2_BUCKET: 'alict-media',
      })[key],
  };

  it('creates a short-lived signed upload URL for allowed files', async () => {
    const service = new StorageService(config);
    const result = await service.createUploadUrl(
      'video',
      'lesson.mp4',
      'video/mp4',
      1024,
    );
    expect(result.key).toMatch(/^videos\/\d{4}\/[0-9a-f-]+\.mp4$/i);
    expect(result.uploadUrl).toContain('X-Amz-Signature=');
    expect(result.expiresIn).toBe(900);
    expect(result.headers).toEqual({ 'Content-Type': 'video/mp4' });
  });

  it('rejects an unsupported media type or oversized file before signing', async () => {
    const service = new StorageService(config);
    await expect(
      service.createUploadUrl(
        'past-paper',
        'paper.exe',
        'application/octet-stream',
        100,
      ),
    ).rejects.toBeInstanceOf(BadRequestException);
    await expect(
      service.createUploadUrl(
        'past-paper',
        'paper.pdf',
        'application/pdf',
        21 * 1024 * 1024,
      ),
    ).rejects.toBeInstanceOf(BadRequestException);
  });

  it('checks the stored object content type and size before accepting it', async () => {
    const service = new StorageService(config);
    const send = jest
      .spyOn(S3Client.prototype, 'send')
      .mockResolvedValue({
        ContentLength: 2048,
        ContentType: 'video/mp4',
      } as never);
    await expect(
      service.verifyUpload('video', 'videos/2026/video.mp4'),
    ).resolves.toEqual({ sizeBytes: 2048, mimeType: 'video/mp4' });
    send.mockResolvedValue({
      ContentLength: 99,
      ContentType: 'text/plain',
    } as never);
    await expect(
      service.verifyUpload('video', 'videos/2026/video.txt'),
    ).rejects.toBeInstanceOf(BadRequestException);
    send.mockRestore();
  });
});
