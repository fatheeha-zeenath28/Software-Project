import { api } from './client';

export interface StatsOverview {
  counts: {
    students: number; teachers: number; subjects: number; courses: number; classes: number;
    lessons: number; videos: number; resources: number; pastPapers: number;
  };
  recent: { id: number; title: string; createdAt: string; type: 'LESSON' | 'VIDEO' | 'RESOURCE' | 'PAST_PAPER' }[];
}

export const getStats = () => api.get<StatsOverview>('/stats/overview');