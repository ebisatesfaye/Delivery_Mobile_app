'use client';

import Link from 'next/link';
import { useEffect, useState } from 'react';
import { Check, Pencil, Plus, X } from 'lucide-react';
import { PortalShell, PageHeading } from '@/components/portal-shell';
import { useSession } from '@/components/session-provider';
import { ApiError, apiRequest, formatETB } from '@/lib/api';
import { VendorProduct } from '@/types';

export default function ProductsPage() {
  const { token } = useSession();
  const [products, setProducts] = useState<VendorProduct[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [updatingId, setUpdatingId] = useState<string | null>(null);

  useEffect(() => {
    if (!token) return;
    apiRequest<VendorProduct[]>('/api/vendor/products', token)
      .then(setProducts)
      .catch((cause: unknown) => setError((cause as ApiError).message || 'Unable to load products.'))
      .finally(() => setLoading(false));
  }, [token]);

  async function togglePublished(product: VendorProduct) {
    if (!token) return;
    setError(null);
    setUpdatingId(product.id);
    try {
      const updated = await apiRequest<VendorProduct>(`/api/vendor/products/${product.id}`, token, {
        method: 'PATCH', body: JSON.stringify({ active: !product.active }),
      });
      setProducts((current) => current.map((entry) => entry.id === updated.id ? updated : entry));
    } catch (cause) {
      setError(cause instanceof ApiError || cause instanceof Error ? cause.message : 'Unable to update product availability.');
    } finally {
      setUpdatingId(null);
    }
  }

  return <PortalShell>
    <div className="page-heading-with-action"><PageHeading title="Products" subtitle="Manage the products available in your store." /><Link className="primary-button" href="/products/new"><Plus size={19} /> Add New Product</Link></div>
    <section className="content-card">
      {error && <div className="error-panel"><strong>Products unavailable</strong>{error}</div>}
      {loading ? <div className="loading-line">Loading products…</div> : !products.length && !error ? <div className="inline-empty">You haven’t added any products yet. Add your first product to make it available to customers.</div> : null}
      {!loading && products.length > 0 && <div className="content-list">{products.map((product) => <div className="content-list-row product-list-row" key={product.id}>
        <img className="product-thumb" src={product.imageUrl} alt="" onError={(event) => { event.currentTarget.style.visibility = 'hidden'; }} />
        <div className="content-row-main"><strong>{product.name}</strong><small>{product.category}{product.brand ? ` · ${product.brand}` : ''} · {product.inStock ? 'In stock' : 'Out of stock'} · {product.active ? 'Published' : 'Unpublished'}</small></div>
        <span className="content-row-value">{formatETB(product.price)}</span>
        <div className="product-actions"><Link className="secondary-button compact-button" href={`/products/${product.id}`}><Pencil size={15} /> Edit</Link><button className="small-button" disabled={updatingId === product.id} onClick={() => togglePublished(product)}>{product.active ? <><X size={15} /> Unpublish</> : <><Check size={15} /> Publish</>}</button></div>
      </div>)}</div>}
    </section>
  </PortalShell>;
}
