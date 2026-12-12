import { Hourglass } from 'lucide-react';

export default function ComingSoon({ title, note }: { title: string; note: string }) {
  return (
    <div className="glow-card coming-soon">
      <Hourglass size={40} className="accent" />
      <h2>{title}</h2>
      <p className="muted">{note}</p>
    </div>
  );
}