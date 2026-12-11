import { useState } from 'react';
import { Download, Eye, FileText } from 'lucide-react';
import { api } from '../../api/client';
import { formatBytes, openFileUrl } from '../../api/upload';
import { resourceTypeLabel } from '../../api/content';
import type { Resource, ResourceType } from '../../api/content';
import StatCard from '../../components/StatCard';
import { Empty, ErrorBox, Loading } from '../../components/Feedback';
import { useLoader } from '../../components/useLoader';

// Teachers upload notes from the mobile app. Here the admin can open, hide or delete them.
export default function ResourcesTab() {
  const [search, setSearch] = useState('');
  const [type, setType] = useState<'' | ResourceType>('');
  const query = new URLSearchParams();
  if (search.trim()) query.set('search', search.trim());
  if (type) query.set('type', type);
  const qs = query.toString();

  const { data, loading, error, reload } = useLoader(() => api.get<Resource[]>(`/resources${qs ? `?${qs}` : ''}`), [qs]);
  const [actionError, setActionError] = useState<string | null>(null);

  const run = async (action: () => Promise<unknown>, reloadAfter = true) => {
    setActionError(null);
    try {
      await action();
      if (reloadAfter) reload();
    } catch (err) {
      setActionError((err as Error).message);
    }
  };

  const resources = data ?? [];

  return (
    <section>
      <div className="stat-grid">
        <StatCard icon={FileText} value={data?.length} label="Resources shown" />
        <StatCard icon={Eye} value={data ? resources.filter((r) => r.isPublished).length : null} label="Published" />
        <StatCard icon={Download} value={data ? resources.filter((r) => r.isDownloadable).length : null} label="Downloadable" />
      </div>

      <div className="filter-bar">
        <input className="search" placeholder="Search resources…" value={search} onChange={(e) => setSearch(e.target.value)} />
        <select value={type} onChange={(e) => setType(e.target.value as '' | ResourceType)}>
          <option value="">All types</option>
          {Object.entries(resourceTypeLabel).map(([v, l]) => <option key={v} value={v}>{l}</option>)}
        </select>
      </div>

      <ErrorBox message={error ?? actionError} />
      {loading ? <Loading /> : !resources.length ? <Empty text="No resources yet. Teachers upload them from the mobile app." /> : (
        <table>
          <thead>
            <tr><th>Title</th><th>Type</th><th>Subject / Topic</th><th>Teacher</th><th>Size</th><th>Status</th><th /></tr>
          </thead>
          <tbody>
            {resources.map((r) => (
              <tr key={r.id}>
                <td>
                  <strong>{r.title}</strong>
                  <div className="muted" style={{ fontSize: '.75rem' }}>{r.fileName}</div>
                </td>
                <td><span className="chip">{resourceTypeLabel[r.type]}</span></td>
                <td>{r.subject?.code ?? '—'} · {r.topic?.title ?? 'Whole subject'}</td>
                <td>{r.teacher?.fullName ?? '—'}</td>
                <td>{formatBytes(r.sizeBytes)}</td>
                <td>
                  <span className={`badge ${r.isPublished ? 'ok' : 'off'}`}>{r.isPublished ? 'Published' : 'Hidden'}</span>
                  {!r.isDownloadable && <div><span className="badge warn">Preview only</span></div>}
                </td>
                <td className="actions">
                  <button className="ghost small" onClick={() => run(() => openFileUrl(`/resources/${r.id}/file-url`), false)}>Open</button>
                  <button className="ghost small" onClick={() => run(() => api.patch(`/resources/${r.id}`, { isPublished: !r.isPublished }))}>
                    {r.isPublished ? 'Hide' : 'Publish'}
                  </button>
                  <button className="danger small" onClick={() => {
                    if (confirm(`Delete "${r.title}"? The file is removed from storage too.`)) {
                      run(() => api.del(`/resources/${r.id}`));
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