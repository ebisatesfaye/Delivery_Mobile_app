'use client';

import { FormEvent, useEffect, useState } from 'react';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { ArrowLeft } from 'lucide-react';
import { PortalShell, PageHeading } from '@/components/portal-shell';
import { useSession } from '@/components/session-provider';
import { ApiError, apiRequest } from '@/lib/api';
import { VendorProduct } from '@/types';

type FormState = { name: string; description: string; brand: string; category: string; price: string; imageUrl: string; inStock: boolean };
const emptyForm: FormState = { name: '', description: '', brand: '', category: '', price: '', imageUrl: '', inStock: true };

export function ProductEditor({ productId }: { productId?: string }) {
  const router = useRouter();
  const { token } = useSession();
  const [form, setForm] = useState<FormState>(emptyForm);
  const [loading, setLoading] = useState(Boolean(productId));
  const [error, setError] = useState<string | null>(null);
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    if (!productId || !token) return;
    apiRequest<VendorProduct[]>('/api/vendor/products', token)
      .then((products) => {
        const product = products.find((entry) => entry.id === productId);
        if (!product) throw new Error('Product not found.');
        setForm({ name: product.name, description: product.description, brand: product.brand || '', category: product.category, price: String(product.price), imageUrl: product.imageUrl, inStock: product.inStock });
      })
      .catch((cause) => setError(cause instanceof ApiError || cause instanceof Error ? cause.message : 'Unable to load product.'))
      .finally(() => setLoading(false));
  }, [productId, token]);

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setError(null);
    setSaving(true);
    try {
      await apiRequest(productId ? `/api/vendor/products/${productId}` : '/api/vendor/products', token, {
        method: productId ? 'PATCH' : 'POST',
        body: JSON.stringify({ ...form, price: Number(form.price) }),
      });
      router.push('/products');
    } catch (cause) {
      setError(cause instanceof ApiError || cause instanceof Error ? cause.message : 'Unable to save this product.');
    } finally {
      setSaving(false);
    }
  }

  const update = (field: keyof FormState, value: string | boolean) => setForm((current) => ({ ...current, [field]: value }));
  const title = productId ? 'Edit Product' : 'Add New Product';

  return <PortalShell>
    <div className="page-heading-with-action"><PageHeading title={title} subtitle={productId ? 'Update the information customers see in your catalog.' : 'Add a product to your organization catalog.'} />{productId ? <Link className="secondary-button" href="/products"><ArrowLeft size={17} /> Back to products</Link> : null}</div>
    <section className="content-card form-card">
      {loading ? <div className="loading-line">Loading product…</div> : <>
        {error && <div className="error-panel" role="alert"><strong>{productId ? 'Could not load product' : 'Could not save product'}</strong>{error}</div>}
        {!error || !productId ? <form onSubmit={handleSubmit}>
          <div className="form-grid">
            <label className="form-field">Product name<input required maxLength={120} value={form.name} onChange={(event) => update('name', event.target.value)} /></label>
            <label className="form-field">Category<input required maxLength={60} value={form.category} onChange={(event) => update('category', event.target.value)} /></label>
            <label className="form-field">Brand <span className="muted-note">(optional)</span><input maxLength={80} value={form.brand} onChange={(event) => update('brand', event.target.value)} /></label>
            <label className="form-field">Price (ETB)<input required type="number" min="0.01" step="0.01" value={form.price} onChange={(event) => update('price', event.target.value)} /></label>
            <label className="form-field form-field-full">Image URL<input required type="url" value={form.imageUrl} onChange={(event) => update('imageUrl', event.target.value)} /></label>
            <label className="form-field form-field-full">Description<textarea required maxLength={1500} value={form.description} onChange={(event) => update('description', event.target.value)} /></label>
            <label className="checkbox-field form-field-full"><input type="checkbox" checked={form.inStock} onChange={(event) => update('inStock', event.target.checked)} /> Available in stock</label>
          </div>
          {!productId ? <p className="muted-note product-draft-note">New products start unpublished. Publish them from the products list when they are ready for the delivery app.</p> : null}
          <div className="form-actions"><button className="primary-button" disabled={saving}>{saving ? 'Saving…' : productId ? 'Save Product' : 'Add Product'}</button><Link className="text-link" href="/products">Cancel</Link></div>
        </form> : null}
      </>}
    </section>
  </PortalShell>;
}
