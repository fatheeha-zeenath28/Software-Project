import type { LucideIcon } from 'lucide-react';

interface Props {
  icon: LucideIcon;
  value: number | string | null | undefined;
  label: string;
}

// Shows "—" while the number is loading or not available (never fake numbers).
export default function StatCard({ icon: Icon, value, label }: Props) {
  return (
    <div className="stat-card">
      <div className="stat-icon"><Icon size={22} /></div>
      <div>
        <div className="stat-value">{value ?? '—'}</div>
        <div className="stat-label">{label}</div>
      </div>
    </div>
  );
}