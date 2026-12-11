import type { CSSProperties, ReactNode } from 'react';

interface Props {
  title: string;
  highlight?: string;     // second word, shown in orange
  subtitle?: string;
  image?: string;         // e.g. '/images/hero-dashboard.jpg' (optional)
  children?: ReactNode;   // buttons on the right
}

export default function PageHero({ title, highlight, subtitle, image, children }: Props) {
  const style = image ? ({ '--hero-img': `url(${image})` } as CSSProperties) : undefined;
  return (
    <div className="hero" style={style}>
      <div>
        <h1>
          {title} {highlight && <span className="accent">{highlight}</span>}
        </h1>
        {subtitle && <p>{subtitle}</p>}
      </div>
      {children && <div className="hero-actions">{children}</div>}
    </div>
  );
}