import { api } from './client';

export type UploadKind = 'video' | 'resource' | 'past-paper' | 'marking-scheme';

interface Presign {
  key: string;
  uploadUrl: string;
  expiresIn: number;
  headers: Record<string, string>;
}

const byExtension: Record<string, string> = {
  pdf: 'application/pdf',
  mp4: 'video/mp4',
  docx: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  pptx: 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  png: 'image/png',
  jpg: 'image/jpeg',
  jpeg: 'image/jpeg',
};

export function contentTypeOf(file: File) {
  if (file.type) return file.type;
  const ext = file.name.split('.').pop()?.toLowerCase() ?? '';
  return byExtension[ext] ?? 'application/octet-stream';
}

/** Step 2 of an upload: send the file straight to Cloudflare R2, reporting progress (0..1). */
export function putFile(url: string, file: File, contentType: string, onProgress: (p: number) => void) {
  return new Promise<void>((resolve, reject) => {
    const xhr = new XMLHttpRequest();
    xhr.open('PUT', url);
    xhr.setRequestHeader('Content-Type', contentType);
    xhr.upload.onprogress = (e) => {
      if (e.lengthComputable) onProgress(e.loaded / e.total);
    };
    xhr.onload = () => (xhr.status >= 200 && xhr.status < 300
      ? resolve()
      : reject(new Error(`Upload failed (${xhr.status})`)));
    xhr.onerror = () => reject(new Error('Upload blocked. Check the R2 bucket CORS policy.'));
    xhr.send(file);
  });
}

/**
 * Full upload: 1) ask the backend for a presigned URL, 2) PUT the file to R2.
 * Returns the storage key. Step 3 (saving the record) is done by the caller.
 */
export async function uploadFile(kind: UploadKind, file: File, onProgress: (p: number) => void) {
  const contentType = contentTypeOf(file);
  const presign = await api.post<Presign>('/uploads/presign', {
    kind,
    fileName: file.name,
    contentType,
    sizeBytes: file.size,
  });
  await putFile(presign.uploadUrl, file, contentType, onProgress);
  onProgress(1);
  return presign.key;
}

/** Opens a private R2 link in a new tab. The tab is opened first so pop-up blockers allow it. */
export async function openFileUrl(path: string) {
  const tab = window.open('', '_blank');
  try {
    const { url } = await api.get<{ url: string }>(path);
    if (tab) {
      tab.opener = null;
      tab.location.href = url;
    } else {
      window.location.href = url;
    }
  } catch (e) {
    tab?.close();
    throw e;
  }
}

export function formatBytes(bytes: number | null | undefined) {
  if (!bytes) return '—';
  if (bytes < 1024 * 1024) return `${Math.max(1, Math.round(bytes / 1024))} KB`;
  return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
}