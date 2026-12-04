'use client';

import { useEffect, useState } from 'react';
import Link from 'next/link';
import { useParams } from 'next/navigation';
import { ArrowLeft } from 'lucide-react';
import { PageHeading, PortalShell } from '@/components/portal-shell';
import { useSession } from '@/components/session-provider';
import { ApiError, apiRequest, formatDate, formatETB, orderReference } from '@/lib/api';
import { VendorOrder } from '@/types';

export default function OrderDetailsPage() {
  const params = useParams<{ id: string }>();
  const { token } = useSession();
  const [order, setOrder] = useState<VendorOrder | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!token || !params.id) return;
    apiRequest<VendorOrder>(`/api/vendor/orders/${encodeURIComponent(params.id)}`, token)
      .then(setOrder)
      .catch((cause: unknown) => setError((cause as ApiError).message || 'Unable to load this order.'))
      .finally(() => setLoading(false));
  }, [token, params.id]);

  return <PortalShell>
    <PageHeading title="Order Details" subtitle="Review the items and total for this order." />
    {loading ? <section className="content-card loading-line">Loading order…</section> : error ? <div className="error-panel"><strong>Order unavailable</strong>{error}</div> : order ? <div className="detail-grid">
      <section className="content-card"><h2>Items</h2><div>{order.items.map((item) => <div className="order-item-line" key={item.id}><span>{item.name}{item.variantName ? <small className="muted-note"> · {item.variantName}</small> : null}<small className="muted-note">Qty {item.quantity}</small></span><strong>{formatETB(item.price * item.quantity)}</strong></div>)}</div></section>
      <section className="content-card"><h2>{orderReference(order.id)}</h2><ul className="detail-list"><li>Customer<strong>{order.customerName}</strong></li><li>Placed<strong>{formatDate(order.createdAt)}</strong></li>{order.deliveryFee !== undefined && <li>Delivery fee<strong>{formatETB(order.deliveryFee)}</strong></li>}<li>Total<strong>{formatETB(order.total)}</strong></li></ul></section>
    </div> : null}
    <div className="form-actions"><Link className="text-link" href="/orders"><ArrowLeft size={16} /> Back to orders</Link></div>
  </PortalShell>;
}
