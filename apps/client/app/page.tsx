'use client';

import Link from 'next/link';
import { useEffect, useState } from 'react';
import { ArrowDown, ArrowRight, CalendarDays, ChartNoAxesCombined, FileText, Package, PackagePlus, ShoppingBag } from 'lucide-react';
import { PortalShell } from '@/components/portal-shell';
import { useSession } from '@/components/session-provider';
import { ApiError, apiRequest, formatETB, orderReference } from '@/lib/api';
import { DashboardData } from '@/types';

export default function DashboardPage() {
  const { token, user } = useSession();
  const [data, setData] = useState<DashboardData | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [unlinked, setUnlinked] = useState(false);

  useEffect(() => {
    if (!token) return;
    apiRequest<DashboardData>('/api/vendor/dashboard', token)
      .then(setData)
      .catch((cause: unknown) => {
        const apiError = cause as ApiError;
        if (apiError.status === 404 && apiError.message.includes('No store is linked')) {
          setUnlinked(true);
        } else {
          setError(apiError.message || 'Unable to load dashboard data.');
        }
      })
      .finally(() => setLoading(false));
  }, [token]);

  return <PortalShell>
    <header className="dashboard-heading">
      <div className="dashboard-title">
        <p className="welcome">Welcome back, <strong>{user?.name || 'Vendor'}!</strong></p>
        <h1>Dashboard</h1>
        <p className="subtitle">Manage your products and incoming orders.</p>
      </div>
      <div className="dashboard-header-spacer" />
    </header>

    {unlinked ? <div className="error-panel setup-panel"><strong>No store is linked to this account</strong>Ask a Simbo administrator to connect your vendor account to its store. Your dashboard will show store data once it is linked.</div> : null}
    {error ? <div className="error-panel"><strong>Dashboard unavailable</strong>{error}</div> : null}

    {!unlinked && !error && loading ? <>
      <div className="stats-grid" aria-label="Loading dashboard">
        {Array.from({ length: 4 }, (_, index) => <div className="stat-card stat-loading" key={index}><span className="loading-pulse" /></div>)}
      </div>
      <div className="section-card loading-line">Loading recent orders…</div>
    </> : null}

    {!loading && data ? <>
      <section className="stats-grid" aria-label="Store statistics">
        <StatCard icon={<Package size={35} />} label="Total Products" value={data.stats.totalProducts.toLocaleString('en-ET')} />
        <StatCard icon={<ShoppingBag size={34} />} label="Total Orders" value={data.stats.totalOrders.toLocaleString('en-ET')} />
        <StatCard icon={<CalendarDays size={34} />} label="Today’s Orders" value={data.stats.todaysOrders.toLocaleString('en-ET')} />
        <StatCard icon={<ChartNoAxesCombined size={35} />} label="Today’s Sales" value={formatETB(data.stats.todaysSales)} />
      </section>

      <section className="section-card recent-card">
        <div className="section-heading">
          <span className="section-icon"><FileText size={34} /></span>
          <h2>Recent Orders</h2>
          <Link className="view-all" href="/orders">View all <ArrowRight size={21} /></Link>
        </div>
        {data.recentOrders.length ? <div className="orders-list">
          {data.recentOrders.map((order) => <div className="order-row" key={order.id}>
            <Link className="order-row-link" href={`/orders/${order.id}`} aria-label={`Open order ${orderReference(order.id)}`}>
              <span className="order-icon"><ShoppingBag size={30} /></span>
              <span className="order-main"><strong className="order-ref">{orderReference(order.id)}</strong><span className="order-customer">{order.customerName}</span></span>
              <span className="order-total">{formatETB(order.total)}</span>
            </Link>
          </div>)}
        </div> : <div className="empty-orders">No orders have been placed with your store yet.</div>}
      </section>

      <section className="manage-card">
        <Package size={125} className="manage-watermark" strokeWidth={3.2} />
        <div className="manage-copy">
          <PackagePlus className="manage-mark" size={51} strokeWidth={2.3} />
          <div><h2>Manage your products</h2><p>Add products and make them available to customers.</p></div>
        </div>
        <Link href="/products/new" className="add-product-button"><span className="down-icon"><ArrowDown size={28} /></span><span>+ Add New Product</span></Link>
      </section>
    </> : null}
  </PortalShell>;
}

function StatCard({ icon, label, value }: { icon: React.ReactNode; label: string; value: string }) {
  return <article className="stat-card"><span className="stat-icon">{icon}</span><span className="stat-copy"><span className="stat-label">{label}</span><strong className="stat-value">{value}</strong></span></article>;
}
