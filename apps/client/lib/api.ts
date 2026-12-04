const apiBaseUrl = (process.env.NEXT_PUBLIC_API_URL || 'https://delivery-mobile-app.onrender.com').replace(/\/$/, '');

export class ApiError extends Error {
  status: number;

  constructor(message: string, status: number) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
  }
}

export async function apiRequest<T>(
  path: string,
  token?: string | null,
  options: RequestInit = {},
): Promise<T> {
  const headers = new Headers(options.headers);
  headers.set('Accept', 'application/json');
  if (options.body) headers.set('Content-Type', 'application/json');
  if (token) headers.set('Authorization', `Bearer ${token}`);

  let response: Response;
  try {
    response = await fetch(`${apiBaseUrl}${path}`, {
      ...options,
      headers,
      cache: 'no-store',
    });
  } catch {
    throw new ApiError('Could not connect to the Simbo service. Check your connection and try again.', 0);
  }

  const payload = await response.json().catch(() => ({}));
  if (!response.ok) {
    throw new ApiError(payload.error || 'The request could not be completed.', response.status);
  }
  return payload as T;
}

export function formatETB(value: number) {
  return `${new Intl.NumberFormat('en-ET', { maximumFractionDigits: 0 }).format(value)} ETB`;
}

export function orderReference(id: string) {
  return `#${id.slice(0, 8).toUpperCase()}`;
}

export function formatDate(value: string) {
  return new Intl.DateTimeFormat('en-ET', {
    timeZone: 'Africa/Addis_Ababa',
    day: 'numeric',
    month: 'short',
    year: 'numeric',
  }).format(new Date(value));
}

export function initials(name: string) {
  return name
    .trim()
    .split(/\s+/)
    .slice(0, 2)
    .map((part) => part[0])
    .join('')
    .toUpperCase();
}
