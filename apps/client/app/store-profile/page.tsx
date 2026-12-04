'use client';

import { FormEvent, useEffect, useState } from 'react';
import { MapPin, Store } from 'lucide-react';
import { MapLocationPicker } from '@/components/map-location-picker';
import { PageHeading, PortalShell } from '@/components/portal-shell';
import { useSession } from '@/components/session-provider';
import { ApiError, apiRequest } from '@/lib/api';
import { VendorProfile } from '@/types';

const BUSINESS_TYPES = [
  ['RESTAURANT', 'Restaurant / Food'],
  ['HOTEL', 'Hotel'],
  ['SHOP', 'Shop / Retail'],
  ['SERVICE', 'Service provider'],
  ['OTHER', 'Other organization'],
];

export default function StoreProfilePage() {
  const { token, user, updateUser } = useSession();
  const [profile, setProfile] = useState<VendorProfile | null>(null);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [saved, setSaved] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!token) return;
    apiRequest<VendorProfile>('/api/vendor/profile', token)
      .then(setProfile)
      .catch((cause: unknown) => setError((cause as ApiError).message || 'Unable to load store profile.'))
      .finally(() => setLoading(false));
  }, [token]);

  function update<K extends keyof VendorProfile>(field: K, value: VendorProfile[K]) {
    setProfile((current) => current ? { ...current, [field]: value } : current);
    setSaved(false);
  }

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!profile || !token) return;
    setError(null);
    setSaved(false);
    setSaving(true);
    try {
      const updated = await apiRequest<VendorProfile>('/api/vendor/profile', token, {
        method: 'PATCH',
        body: JSON.stringify({
          name: profile.name,
          businessType: profile.businessType,
          description: profile.description,
          neighborhood: profile.neighborhood || '',
          landmark: profile.landmark || '',
          latitude: profile.latitude,
          longitude: profile.longitude,
          logoUrl: profile.logoUrl || '',
          coverImage: profile.coverImage || '',
          deliveryTimeRange: profile.deliveryTimeRange,
          deliveryFee: profile.deliveryFee,
        }),
      });
      setProfile(updated);
      if (user) updateUser({ ...user, name: updated.name });
      setSaved(true);
    } catch (cause) {
      setError(cause instanceof ApiError || cause instanceof Error ? cause.message : 'Unable to save your organization profile.');
    } finally {
      setSaving(false);
    }
  }

  return <PortalShell>
    <PageHeading title="Store Profile" subtitle="Manage your organization details shown to delivery customers." />
    <section className="content-card profile-card store-profile-card">
      {loading ? <div className="loading-line">Loading organization profile…</div> : error && !profile ? <div className="error-panel"><strong>Store profile unavailable</strong>{error}</div> : profile ? <>
        <div className="profile-card-title"><span className="section-icon"><Store size={31} /></span><div><h2>{profile.name}</h2><p className="muted-note">Organization details and delivery location</p></div></div>
        {profile.latitude === null || profile.longitude === null ? <div className="location-recommendation"><MapPin size={20} /><div><strong>Add your location to appear in nearby vendor search</strong><span>Choose your business location on the map below. Customers can then find your organization by distance.</span></div></div> : null}
        <form onSubmit={handleSubmit}>
          <div className="form-grid">
            <label className="form-field">Organization name<input required maxLength={120} value={profile.name} onChange={(event) => update('name', event.target.value)} /></label>
            <label className="form-field">Organization type<select value={profile.businessType} onChange={(event) => update('businessType', event.target.value)}>{BUSINESS_TYPES.map(([value, label]) => <option value={value} key={value}>{label}</option>)}</select></label>
            <label className="form-field form-field-full">Description<textarea maxLength={1500} value={profile.description} onChange={(event) => update('description', event.target.value)} placeholder="Describe the organization and what you deliver." /></label>
            <label className="form-field">Neighborhood<input maxLength={100} value={profile.neighborhood || ''} onChange={(event) => update('neighborhood', event.target.value)} /></label>
            <label className="form-field">Landmark<input maxLength={160} value={profile.landmark || ''} onChange={(event) => update('landmark', event.target.value)} /></label>
            <label className="form-field form-field-full">Cover image URL<input type="url" value={profile.coverImage || ''} onChange={(event) => update('coverImage', event.target.value)} placeholder="https://…" /></label>
            <label className="form-field form-field-full">Logo URL <span className="muted-note">(optional)</span><input type="url" value={profile.logoUrl || ''} onChange={(event) => update('logoUrl', event.target.value)} placeholder="https://…" /></label>
            <label className="form-field">Delivery time<input maxLength={50} value={profile.deliveryTimeRange} onChange={(event) => update('deliveryTimeRange', event.target.value)} /></label>
            <label className="form-field">Delivery fee (ETB)<input type="number" min="0" step="0.01" value={profile.deliveryFee} onChange={(event) => update('deliveryFee', Number(event.target.value))} /></label>
            <div className="form-field form-field-full map-field"><span>Business location on map <span className="muted-note">(recommended)</span></span>
              <MapLocationPicker
                value={profile.latitude !== null && profile.longitude !== null ? { latitude: profile.latitude, longitude: profile.longitude } : null}
                onChange={(value) => setProfile((current) => current ? { ...current, latitude: value.latitude, longitude: value.longitude } : current)}
              />
              {profile.latitude !== null && profile.longitude !== null ? <button type="button" className="text-button" onClick={() => setProfile((current) => current ? { ...current, latitude: null, longitude: null } : current)}>Clear selected location</button> : null}
            </div>
          </div>
          {error ? <div className="error-panel" role="alert"><strong>Could not save profile</strong>{error}</div> : null}
          {saved ? <div className="success-panel" role="status">Your organization profile has been saved.</div> : null}
          <div className="form-actions"><button className="primary-button" disabled={saving}>{saving ? 'Saving…' : 'Save organization profile'}</button></div>
        </form>
      </> : null}
    </section>
  </PortalShell>;
}
