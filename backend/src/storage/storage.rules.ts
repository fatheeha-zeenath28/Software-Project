export const UPLOAD_KINDS = ['video', 'resource', 'past-paper', 'marking-scheme'] as const;
export type UploadKind = (typeof UPLOAD_KINDS)[number];

const MB = 1024 * 1024;
export const UPLOAD_RULES: Record<UploadKind, { folder: string; maxBytes: number; types: string[] }> = {
  video: { folder: 'videos', maxBytes: 500 * MB, types: ['video/mp4', 'video/webm', 'video/quicktime'] },
  resource: {
    folder: 'resources', maxBytes: 25 * MB,
    types: ['application/pdf', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'application/vnd.openxmlformats-officedocument.presentationml.presentation', 'image/png', 'image/jpeg'],
  },
  'past-paper': { folder: 'past-papers', maxBytes: 20 * MB, types: ['application/pdf'] },
  'marking-scheme': { folder: 'marking-schemes', maxBytes: 20 * MB, types: ['application/pdf'] },
};
