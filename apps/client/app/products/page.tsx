'use client';

import Link from 'next/link';
import { useEffect, useState } from 'react';
import { Plus } from 'lucide-react';
import { PortalShell, PageHeading } from '@/components/portal-shell';
import { useSession } from '@/components/session-provider';
import { ApiError, apiRequest, formatETB } from '@/lib/api';
import { VendorProduct } from '@/types';

export default function ProductsPage() {
  const { token } = useSession();
  const [products, setProducts] = useState<VendorProduct[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!token) return;
    apiRequest<VendorProduct[]>('/api/vendor/products', token)
      .then(setProducts)
      .catch((cause: unknown) => setError((cause as ApiError).message || 'Unable to load products.'))
      .finally(() => setLoading(false));
  }, [token]);

  return <PortalShell>
    <div className="page-heading-with-action"><PageHeading title="Products" subtitle="Manage the products available in your store." /><Link className="primary-button" href="/products/new"><Plus size={19} /> Add New Product</Link></div>
    <section className="content-card">
      {error && <div className="error-panel"><strong>Products unavailable</strong>{error}</div>}
      {loading ? <div className="loading-line">Loading products…</div> : !products.length && !error ? <div className="inline-empty">You haven’t added any products yet. Add your first product to make it available to customers.</div> : null}
      {!loading && products.length > 0 && <div className="content-list">{products.map((product) => <div className="content-list-row" key={product.id}>
        <img className="product-thumb" src={product.imageUrl} alt="" onError={(event) => { event.currentTarget.style.visibility = 'hidden'; }} />
        <div className="content-row-main"><strong>{product.name}</strong><small>{product.category}{product.brand ? ` · ${product.brand}` : ''} · {product.inStock ? 'In stock' : 'Out of stock'}</small></div>
        <span className="content-row-value">{formatETB(product.price)}</span>
      </div>)}</div>}
    </section>
  </PortalShell>;
}
