import { NavLink } from 'react-router-dom';
import {
  Bell, Bot, ClipboardCheck, FileText, FolderOpen, GraduationCap,
  LayoutDashboard, Settings, Trophy, Users,
} from 'lucide-react';
import type { LucideIcon } from 'lucide-react';

interface Item { to: string; label: string; icon: LucideIcon; sprint?: number }

// Items with a sprint number are built later. They are shown greyed out.
const main: Item[] = [
  { to: '/dashboard', label: 'Dashboard', icon: LayoutDashboard },
  { to: '/academic', label: 'Academic Management', icon: GraduationCap },
  { to: '/content', label: 'Content Management', icon: FolderOpen },
];
const later: Item[] = [
  { to: '/quizzes', label: 'Quiz & Assessment', icon: ClipboardCheck, sprint: 3 },
  { to: '/exams', label: 'Examinations', icon: FileText, sprint: 4 },
  { to: '/ai', label: 'AI Assistant', icon: Bot, sprint: 5 },
  { to: '/rankings', label: 'Analytics & Rankings', icon: Trophy, sprint: 5 },
  { to: '/users', label: 'User Management', icon: Users, sprint: 6 },
  { to: '/notifications', label: 'Notifications', icon: Bell, sprint: 6 },
  { to: '/settings', label: 'Settings', icon: Settings, sprint: 6 },
];

export default function Sidebar({ open, onNavigate }: { open: boolean; onNavigate: () => void }) {
  return (
    <aside className={`sidebar${open ? ' open' : ''}`}>
      <div className="brand">
        <div className="brand-logo"><GraduationCap size={24} /></div>
        <div className="brand-name">
          A/L ICT
          <small>Learn · Practice · Excel</small>
        </div>
      </div>

      <nav>
        {main.map(({ to, label, icon: Icon }) => (
          <NavLink key={to} to={to} onClick={onNavigate}>
            <Icon className="nav-icon" />
            <span>{label}</span>
          </NavLink>
        ))}
      </nav>

      <div className="nav-section">Coming in later sprints</div>
      <nav>
        {later.map(({ to, label, icon: Icon, sprint }) => (
          <span key={to} className="nav-disabled" title={`Built in Sprint ${sprint}`}>
            <Icon className="nav-icon" />
            <span>{label}</span>
            <span className="nav-badge">S{sprint}</span>
          </span>
        ))}
      </nav>

      <div className="mock-user">
        <div>Signed in as</div>
        <strong>Test Admin</strong>
        <span>Real login arrives in Sprint 6</span>
      </div>
    </aside>
  );
}