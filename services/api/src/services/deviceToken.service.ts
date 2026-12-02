import { prisma } from '../utils/prisma';

export type DevicePlatform = 'ANDROID' | 'IOS' | 'WEB';

interface MemoryTokenEntry {
  token: string;
  platform: DevicePlatform;
  phone: string | null;
  userId: string | null;
}

const memoryTokenStore = new Map<string, MemoryTokenEntry>();

export function normalizePhoneNumber(phone: string): string {
  return phone.replace(/[^\d+]/g, '');
}

export function normalizePlatform(platform?: string): DevicePlatform {
  const upper = String(platform || 'ANDROID').trim().toUpperCase();
  if (upper === 'IOS' || upper === 'WEB') return upper;
  return 'ANDROID';
}

function isMissingDeviceTokenTable(error: any): boolean {
  return error?.code === 'P2021' || error?.code === 'P2022';
}

export interface RegisterDeviceTokenInput {
  token: string;
  platform?: string;
  phone?: string | null;
  userId?: string | null;
  verifiedOwner: boolean;
}

export async function registerDeviceToken(
  input: RegisterDeviceTokenInput,
): Promise<boolean> {
  const token = String(input.token || '').trim();
  if (!token || token.length < 16 || token.length > 4096) {
    return false;
  }

  const platform = normalizePlatform(input.platform);
  const normalizedPhone = input.phone ? normalizePhoneNumber(input.phone) : null;

  try {
    const existing = await prisma.deviceToken.findUnique({ where: { token } });

    if (!input.verifiedOwner) {
      // Pre-login callers cannot reassign a token already verified to a different user.
      if (existing?.userId) {
        return false;
      }
      await prisma.deviceToken.upsert({
        where: { token },
        update: {
          platform,
          ...(normalizedPhone && { phone: normalizedPhone }),
          lastSeen: new Date(),
        },
        create: {
          token,
          platform,
          phone: normalizedPhone,
          userId: null,
          lastSeen: new Date(),
        },
      });
      return true;
    }

    await prisma.deviceToken.upsert({
      where: { token },
      update: {
        platform,
        userId: input.userId ?? existing?.userId ?? null,
        ...(normalizedPhone && { phone: normalizedPhone }),
        lastSeen: new Date(),
      },
      create: {
        token,
        platform,
        phone: normalizedPhone,
        userId: input.userId ?? null,
        lastSeen: new Date(),
      },
    });
    return true;
  } catch (err: any) {
    if (isMissingDeviceTokenTable(err)) {
      const existingMem = memoryTokenStore.get(token);
      if (!input.verifiedOwner && existingMem?.userId) {
        return false;
      }
      memoryTokenStore.set(token, {
        token,
        platform,
        phone: normalizedPhone ?? existingMem?.phone ?? null,
        userId: input.verifiedOwner
          ? (input.userId ?? existingMem?.userId ?? null)
          : null,
      });
      return true;
    }
    console.error('[DEVICE TOKEN] Failed to persist FCM token:', err?.message || err);
    return false;
  }
}

export async function getTokensForPhone(
  phone: string,
  extraTokens: Array<string | null | undefined> = [],
): Promise<string[]> {
  const normalizedPhone = normalizePhoneNumber(phone);
  const collected = new Set<string>();

  for (const candidate of extraTokens) {
    const trimmed = typeof candidate === 'string' ? candidate.trim() : '';
    if (trimmed) collected.add(trimmed);
  }

  try {
    const rows = await prisma.deviceToken.findMany({
      where: {
        OR: [
          { phone: normalizedPhone },
          { user: { phone: normalizedPhone } },
        ],
      },
      select: { token: true },
      orderBy: { lastSeen: 'desc' },
      take: 10,
    });
    for (const row of rows) {
      if (row.token) collected.add(row.token);
    }
  } catch (err: any) {
    if (isMissingDeviceTokenTable(err)) {
      for (const entry of memoryTokenStore.values()) {
        if (entry.phone === normalizedPhone) {
          collected.add(entry.token);
        }
      }
    } else {
      console.error('[DEVICE TOKEN] Lookup error:', err?.message || err);
    }
  }

  return Array.from(collected);
}

export async function removeInvalidTokens(tokens: string[]): Promise<void> {
  if (tokens.length === 0) return;
  for (const t of tokens) {
    memoryTokenStore.delete(t);
  }
  try {
    await prisma.deviceToken.deleteMany({
      where: { token: { in: tokens } },
    });
  } catch (err: any) {
    if (!isMissingDeviceTokenTable(err)) {
      console.error('[DEVICE TOKEN] Failed to prune invalid tokens:', err?.message || err);
    }
  }
}

export async function unregisterDeviceToken(
  token: string,
  userId?: string,
): Promise<void> {
  const trimmed = String(token || '').trim();
  if (!trimmed) return;

  const mem = memoryTokenStore.get(trimmed);
  if (mem && (!userId || mem.userId === userId)) {
    memoryTokenStore.delete(trimmed);
  }

  try {
    await prisma.deviceToken.deleteMany({
      where: {
        token: trimmed,
        ...(userId ? { userId } : {}),
      },
    });
  } catch (err: any) {
    if (!isMissingDeviceTokenTable(err)) {
      console.error('[DEVICE TOKEN] Failed to unregister token:', err?.message || err);
    }
  }
}
