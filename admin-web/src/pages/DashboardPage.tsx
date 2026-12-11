import { Link } from 'react-router-dom';
import {
  BookOpen, CalendarPlus, FileText, FolderOpen, GraduationCap, Library,
  ListTree, School, UserPlus, Users, Video,
} from 'lucide-react';
import type { LucideIcon } from 'lucide-react';
import PageHero from '../components/PageHero';
import StatCard from '../components/StatCard';
import { ErrorBox, Loading } from '../components/Feedback';
import { useLoader } from '../components/useLoader';
import { getStats } from '../api/stats';
import type { StatsOverview } from '../api/stats';

const recentIcon: Record<StatsOverview['recent'][number]['type'], LucideIcon> = {
  LESSON: BookOpen,
  VIDEO: Video,
  RESOURCE: FileText,
  PAST_PAPER: Library,
};
const recentLabel: Record<StatsOverview['recent'][number]['type'], string> = {
  LESSON: 'New lesson',
  VIDEO: 'New video',
  RESOURCE: 'New resource',
  PAST_PAPER: 'New past paper',
};

function timeAgo(iso: string) {
  const mins = Math.round((Date.now() - new Date(iso).getTime()) / 60000);
  if (mins < 1) return 'just now';
  if (mins < 60) return `${mins} min ago`;
  const hours = Math.round(mins / 60);
  if (hours < 24) return `${hours} h ago`;
  return `${Math.round(hours / 24)} d ago`;
}

export default function DashboardPage() {
  const { data, loading, error } = useLoader(getStats);
  const c = data?.counts;

  return (
    <section>
      <PageHero
        title="Welcome Back,"
        highlight="Admin!"
        subtitle="Here is what is happening on the A/L ICT platform today."
        image="/images/hero-dashboard.jpg"
      >
        <Link to="/content/past-papers"><button>Upload past paper</button></Link>
        <Link to="/academic/subjects"><button className="ghost">Manage subjects</button></Link>
      </PageHero>

      <ErrorBox message={error} />

      <div className="stat-grid">
        <StatCard icon={Users} value={c?.students} label="Students" />
        <StatCard icon={GraduationCap} value={c?.teachers} label="Teachers" />
        <StatCard icon={School} value={c?.classes} label="Classes" />
        <StatCard icon={BookOpen} value={c?.lessons} label="Lessons" />
        <StatCard icon={Video} value={c?.videos} label="Videos" />
        <StatCard icon={FileText} value={c?.resources} label="Resources" />
        <StatCard icon={Library} value={c?.pastPapers} label="Past papers" />
        <StatCard icon={ListTree} value={c?.subjects} label="Subjects" />
      </div>

      <div className="two-col">
        <div className="glow-card">
          <h2>Recent <span className="accent">Activity</span></h2>
          {loading ? <Loading /> : !data?.recent.length ? (
            <p className="muted">Nothing added yet.</p>
          ) : (
            <ul className="activity-list">
              {data.recent.map((r) => {
                const Icon = recentIcon[r.type];
                return (
                  <li key={`${r.type}-${r.id}`}>
                    <span className="stat-icon" style={{ width: 36, height: 36 }}><Icon size={18} /></span>
                    <div>
                      <div className="muted" style={{ fontSize: '.74rem' }}>{recentLabel[r.type]}</div>
                      {r.title}
                    </div>
                    <span className="when">{timeAgo(r.createdAt)}</span>
                  </li>
                );
              })}
            </ul>
          )}
        </div>

        <div className="glow-card">
          <h2>Quick <span className="accent">Actions</span></h2>
          <div className="quick-actions">
            <Link to="/academic/subjects"><ListTree size={18} /> Add subject</Link>
            <Link to="/academic/courses"><CalendarPlus size={18} /> Add course</Link>
            <Link to="/academic/classes"><School size={18} /> Add class</Link>
            <Link to="/academic/assignments"><UserPlus size={18} /> Assign teacher</Link>
            <Link to="/academic/syllabus"><BookOpen size={18} /> Edit syllabus</Link>
            <Link to="/content/past-papers"><FolderOpen size={18} /> Past papers</Link>
          </div>
        </div>
      </div>
    </section>
  );
}