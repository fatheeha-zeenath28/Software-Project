import { NavLink, Navigate, Route, Routes } from 'react-router-dom';
import PageHero from '../components/PageHero';
import SubjectsPage from './SubjectsPage';
import CoursesPage from './CoursesPage';
import ClassesPage from './ClassesPage';
import AssignmentsPage from './AssignmentsPage';
import SyllabusPage from './SyllabusPage';

const tabs = [
  { to: '/academic/subjects', label: 'Subjects' },
  { to: '/academic/courses', label: 'Courses' },
  { to: '/academic/classes', label: 'Classes' },
  { to: '/academic/assignments', label: 'Teacher Assignment' },
  { to: '/academic/syllabus', label: 'Syllabus & Topics' },
];

// The 5 Sprint 1 pages, shown as tabs under one "Academic Management" page.
export default function AcademicPage() {
  return (
    <section>
      <PageHero
        title="Academic"
        highlight="Management"
        subtitle="Subjects, courses, classes, teacher assignments and the A/L ICT syllabus."
        image="/images/hero-academic.jpg"
      />
      <nav className="tabs">
        {tabs.map((t) => (
          <NavLink key={t.to} to={t.to} className={({ isActive }) => `tab${isActive ? ' active' : ''}`}>
            {t.label}
          </NavLink>
        ))}
      </nav>
      <Routes>
        <Route index element={<Navigate to="/academic/subjects" replace />} />
        <Route path="subjects" element={<SubjectsPage />} />
        <Route path="courses" element={<CoursesPage />} />
        <Route path="classes" element={<ClassesPage />} />
        <Route path="assignments" element={<AssignmentsPage />} />
        <Route path="syllabus" element={<SyllabusPage />} />
        <Route path="*" element={<Navigate to="/academic/subjects" replace />} />
      </Routes>
    </section>
  );
}