'use client';

import {
  createContext,
  ReactNode,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
} from 'react';
import { useRouter } from 'next/navigation';
import { apiRequest } from '@/lib/api';
import { PortalUser } from '@/types';

type SessionContextValue = {
  token: string | null;
  user: PortalUser | null;
  loading: boolean;
  accessError: string | null;
  signIn: (email: string, password: string) => Promise<void>;
  registerVendor: (input: {
    name: string;
    email: string;
    phone: string;
    password: string;
    confirmPassword: string;
    licenseFile: { name: string; mimeType: string; base64: string };
  }) => Promise<void>;
  signOut: () => void;
  updateUser: (user: PortalUser) => void;
};

const SessionContext = createContext<SessionContextValue | null>(null);

export function SessionProvider({ children }: { children: ReactNode }) {
  const [token, setToken] = useState<string | null>(null);
  const [user, setUser] = useState<PortalUser | null>(null);
  const [loading, setLoading] = useState(true);
  const [accessError, setAccessError] = useState<string | null>(null);

  useEffect(() => {
    const storedToken = window.localStorage.getItem('simbo_vendor_token');
    if (!storedToken) {
      setLoading(false);
      return;
    }

    setToken(storedToken);
    apiRequest<PortalUser>('/api/auth/me', storedToken)
      .then((currentUser) => {
        if (currentUser.role !== 'VENDOR') {
          setAccessError('This account does not have vendor portal access.');
          window.localStorage.removeItem('simbo_vendor_token');
          setToken(null);
          return;
        }
        setUser(currentUser);
      })
      .catch(() => {
        window.localStorage.removeItem('simbo_vendor_token');
        setToken(null);
      })
      .finally(() => setLoading(false));
  }, []);

  const signIn = useCallback(async (email: string, password: string) => {
    setAccessError(null);
    const result = await apiRequest<{ token: string; user: PortalUser }>(
      '/api/auth/login',
      null,
      { method: 'POST', body: JSON.stringify({ email, password }) },
    );
    if (result.user.role !== 'VENDOR') {
      throw new Error('This account does not have vendor portal access.');
    }
    window.localStorage.setItem('simbo_vendor_token', result.token);
    setToken(result.token);
    setUser(result.user);
  }, []);

  const registerVendor = useCallback(async (input: {
    name: string;
    email: string;
    phone: string;
    password: string;
    confirmPassword: string;
    licenseFile: { name: string; mimeType: string; base64: string };
  }) => {
    const result = await apiRequest<{ token: string; user: PortalUser }>('/api/auth/vendor/register', null, {
      method: 'POST',
      body: JSON.stringify(input),
    });
    if (result.user.role !== 'VENDOR') throw new Error('Vendor registration could not be completed.');
    window.localStorage.setItem('simbo_vendor_token', result.token);
    setToken(result.token);
    setUser(result.user);
    setAccessError(null);
  }, []);

  const signOut = useCallback(() => {
    window.localStorage.removeItem('simbo_vendor_token');
    setToken(null);
    setUser(null);
    setAccessError(null);
  }, []);

  const updateUser = useCallback((nextUser: PortalUser) => setUser(nextUser), []);

  const value = useMemo(
    () => ({ token, user, loading, accessError, signIn, registerVendor, signOut, updateUser }),
    [token, user, loading, accessError, signIn, registerVendor, signOut, updateUser],
  );

  return <SessionContext.Provider value={value}>{children}</SessionContext.Provider>;
}

export function useSession() {
  const value = useContext(SessionContext);
  if (!value) throw new Error('useSession must be used within SessionProvider');
  return value;
}

export function LoginRedirect() {
  const router = useRouter();
  useEffect(() => router.replace('/login'), [router]);
  return <div className="page-loading">Opening sign in…</div>;
}
