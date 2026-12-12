import { useState } from 'react';
import { Clock, Eye, Video as VideoIcon } from 'lucide-react';
import { api } from '../../api/client';
import { formatBytes, openFileUrl } from '../../api/upload';
import { formatDuration } from '../../api/content';
import type { Video } from '../../api/content';
import StatCard from '../../components/StatCard';
import { Empty, ErrorBox, Loading } from '../../components/Feedback';
import { useLoader } from '../../components/useLoader';

// Teachers upload videos from the mobile app. Here the admin can watch, hide or delete them.
export default function VideosTab() {
  const [search, setSearch] = useState('');
  const { data, loading, error, reload } = useLoader(() => api.get<Video[]>('/videos'));
  const [actionError, setActionError] = useState<string | null>(null);

  const run = async (action: () => Promise<unknown>) => {
    setActionError(null);
    try {
      await action();
      reload();
    } catch (err) {
      setActionError((err as Error).message);
    }
  };

  const videos = (data ?? []).filter((v) => v.title.toLowerCase().includes(search.trim().toLowerCase()));
  const totalMinutes = Math.round((data ?? []).reduce((sum, v) => sum + v.durationSeconds, 0) / 60);

  return (
    <section>
      <div className="stat-grid">
        <StatCard icon={VideoIcon} value={data?.length} label="Videos" />
        <StatCard icon={Eye} value={data ? data.filter((v) => v.isPublished).length : null} label="Published" />
        <StatCard icon={Clock} value={data ? `${totalMinutes} min` : null} label="Total length" />
      </div>

      <div className="filter-bar">
        <input className="search" placeholder="Search videos…" value={search} onChange={(e) => setSearch(e.target.value)} />
      </div>

      <ErrorBox message={error ?? actionError} />
      {loading ? <Loading /> : !videos.length ? <Empty text="No videos yet. Teachers upload them from the mobile app." /> : (
        <table>
          <thead>
            <tr><th>Title</th><th>Subject / Topic</th><th>Teacher</th><th>Length</th><th>Size</th><th>Status</th><th /></tr>
          </thead>
          <tbody>
            {videos.map((v) => (
              <tr key={v.id}>
                <td>
                  <strong>{v.title}</strong>
                  {v.lesson && <div className="muted" style={{ fontSize: '.75rem' }}>Lesson: {v.lesson.title}</div>}
                </td>
                <td>{v.subject?.code ?? '—'} · {v.topic?.title ?? '—'}</td>
                <td>{v.teacher?.fullName ?? '—'}</td>
                <td>{formatDuration(v.durationSeconds)}</td>
                <td>{formatBytes(v.sizeBytes)}</td>
                <td><span className={`badge ${v.isPublished ? 'ok' : 'off'}`}>{v.isPublished ? 'Published' : 'Hidden'}</span></td>
                <td className="actions">
                  <button className="ghost small" onClick={() => run(() => openFileUrl(`/videos/${v.id}/stream-url`))}>Watch</button>
                  <button className="ghost small" onClick={() => run(() => api.patch(`/videos/${v.id}`, { isPublished: !v.isPublished }))}>
                    {v.isPublished ? 'Hide' : 'Publish'}
                  </button>
                  <button className="danger small" onClick={() => {
                    if (confirm(`Delete video "${v.title}"? The file is removed from storage too.`)) {
                      run(() => api.del(`/videos/${v.id}`));
                    }
                  }}>Delete</button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      )}
    </section>
  );
}