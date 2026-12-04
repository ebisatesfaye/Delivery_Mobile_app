'use client';

import { ChangeEvent, FormEvent, useEffect, useState } from 'react';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { Eye, EyeOff, FileCheck2, Moon, Package, Sun, Upload } from 'lucide-react';
import { ApiError } from '@/lib/api';
import { useSession } from '@/components/session-provider';
import { useTheme } from '@/components/theme-provider';

const MAX_LICENSE_BYTES = 10 * 1024 * 1024;
const ACCEPTED_TYPES = ['application/pdf', 'image/jpeg', 'image/png', 'image/webp'];

function encodeFile(file: File) {
  return new Promise<string>((resolve, reject) => {
    const reader = new FileReader();
    reader.onerror = () => reject(new Error('Unable to read the license file.'));
    reader.onload = () => {
      if (typeof reader.result !== 'string') return reject(new Error('Unable to read the license file.'));
      resolve(reader.result.split(',')[1] || '');
    };
    reader.readAsDataURL(file);
  });
}

export default function RegisterPage() {
  const router = useRouter();
  const { user, loading, registerVendor } = useSession();
  const { theme, toggleTheme } = useTheme();
  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [phone, setPhone] = useState('');
  const [password, setPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [showConfirmPassword, setShowConfirmPassword] = useState(false);
  const [license, setLicense] = useState<File | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);

  useEffect(() => { if (!loading && user) router.replace('/'); }, [loading, user, router]);

  function selectLicense(event: ChangeEvent<HTMLInputElement>) {
    setError(null);
    const file = event.target.files?.[0] || null;
    if (!file) { setLicense(null); return; }
    if (!ACCEPTED_TYPES.includes(file.type)) {
      setLicense(null);
      setError('Choose a PDF, JPG, PNG, or WEBP organization license.');
      event.target.value = '';
      return;
    }
    if (file.size > MAX_LICENSE_BYTES) {
      setLicense(null);
      setError('The license file must be 10 MB or smaller.');
      event.target.value = '';
      return;
    }
    setLicense(file);
  }

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setError(null);
    if (!license) { setError('Upload your organization license to continue.'); return; }
    if (password.length < 8) { setError('Password must be at least 8 characters.'); return; }
    if (password !== confirmPassword) { setError('Passwords do not match.'); return; }
    setSubmitting(true);
    try {
      const base64 = await encodeFile(license);
      await registerVendor({
        name: name.trim(),
        email: email.trim().toLowerCase(),
        phone: phone.trim(),
        password,
        confirmPassword,
        licenseFile: { name: license.name, mimeType: license.type, base64 },
      });
      router.replace('/');
    } catch (cause) {
      setError(cause instanceof ApiError || cause instanceof Error ? cause.message : 'Unable to register this organization.');
    } finally {
      setSubmitting(false);
    }
  }

  return <main className="login-page register-page">
    <button className="auth-theme-button" aria-label={`Switch to ${theme === 'light' ? 'dark' : 'light'} theme`} onClick={toggleTheme}>{theme === 'light' ? <Moon size={20} /> : <Sun size={20} />}</button>
    <section className="login-card register-card">
      <div className="login-brand"><span className="login-brand-icon"><Package size={34} /></span><span><strong>Vendor Portal</strong><small>BUSINESS MANAGEMENT</small></span></div>
      <h1>Register your organization</h1>
      <p>Create a vendor account. Add your company profile and map location after registration.</p>
      <form className="login-form" onSubmit={handleSubmit}>
        <label className="form-field">Organization name<input autoComplete="organization" maxLength={120} required value={name} onChange={(event) => setName(event.target.value)} /></label>
        <label className="form-field">Email address<input type="email" autoComplete="email" required value={email} onChange={(event) => setEmail(event.target.value)} /></label>
        <label className="form-field">Phone number<input type="tel" autoComplete="tel" required value={phone} onChange={(event) => setPhone(event.target.value)} /></label>
        <label className="form-field">Password<span className="password-input-wrap"><input type={showPassword ? 'text' : 'password'} autoComplete="new-password" minLength={8} required value={password} onChange={(event) => setPassword(event.target.value)} /><button className="password-toggle" type="button" aria-label={showPassword ? 'Hide password' : 'Show password'} onClick={() => setShowPassword((shown) => !shown)}>{showPassword ? <EyeOff size={19} /> : <Eye size={19} />}</button></span></label>
        <label className="form-field">Confirm password<span className="password-input-wrap"><input type={showConfirmPassword ? 'text' : 'password'} autoComplete="new-password" minLength={8} required value={confirmPassword} onChange={(event) => setConfirmPassword(event.target.value)} /><button className="password-toggle" type="button" aria-label={showConfirmPassword ? 'Hide confirm password' : 'Show confirm password'} onClick={() => setShowConfirmPassword((shown) => !shown)}>{showConfirmPassword ? <EyeOff size={19} /> : <Eye size={19} />}</button></span></label>
        <label className="form-field">Organization license <span className="muted-note">PDF, JPG, PNG, or WEBP · up to 10 MB</span>
          <span className={`license-picker ${license ? 'license-selected' : ''}`}>
            <input type="file" accept="application/pdf,image/jpeg,image/png,image/webp" required onChange={selectLicense} />
            <span className="license-picker-icon">{license ? <FileCheck2 size={22} /> : <Upload size={22} />}</span>
            <span className="license-picker-copy"><strong>{license?.name || 'Choose a license file'}</strong><small>{license ? `${(license.size / 1024 / 1024).toFixed(2)} MB · ready to upload` : 'Company or organization license'}</small></span>
          </span>
        </label>
        {error && <div className="login-error" role="alert">{error}</div>}
        <button className="primary-button" disabled={submitting || loading}>{submitting ? 'Creating account…' : 'Create vendor account'}</button>
      </form>
      <p className="auth-switch">Already registered? <Link href="/login">Sign in</Link></p>
    </section>
  </main>;
}
