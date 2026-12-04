'use client';

import { useRouter } from 'next/navigation';
import { PageHeading, PortalShell } from '@/components/portal-shell';
import { useSession } from '@/components/session-provider';

export default function SettingsPage() {
  const router = useRouter();
  const { user, signOut } = useSession();

  function logOut() {
    signOut();
    router.replace('/login');
  }

  return <PortalShell>
    <PageHeading title="Settings" subtitle="Your vendor portal account." />
    <section className="content-card settings-card">
      <h2>Account</h2>
      <ul className="detail-list">
        <li>Name<strong>{user?.name}</strong></li>
        <li>Email<strong>{user?.email}</strong></li>
        <li>Phone<strong>{user?.phone || '—'}</strong></li>
      </ul>
      <p className="muted-note">Account details are managed by your Simbo administrator.</p>
      <button className="primary-button" onClick={logOut}>Log out</button>
    </section>
  </PortalShell>;
}
