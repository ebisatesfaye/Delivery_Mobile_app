'use client';

import Link from 'next/link';
import { ReactNode, useEffect, useState } from 'react';
import { usePathname, useRouter } from 'next/navigation';
import {
  Bell,
  ChevronDown,
  Headset,
  LayoutDashboard,
  LogOut,
  Menu,
  Package,
  Settings,
  ShoppingBag,
  Store,
  Moon,
  Sun,
  X,
} from 'lucide-react';
import { initials } from '@/lib/api';
import { LoginRedirect, useSession } from '@/components/session-provider';
import { useTheme } from '@/components/theme-provider';

const mainNavigation = [
  { label: 'Dashboard', href: '/', icon: LayoutDashboard },
  { label: 'Products', href: '/products', icon: Package },
  { label: 'Orders', href: '/orders', icon: ShoppingBag },
  { label: 'Store Profile', href: '/store-profile', icon: Store },
  { label: 'Settings', href: '/settings', icon: Settings },
];

export function PortalShell({ children }: { children: ReactNode }) {
  const pathname = usePathname();
  const router = useRouter();
  const { user, loading, signOut } = useSession();
  const { theme, toggleTheme } = useTheme();
  const [drawerOpen, setDrawerOpen] = useState(false);
  const [profileOpen, setProfileOpen] = useState(false);
  const [notificationsOpen, setNotificationsOpen] = useState(false);
  const [supportOpen, setSupportOpen] = useState(false);

  useEffect(() => setDrawerOpen(false), [pathname]);

  if (loading) return <div className="page-loading">Loading your vendor portal…</div>;
  if (!user) return <LoginRedirect />;

  const isActive = (href: string) => href === '/' ? pathname === '/' : pathname.startsWith(href);
  const handleSignOut = () => {
    signOut();
    router.replace('/login');
  };

  return (
    <div className="portal-shell">
      {drawerOpen && <button aria-label="Close navigation" className="drawer-backdrop" onClick={() => setDrawerOpen(false)} />}
      <aside className={`sidebar ${drawerOpen ? 'sidebar-open' : ''}`}>
        <div className="brand">
          <Link className="brand-link" href="/" aria-label="Vendor Portal home">
            <span className="brand-mark"><Package size={52} strokeWidth={2.15} /></span>
            <span className="brand-copy"><strong>Vendor Portal</strong><small>BUSINESS MANAGEMENT</small></span>
          </Link>
          <button className="drawer-close" aria-label="Close navigation" onClick={() => setDrawerOpen(false)}><X size={22} /></button>
        </div>

        <div className="sidebar-divider" />
        <p className="menu-label">MAIN MENU</p>
        <nav className="sidebar-nav" aria-label="Main navigation">
          {mainNavigation.map(({ label, href, icon: Icon }) => (
            <Link key={href} href={href} className={`nav-link ${isActive(href) ? 'nav-link-active' : ''}`}>
              <span className="nav-icon"><Icon size={25} strokeWidth={2.2} /></span>
              <span>{label}</span>
            </Link>
          ))}
        </nav>

        <div className="sidebar-bottom">
          <div className="sidebar-divider" />
          <button className="nav-link bottom-link" onClick={() => setSupportOpen((open) => !open)}>
            <span className="nav-icon"><Headset size={24} strokeWidth={2.1} /></span><span>Support</span>
          </button>
          {supportOpen && <div className="sidebar-note">For account assistance, contact your Simbo account administrator.</div>}
          <button className="nav-link bottom-link" onClick={handleSignOut}>
            <span className="nav-icon"><LogOut size={24} strokeWidth={2.1} /></span><span>Logout</span>
          </button>
        </div>
      </aside>

      <main className="portal-main">
        <div className="portal-toolbar">
          <button className="mobile-menu-button" aria-label="Open navigation" onClick={() => setDrawerOpen(true)}><Menu size={25} /></button>
          <div className="toolbar-actions">
            <button className="icon-button theme-button" aria-label={`Switch to ${theme === 'light' ? 'dark' : 'light'} theme`} onClick={toggleTheme}>
              {theme === 'light' ? <Moon size={23} /> : <Sun size={23} />}
            </button>
            <div className="popover-anchor">
              <button className="icon-button notification-button" aria-label="Notifications" onClick={() => { setNotificationsOpen((open) => !open); setProfileOpen(false); }}>
                <Bell size={29} strokeWidth={2} />
              </button>
              {notificationsOpen && <div className="popover notification-popover"><strong>Notifications</strong><p>Notifications are not available in this portal yet.</p></div>}
            </div>
            <div className="popover-anchor">
              <button className="profile-button" onClick={() => { setProfileOpen((open) => !open); setNotificationsOpen(false); }} aria-expanded={profileOpen}>
                <span className="avatar">{initials(user.name) || 'V'}</span><ChevronDown size={19} />
              </button>
              {profileOpen && <div className="popover profile-popover">
                <strong>{user.name}</strong><small>{user.email}</small>
                <Link href="/store-profile" onClick={() => setProfileOpen(false)}>Store Profile</Link>
                <Link href="/settings" onClick={() => setProfileOpen(false)}>Settings</Link>
                <button onClick={handleSignOut}>Log out</button>
              </div>}
            </div>
          </div>
        </div>
        <div className="portal-content">{children}</div>
      </main>
    </div>
  );
}

export function PageHeading({ title, subtitle }: { title: string; subtitle: string }) {
  return <div className="page-heading"><h1>{title}</h1><p>{subtitle}</p></div>;
}
