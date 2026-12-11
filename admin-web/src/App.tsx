import { useState } from 'react';
import { Navigate, Route, Routes } from 'react-router-dom';
import Sidebar from './components/Sidebar';
import TopBar from './components/TopBar';
import ComingSoon from './components/ComingSoon';
import AcademicPage from './pages/AcademicPage';
import DashboardPage from './pages/DashboardPage';

export default function App() {
  const [navOpen, setNavOpen] = useState(false);

  return (
    <div className="layout">
      <Sidebar open={navOpen} onNavigate={() => setNavOpen(false)} />
      <div className="app-main">
        <TopBar onMenu={() => setNavOpen((o) => !o)} />
        <main className="content">
          <Routes>
            <Route path="/" element={<Navigate to="/dashboard" replace />} />
            <Route path="/dashboard" element={<DashboardPage />} />
            <Route path="/academic/*" element={<AcademicPage />} />
            <Route path="/content/*" element={<ComingSoon title="Content Management" note="Built in commit C4." />} />
            {/* Old Sprint 1 links still work */}
            <Route path="/subjects" element={<Navigate to="/academic/subjects" replace />} />
            <Route path="/courses" element={<Navigate to="/academic/courses" replace />} />
            <Route path="/classes" element={<Navigate to="/academic/classes" replace />} />
            <Route path="/assignments" element={<Navigate to="/academic/assignments" replace />} />
            <Route path="/syllabus" element={<Navigate to="/academic/syllabus" replace />} />
            <Route path="*" element={<Navigate to="/dashboard" replace />} />
          </Routes>
        </main>
      </div>
    </div>
  );
}