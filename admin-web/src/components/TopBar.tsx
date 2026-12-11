import { Bell, Menu, Search } from 'lucide-react';

export default function TopBar({ onMenu }: { onMenu: () => void }) {
  return (
    <header className="topbar">
      <button className="icon menu-btn" onClick={onMenu} aria-label="Open menu">
        <Menu size={22} />
      </button>
      <div className="topbar-search">
        <Search size={17} />
        <input placeholder="Global search arrives in a later sprint" disabled />
      </div>
      <div className="topbar-right">
        <button className="icon" title="Notifications arrive in Sprint 6" disabled>
          <Bell size={20} />
        </button>
        <div className="user-chip">
          <div className="avatar">TA</div>
          <div>
            Test Admin
            <small>Administrator</small>
          </div>
        </div>
      </div>
    </header>
  );
}