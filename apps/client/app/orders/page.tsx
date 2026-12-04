'use client';

import Link from 'next/link';
import { useEffect, useState } from 'react';
import { ArrowRight, ShoppingBag } from 'lucide-react';
import { PageHeading, PortalShell } from '@/components/portal-shell';
import { useSession } from '@/components/session-provider';
import { ApiError, apiRequest, formatDate, formatETB, orderReference } from '@/lib/api';
import { VendorOrder } from '@/types';

export default function OrdersPage() {
  const { token } = useSession();
  const [orders, setOrders] = useState<VendorOrder[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!token) return;
    apiRequest<VendorOrder[]>('/api/vendor/orders', token)
      .then(setOrders)
      .catch((cause: unknown) => setError((cause as ApiError).message || 'Unable to load orders.'))
      .finally(() => setLoading(false));
  }, [token]);

  return <PortalShell>
    <PageHeading title="Orders" subtitle="Review orders placed with your store." />
    <section className="content-card">
      {error && <div className="error-panel"><strong>Orders unavailable</strong>{error}</div>}
      {loading ? <div className="loading-line">Loading orders…</div> : !orders.length && !error ? <div className="inline-empty">No orders have been placed with your store yet.</div> : null}
      {!loading && orders.length > 0 && <div className="content-list">{orders.map((order) => <Link href={`/orders/${order.id}`} className="content-list-row" key={order.id}>
        <span className="section-icon compact-icon"><ShoppingBag size={25} /></span>
        <span className="content-row-main"><strong>{orderReference(order.id)} · {order.customerName}</strong><small>{formatDate(order.createdAt)} · {order.items.length} {order.items.length === 1 ? 'item' : 'items'}</small></span>
        <span className="content-row-value">{formatETB(order.total)}</span><ArrowRight size={18} />
      </Link>)}</div>}
    </section>
  </PortalShell>;
}
