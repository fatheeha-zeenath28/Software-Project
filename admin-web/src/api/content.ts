// Shapes returned by Member 4's /videos API and Member 2's /resources API.
// If a teammate's API uses a different field name, change it here only.

export interface Video {
  id: number;
  title: string;
  description: string | null;
  durationSeconds: number;
  sizeBytes: number;
  isPublished: boolean;
  createdAt: string;
  subject?: { id: number; code: string; name: string };
  topic?: { id: number; title: string };
  lesson?: { id: number; title: string } | null;
  teacher?: { id: number; fullName: string };
}

export type ResourceType = 'NOTE' | 'SUPPLEMENTARY';

export interface Resource {
  id: number;
  title: string;
  description: string | null;
  type: ResourceType;
  fileName: string;
  mimeType: string;
  sizeBytes: number;
  isDownloadable: boolean;
  isPublished: boolean;
  createdAt: string;
  subject?: { id: number; code: string; name: string };
  topic?: { id: number; title: string } | null;
  teacher?: { id: number; fullName: string };
}

export const resourceTypeLabel: Record<ResourceType, string> = {
  NOTE: 'Note',
  SUPPLEMENTARY: 'Supplementary',
};

export function formatDuration(seconds: number) {
  if (!seconds) return '—';
  const m = Math.floor(seconds / 60);
  const s = seconds % 60;
  return `${m}:${String(s).padStart(2, '0')}`;
}