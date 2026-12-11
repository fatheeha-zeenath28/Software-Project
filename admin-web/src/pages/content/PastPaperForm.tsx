import { useEffect, useMemo, useState } from 'react';
import type { FormEvent } from 'react';
import { api } from '../../api/client';
import type { Medium, Subject, TopicNode } from '../../api/types';
import { formatBytes, uploadFile } from '../../api/upload';
import { mediumLabel, paperPartLabel, paperTypeLabel } from '../../api/pastPapers';
import type { PaperPart, PaperType, PastPaper } from '../../api/pastPapers';
import Modal from '../../components/Modal';
import { ErrorBox } from '../../components/Feedback';
import { useLoader } from '../../components/useLoader';

const MAX_PDF_BYTES = 20 * 1024 * 1024;

interface Props {
  open: boolean;
  editing: PastPaper | null;
  onClose: () => void;
  onSaved: () => void;
}

function flatten(nodes: TopicNode[], depth = 0, out: { id: number; label: string }[] = []) {
  for (const n of nodes) {
    out.push({ id: n.id, label: `${'— '.repeat(depth)}${n.title}` });
    flatten(n.children, depth + 1, out);
  }
  return out;
}

function checkPdf(file: File | null, what: string): string | null {
  if (!file) return null;
  const isPdf = file.type === 'application/pdf' || file.name.toLowerCase().endsWith('.pdf');
  if (!isPdf) return `${what} must be a PDF file`;
  if (file.size > MAX_PDF_BYTES) return `${what} is too large (max 20 MB)`;
  return null;
}

const blank = {
  subjectId: '',
  title: '',
  year: String(new Date().getFullYear() - 1),
  paperType: 'PAST_PAPER' as PaperType,
  paperPart: 'PAPER_I' as PaperPart,
  medium: 'SINHALA' as Medium,
  topicIds: [] as number[],
  isDownloadable: true,
  isPublished: true,
  removeScheme: false,
};

export default function PastPaperForm({ open, editing, onClose, onSaved }: Props) {
  const subjects = useLoader(() => api.get<Subject[]>('/subjects'));
  const [form, setForm] = useState(blank);
  const [paperFile, setPaperFile] = useState<File | null>(null);
  const [schemeFile, setSchemeFile] = useState<File | null>(null);
  const [progress, setProgress] = useState({ paper: 0, scheme: 0 });
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  // Reset the form every time the dialog opens.
  useEffect(() => {
    if (!open) return;
    setForm(editing ? {
      subjectId: String(editing.subjectId),
      title: editing.title,
      year: String(editing.year),
      paperType: editing.paperType,
      paperPart: editing.paperPart,
      medium: editing.medium,
      topicIds: editing.topics.map((t) => t.id),
      isDownloadable: editing.isDownloadable,
      isPublished: editing.isPublished,
      removeScheme: false,
    } : blank);
    setPaperFile(null);
    setSchemeFile(null);
    setProgress({ paper: 0, scheme: 0 });
    setError(null);
  }, [open, editing]);

  // Pick the first subject for a new paper.
  useEffect(() => {
    if (open && !form.subjectId && subjects.data?.length) {
      setForm((f) => ({ ...f, subjectId: String(subjects.data![0].id) }));
    }
  }, [open, form.subjectId, subjects.data]);

  const topics = useLoader<TopicNode[]>(
    () => (form.subjectId ? api.get<TopicNode[]>(`/topics/tree?subjectId=${form.subjectId}`) : Promise.resolve([])),
    [form.subjectId],
  );
  const topicOptions = useMemo(() => flatten(topics.data ?? []), [topics.data]);

  const toggleTopic = (id: number) =>
    setForm((f) => ({
      ...f,
      topicIds: f.topicIds.includes(id) ? f.topicIds.filter((t) => t !== id) : [...f.topicIds, id],
    }));

  const suggestedTitle = () =>
    `${form.year} A/L ICT ${form.paperType === 'MODEL_PAPER' ? 'Model ' : ''}${paperPartLabel[form.paperPart]}`;

  const validate = (): string | null => {
    if (!form.subjectId) return 'Choose a subject';
    const year = Number(form.year);
    if (!Number.isInteger(year) || year < 1990 || year > 2100) return 'Year must be between 1990 and 2100';
    if (!editing && !paperFile) return 'Choose the question paper PDF';
    return checkPdf(paperFile, 'Question paper') ?? checkPdf(schemeFile, 'Marking scheme');
  };

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    const v = validate();
    if (v) return setError(v);
    setSaving(true);
    setError(null);
    try {
      // Steps 1 + 2: upload the files to R2 first.
      const paperKey = paperFile
        ? await uploadFile('past-paper', paperFile, (p) => setProgress((s) => ({ ...s, paper: p })))
        : undefined;
      const schemeKey = schemeFile
        ? await uploadFile('marking-scheme', schemeFile, (p) => setProgress((s) => ({ ...s, scheme: p })))
        : undefined;

      // Step 3: save the record. The backend checks the files really are in R2.
      const body = {
        subjectId: Number(form.subjectId),
        title: form.title.trim() || suggestedTitle(),
        year: Number(form.year),
        paperType: form.paperType,
        paperPart: form.paperPart,
        medium: form.medium,
        topicIds: form.topicIds,
        isDownloadable: form.isDownloadable,
        isPublished: form.isPublished,
        ...(paperKey ? { paperKey } : {}),
        ...(schemeKey ? { schemeKey } : editing && form.removeScheme ? { schemeKey: null } : {}),
      };
      if (editing) await api.patch(`/past-papers/${editing.id}`, body);
      else await api.post('/past-papers', body);
      onSaved();
      onClose();
    } catch (err) {
      setError((err as Error).message);
    } finally {
      setSaving(false);
    }
  };

  const set = <K extends keyof typeof blank>(key: K, value: (typeof blank)[K]) =>
    setForm((f) => ({ ...f, [key]: value }));

  return (
    <Modal title={editing ? 'Edit past paper' : 'Add past paper'} open={open} onClose={saving ? () => {} : onClose}>
      <form onSubmit={submit} className="form">
        <label>Subject *
          <select value={form.subjectId} onChange={(e) => setForm({ ...form, subjectId: e.target.value, topicIds: [] })}>
            {subjects.data?.map((s) => <option key={s.id} value={s.id}>{s.code} – {s.name}</option>)}
          </select>
        </label>

        <div className="row3">
          <label>Year *
            <input type="number" min={1990} max={2100} value={form.year} onChange={(e) => set('year', e.target.value)} />
          </label>
          <label>Type
            <select value={form.paperType} onChange={(e) => set('paperType', e.target.value as PaperType)}>
              {Object.entries(paperTypeLabel).map(([v, l]) => <option key={v} value={v}>{l}</option>)}
            </select>
          </label>
          <label>Part
            <select value={form.paperPart} onChange={(e) => set('paperPart', e.target.value as PaperPart)}>
              {Object.entries(paperPartLabel).map(([v, l]) => <option key={v} value={v}>{l}</option>)}
            </select>
          </label>
        </div>

        <div className="row">
          <label>Medium
            <select value={form.medium} onChange={(e) => set('medium', e.target.value as Medium)}>
              {Object.entries(mediumLabel).map(([v, l]) => <option key={v} value={v}>{l}</option>)}
            </select>
          </label>
          <label>Title
            <input placeholder={suggestedTitle()} value={form.title} onChange={(e) => set('title', e.target.value)} />
          </label>
        </div>

        <label>Syllabus topics covered
          <div className="checkbox-list">
            {!topicOptions.length && <span className="muted">No topics for this subject yet.</span>}
            {topicOptions.map((t) => (
              <label key={t.id}>
                <input type="checkbox" checked={form.topicIds.includes(t.id)} onChange={() => toggleTopic(t.id)} />
                {t.label}
              </label>
            ))}
          </div>
        </label>

        <label>Question paper (PDF, max 20 MB) {editing ? '– leave empty to keep the current file' : '*'}
          <input type="file" accept="application/pdf,.pdf" onChange={(e) => setPaperFile(e.target.files?.[0] ?? null)} />
          {paperFile && <span className="muted">{paperFile.name} · {formatBytes(paperFile.size)}</span>}
          {saving && paperFile && <div className="progress"><span style={{ width: `${progress.paper * 100}%` }} /></div>}
        </label>

        <label>Marking scheme (PDF, optional)
          <input type="file" accept="application/pdf,.pdf" onChange={(e) => setSchemeFile(e.target.files?.[0] ?? null)} />
          {schemeFile && <span className="muted">{schemeFile.name} · {formatBytes(schemeFile.size)}</span>}
          {saving && schemeFile && <div className="progress"><span style={{ width: `${progress.scheme * 100}%` }} /></div>}
        </label>

        {editing?.hasScheme && !schemeFile && (
          <label className="check">
            <input type="checkbox" checked={form.removeScheme} onChange={(e) => set('removeScheme', e.target.checked)} />
            Remove the current marking scheme
          </label>
        )}

        <label className="check">
          <input type="checkbox" checked={form.isDownloadable} onChange={(e) => set('isDownloadable', e.target.checked)} />
          Students can download (otherwise preview only)
        </label>
        <label className="check">
          <input type="checkbox" checked={form.isPublished} onChange={(e) => set('isPublished', e.target.checked)} />
          Published (visible to students)
        </label>

        <ErrorBox message={error} />
        <div className="form-actions">
          <button type="button" className="ghost" onClick={onClose} disabled={saving}>Cancel</button>
          <button type="submit" disabled={saving}>{saving ? 'Uploading…' : 'Save'}</button>
        </div>
      </form>
    </Modal>
  );
}