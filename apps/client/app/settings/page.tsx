'use client';

import { FormEvent, useState } from 'react';
import { Eye, EyeOff } from 'lucide-react';
import { PageHeading, PortalShell } from '@/components/portal-shell';
import { useSession } from '@/components/session-provider';
import { ApiError, apiRequest } from '@/lib/api';
import { PortalUser } from '@/types';

export default function SettingsPage() {
  const { token, user, updateUser, signOut } = useSession();
  const [email, setEmail] = useState(user?.email || '');
  const [phone, setPhone] = useState(user?.phone || '');
  const [currentEmailPassword, setCurrentEmailPassword] = useState('');
  const [accountError, setAccountError] = useState<string | null>(null);
  const [accountSaved, setAccountSaved] = useState(false);
  const [savingAccount, setSavingAccount] = useState(false);
  const [currentPassword, setCurrentPassword] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [passwordError, setPasswordError] = useState<string | null>(null);
  const [passwordSaved, setPasswordSaved] = useState(false);
  const [savingPassword, setSavingPassword] = useState(false);
  const [showPasswords, setShowPasswords] = useState(false);

  async function saveAccount(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!token) return;
    setAccountError(null);
    setAccountSaved(false);
    setSavingAccount(true);
    try {
      const updated = await apiRequest<PortalUser>('/api/auth/vendor/account', token, {
        method: 'PATCH',
        body: JSON.stringify({ email: email.trim(), phone: phone.trim(), currentPassword: currentEmailPassword }),
      });
      updateUser(updated);
      setAccountSaved(true);
      setCurrentEmailPassword('');
    } catch (cause) {
      setAccountError(cause instanceof ApiError || cause instanceof Error ? cause.message : 'Unable to save account settings.');
    } finally {
      setSavingAccount(false);
    }
  }

  async function changePassword(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!token) return;
    setPasswordError(null);
    setPasswordSaved(false);
    if (newPassword !== confirmPassword) { setPasswordError('New passwords do not match.'); return; }
    setSavingPassword(true);
    try {
      await apiRequest('/api/auth/vendor/change-password', token, {
        method: 'POST',
        body: JSON.stringify({ currentPassword, newPassword, confirmPassword }),
      });
      setPasswordSaved(true);
      setCurrentPassword('');
      setNewPassword('');
      setConfirmPassword('');
    } catch (cause) {
      setPasswordError(cause instanceof ApiError || cause instanceof Error ? cause.message : 'Unable to change password.');
    } finally {
      setSavingPassword(false);
    }
  }

  return <PortalShell>
    <PageHeading title="Settings" subtitle="Manage the vendor organization account and sign-in details." />
    <div className="settings-grid">
      <section className="content-card settings-card">
        <h2>Organization account</h2>
        <p className="muted-note">Your organization name is managed in Store Profile. These details are used for account access.</p>
        <ul className="detail-list">
          <li>Organization<strong>{user?.name}</strong></li>
          <li>Account type<strong>Vendor organization</strong></li>
        </ul>
        <form onSubmit={saveAccount}>
          <div className="form-grid settings-form-grid">
            <label className="form-field form-field-full">Account email<input type="email" autoComplete="email" required value={email} onChange={(event) => setEmail(event.target.value)} /></label>
            <label className="form-field form-field-full">Organization phone<input type="tel" autoComplete="tel" required value={phone} onChange={(event) => setPhone(event.target.value)} /></label>
            {email.trim().toLowerCase() !== user?.email ? <label className="form-field form-field-full">Current password to confirm email change<input type="password" autoComplete="current-password" required value={currentEmailPassword} onChange={(event) => setCurrentEmailPassword(event.target.value)} /></label> : null}
          </div>
          {accountError ? <div className="error-panel" role="alert"><strong>Could not save account</strong>{accountError}</div> : null}
          {accountSaved ? <div className="success-panel" role="status">Account details saved.</div> : null}
          <div className="form-actions"><button className="primary-button" disabled={savingAccount}>{savingAccount ? 'Saving…' : 'Save account details'}</button></div>
        </form>
      </section>

      <section className="content-card settings-card">
        <h2>Change password</h2>
        <p className="muted-note">Use at least 8 characters for your new password.</p>
        <form onSubmit={changePassword}>
          <div className="form-grid settings-form-grid">
            <label className="form-field form-field-full">Current password<PasswordField value={currentPassword} onChange={setCurrentPassword} visible={showPasswords} toggle={() => setShowPasswords((shown) => !shown)} autoComplete="current-password" /></label>
            <label className="form-field form-field-full">New password<PasswordField value={newPassword} onChange={setNewPassword} visible={showPasswords} toggle={() => setShowPasswords((shown) => !shown)} autoComplete="new-password" minLength={8} /></label>
            <label className="form-field form-field-full">Confirm new password<PasswordField value={confirmPassword} onChange={setConfirmPassword} visible={showPasswords} toggle={() => setShowPasswords((shown) => !shown)} autoComplete="new-password" minLength={8} /></label>
          </div>
          {passwordError ? <div className="error-panel" role="alert"><strong>Could not change password</strong>{passwordError}</div> : null}
          {passwordSaved ? <div className="success-panel" role="status">Password changed successfully.</div> : null}
          <div className="form-actions"><button className="primary-button" disabled={savingPassword}>{savingPassword ? 'Updating…' : 'Change password'}</button><button type="button" className="secondary-button" onClick={signOut}>Log out</button></div>
        </form>
      </section>
    </div>
  </PortalShell>;
}

function PasswordField({ value, onChange, visible, toggle, autoComplete, minLength }: {
  value: string; onChange: (value: string) => void; visible: boolean; toggle: () => void; autoComplete: string; minLength?: number;
}) {
  return <span className="password-input-wrap"><input type={visible ? 'text' : 'password'} required autoComplete={autoComplete} minLength={minLength} value={value} onChange={(event) => onChange(event.target.value)} /><button className="password-toggle" type="button" aria-label={visible ? 'Hide password' : 'Show password'} onClick={toggle}>{visible ? <EyeOff size={19} /> : <Eye size={19} />}</button></span>;
}
