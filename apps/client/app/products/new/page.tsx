'use client';

import { FormEvent, useState } from 'react';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { ArrowLeft } from 'lucide-react';
import { PortalShell, PageHeading } from '@/components/portal-shell';
import { useSession } from '@/components/session-provider';
import { ApiError, apiRequest } from '@/lib/api';

export default function NewProductPage() {
  const router = useRouter();
  const { token } = useSession();
  const [form, setForm] = useState({ name: '', description: '', brand: '', category: '', price: '', imageUrl: '', inStock: true });
  const [error, setError] = useState<string | null>(null);
  const [saving, setSaving] = useState(false);

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setError(null);
    setSaving(true);
    try {
      await apiRequest('/api/vendor/products', token, {
        method: 'POST',
        body: JSON.stringify({ ...form, price: Number(form.price) }),
      });
      router.push('/products');
    } catch (cause) {
      setError(cause instanceof ApiError || cause instanceof Error ? cause.message : 'Unable to add this product.');
    } finally {
      setSaving(false);
    }
  }

  const update = (field: keyof typeof form, value: string | boolean) => setForm((current) => ({ ...current, [field]: value }));

  return <PortalShell>
    <PageHeading title="Add New Product" subtitle="Add a product to your store catalog." />
    <section className="content-card form-card">
      {error && <div className="error-panel" role="alert"><strong>Could not add product</strong>{error}</div>}
      <form onSubmit={handleSubmit}>
        <div className="form-grid">
          <label className="form-field">Product name<input required maxLength={120} value={form.name} onChange={(event) => update('name', event.target.value)} /></label>
          <label className="form-field">Category<input required maxLength={60} value={form.category} onChange={(event) => update('category', event.target.value)} /></label>
          <label className="form-field">Brand <span className="muted-note">(optional)</span><input maxLength={80} value={form.brand} onChange={(event) => update('brand', event.target.value)} /></label>
          <label className="form-field">Price (ETB)<input required type="number" min="0.01" step="0.01" value={form.price} onChange={(event) => update('price', event.target.value)} /></label>
          <label className="form-field form-field-full">Image URL<input required type="url" value={form.imageUrl} onChange={(event) => update('imageUrl', event.target.value)} /></label>
          <label className="form-field form-field-full">Description<textarea required maxLength={1000} value={form.description} onChange={(event) => update('description', event.target.value)} /></label>
          <label className="checkbox-field form-field-full"><input type="checkbox" checked={form.inStock} onChange={(event) => update('inStock', event.target.checked)} /> Available in stock</label>
        </div>
        <div className="form-actions"><button className="primary-button" disabled={saving}>{saving ? 'Saving…' : 'Add Product'}</button><Link className="text-link" href="/products">Cancel</Link></div>
      </form>
    </section>
  </PortalShell>;
}
