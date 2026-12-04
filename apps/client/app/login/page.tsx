'use client';

import { FormEvent, useEffect, useState } from 'react';
import { useRouter } from 'next/navigation';
import Link from 'next/link';
import { Eye, EyeOff, Moon, Package, Sun } from 'lucide-react';
import { useSession } from '@/components/session-provider';
import { useTheme } from '@/components/theme-provider';
import { ApiError } from '@/lib/api';

export default function LoginPage() {
  const router = useRouter();
  const { user, loading, accessError, signIn } = useSession();
  const { theme, toggleTheme } = useTheme();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [error, setError] = useState<string | null>(accessError);
  const [submitting, setSubmitting] = useState(false);

  useEffect(() => { if (!loading && user) router.replace('/'); }, [loading, user, router]);
  useEffect(() => { if (accessError) setError(accessError); }, [accessError]);

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setError(null);
    setSubmitting(true);
    try {
      await signIn(email.trim(), password);
      router.replace('/');
    } catch (cause) {
      setError(cause instanceof ApiError || cause instanceof Error ? cause.message : 'Unable to sign in.');
    } finally {
      setSubmitting(false);
    }
  }

  return <main className="login-page">
    <button className="auth-theme-button" aria-label={`Switch to ${theme === 'light' ? 'dark' : 'light'} theme`} onClick={toggleTheme}>{theme === 'light' ? <Moon size={20} /> : <Sun size={20} />}</button>
    <section className="login-card">
      <div className="login-brand"><span className="login-brand-icon"><Package size={34} /></span><span><strong>Vendor Portal</strong><small>BUSINESS MANAGEMENT</small></span></div>
      <h1>Welcome back</h1>
      <p>Sign in with your vendor account to manage your store.</p>
      <form className="login-form" onSubmit={handleSubmit}>
        <label className="form-field">Email address<input type="email" autoComplete="username" required value={email} onChange={(event) => setEmail(event.target.value)} /></label>
        <label className="form-field">Password<span className="password-input-wrap"><input type={showPassword ? 'text' : 'password'} autoComplete="current-password" required value={password} onChange={(event) => setPassword(event.target.value)} /><button className="password-toggle" type="button" aria-label={showPassword ? 'Hide password' : 'Show password'} onClick={() => setShowPassword((shown) => !shown)}>{showPassword ? <EyeOff size={19} /> : <Eye size={19} />}</button></span></label>
        {error && <div className="login-error" role="alert">{error}</div>}
        <button className="primary-button" disabled={submitting || loading}>{submitting ? 'Signing in…' : 'Sign in'}</button>
      </form>
      <p className="auth-switch">New vendor? <Link href="/register">Register your organization</Link></p>
    </section>
  </main>;
}
