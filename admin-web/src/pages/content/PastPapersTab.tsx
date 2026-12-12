import { useState } from 'react';
import { CalendarDays, FileCheck, Library, Plus } from 'lucide-react';
import { api } from '../../api/client';
import { openFileUrl } from '../../api/upload';
import { mediumLabel, paperPartLabel, paperTypeLabel } from '../../api/pastPapers';
import type { PaperType, PastPaper } from '../../api/pastPapers';
import StatCard from '../../components/StatCard';
import { Empty, ErrorBox, Loading } from '../../components/Feedback';
import { useLoader } from '../../components/useLoader';
import PastPaperForm from './PastPaperForm';

export default function PastPapersTab() {
  const [search, setSearch] = useState('');
  const [year, setYear] = useState('');
  const [paperType, setPaperType] = useState<'' | PaperType>('');
  const [editing, setEditing] = useState<PastPaper | null>(null);
  const [open, setOpen] = useState(false);
  const [actionError, setActionError] = useState<string | null>(null);

  const query = new URLSearchParams();
  if (search.trim()) query.set('search', search.trim());
  if (year) query.set('year', year);
  if (paperType) query.set('paperType', paperType);
  const qs = query.toString();

  const list = useLoader(() => api.get<PastPaper[]>(`/past-papers${qs ? `?${qs}` : ''}`), [qs]);
  const years = useLoader(() => api.get<number[]>('/past-papers/years'));

  const reloadAll = () => {
    list.reload();
    years.reload();
  };

  const openForm = (p: PastPaper | null) => {
    setEditing(p);
    setOpen(true);
  };

  const view = async (p: PastPaper, part: 'paper' | 'scheme') => {
    setActionError(null);
    try {
      await openFileUrl(`/past-papers/${p.id}/file-url?part=${part}`);
    } catch (err) {
      setActionError((err as Error).message);
    }
  };

  const remove = async (p: PastPaper) => {
    if (!confirm(`Delete "${p.title}"? The PDF files are removed from storage too.`)) return;
    setActionError(null);
    try {
      await api.del(`/past-papers/${p.id}`);
      reloadAll();
    } catch (err) {
      setActionError((err as Error).message);
    }
  };

  const papers = list.data ?? [];

  return (
    <section>
      <div className="stat-grid">
        <StatCard icon={Library} value={list.data ? papers.length : null} label="Papers shown" />
        <StatCard icon={FileCheck} value={list.data ? papers.filter((p) => p.hasScheme).length : null} label="With marking scheme" />
        <StatCard icon={CalendarDays} value={years.data?.length} label="Years covered" />
      </div>

      <div className="page-head">
        <div>
          <h1>Past <span className="accent">Papers</span></h1>
          <p>Upload A/L ICT past papers, model papers and marking schemes.</p>
        </div>
        <button onClick={() => openForm(null)}><Plus size={16} /> Add past paper</button>
      </div>

      <div className="filter-bar">
        <input className="search" placeholder="Search by title…" value={search} onChange={(e) => setSearch(e.target.value)} />
        <select value={year} onChange={(e) => setYear(e.target.value)}>
          <option value="">All years</option>
          {years.data?.map((y) => <option key={y} value={y}>{y}</option>)}
        </select>
        <select value={paperType} onChange={(e) => setPaperType(e.target.value as '' | PaperType)}>
          <option value="">All types</option>
          {Object.entries(paperTypeLabel).map(([v, l]) => <option key={v} value={v}>{l}</option>)}
        </select>
      </div>

      <ErrorBox message={list.error ?? actionError} />
      {list.loading ? <Loading /> : !papers.length ? <Empty text="No past papers yet. Click “Add past paper”." /> : (
        <table>
          <thead>
            <tr>
              <th>Year</th><th>Title</th><th>Type</th><th>Medium</th><th>Topics</th>
              <th>Scheme</th><th>Status</th><th />
            </tr>
          </thead>
          <tbody>
            {papers.map((p) => (
              <tr key={p.id}>
                <td><strong>{p.year}</strong></td>
                <td>
                  {p.title}
                  <div className="muted" style={{ fontSize: '.75rem' }}>{paperPartLabel[p.paperPart]}</div>
                </td>
                <td>{paperTypeLabel[p.paperType]}</td>
                <td>{mediumLabel[p.medium]}</td>
                <td>{p.topics.length ? p.topics.map((t) => <span key={t.id} className="chip">{t.title}</span>) : <span className="muted">—</span>}</td>
                <td>{p.hasScheme ? <span className="badge ok">Yes</span> : <span className="badge off">No</span>}</td>
                <td>
                  <span className={`badge ${p.isPublished ? 'ok' : 'off'}`}>{p.isPublished ? 'Published' : 'Hidden'}</span>
                  {!p.isDownloadable && <div><span className="badge warn">Preview only</span></div>}
                </td>
                <td className="actions">
                  <button className="ghost small" onClick={() => view(p, 'paper')}>View</button>
                  {p.hasScheme && <button className="ghost small" onClick={() => view(p, 'scheme')}>Scheme</button>}
                  <button className="ghost small" onClick={() => openForm(p)}>Edit</button>
                  <button className="danger small" onClick={() => remove(p)}>Delete</button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      )}

      <PastPaperForm open={open} editing={editing} onClose={() => setOpen(false)} onSaved={reloadAll} />
    </section>
  );
}