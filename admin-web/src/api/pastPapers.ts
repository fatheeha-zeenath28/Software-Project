import type { Medium } from './types';

export type PaperType = 'PAST_PAPER' | 'MODEL_PAPER';
export type PaperPart = 'PAPER_I' | 'PAPER_II' | 'FULL';

export interface PastPaper {
  id: number;
  subjectId: number;
  title: string;
  year: number;
  paperType: PaperType;
  paperPart: PaperPart;
  medium: Medium;
  paperSizeBytes: number;
  schemeSizeBytes: number | null;
  hasScheme: boolean;
  isDownloadable: boolean;
  isPublished: boolean;
  createdAt: string;
  subject: { id: number; code: string; name: string };
  topics: { id: number; title: string }[];
}

export const paperTypeLabel: Record<PaperType, string> = {
  PAST_PAPER: 'Past paper',
  MODEL_PAPER: 'Model paper',
};
export const paperPartLabel: Record<PaperPart, string> = {
  PAPER_I: 'Paper I',
  PAPER_II: 'Paper II',
  FULL: 'Full paper',
};
export const mediumLabel: Record<Medium, string> = {
  SINHALA: 'Sinhala',
  ENGLISH: 'English',
  TAMIL: 'Tamil',
};