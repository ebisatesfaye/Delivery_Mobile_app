'use client';

import { useEffect, useState } from 'react';
import { MapPin, Store } from 'lucide-react';
import { PageHeading, PortalShell } from '@/components/portal-shell';
import { useSession } from '@/components/session-provider';
import { ApiError, apiRequest } from '@/lib/api';
import { DashboardData } from '@/types';

export default function StoreProfilePage() {
  const { token } = useSession();
  const [data, setData] = useState<DashboardData | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!token) return;
    apiRequest<DashboardData>('/api/vendor/dashboard', token)
      .then(setData)
      .catch((cause: unknown) => setError((cause as ApiError).message || 'Unable to load store profile.'))
      .finally(() => setLoading(false));
  }, [token]);

  return <PortalShell>
    <PageHeading title="Store Profile" subtitle="Your store information on Simbo Delivery." />
    <section className="content-card profile-card">
      {loading ? <div className="loading-line">Loading store profile…</div> : error ? <div className="error-panel"><strong>Store profile unavailable</strong>{error}</div> : data ? <>
        <span className="section-icon"><Store size={31} /></span>
        <h2>{data.vendor.name}</h2>
        <p className="muted-note">{data.vendor.description}</p>
        <div className="profile-address"><MapPin size={18} /><span>{data.vendor.neighborhood} · {data.vendor.landmark}</span></div>
        <p className="muted-note">To change store information, contact your Simbo administrator.</p>
      </> : null}
    </section>
  </PortalShell>;
}
