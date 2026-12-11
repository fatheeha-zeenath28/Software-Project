import { NavLink, Navigate, Route, Routes } from 'react-router-dom';
import PageHero from '../components/PageHero';
import PastPapersTab from './content/PastPapersTab';
import VideosTab from './content/VideosTab';
import ResourcesTab from './content/ResourcesTab';

const tabs = [
  { to: '/content/past-papers', label: 'Past Papers' },
  { to: '/content/videos', label: 'Videos' },
  { to: '/content/resources', label: 'Notes & Resources' },
];

export default function ContentPage() {
  return (
    <section>
      <PageHero
        title="Content"
        highlight="Management"
        subtitle="Past papers, marking schemes, videos and learning resources stored in Cloudflare R2."
        image="/images/hero-content.jpg"
      />
      <nav className="tabs">
        {tabs.map((t) => (
          <NavLink key={t.to} to={t.to} className={({ isActive }) => `tab${isActive ? ' active' : ''}`}>
            {t.label}
          </NavLink>
        ))}
      </nav>
      <Routes>
        <Route index element={<Navigate to="/content/past-papers" replace />} />
        <Route path="past-papers" element={<PastPapersTab />} />
        <Route path="videos" element={<VideosTab />} />
        <Route path="resources" element={<ResourcesTab />} />
        <Route path="*" element={<Navigate to="/content/past-papers" replace />} />
      </Routes>
    </section>
  );
}