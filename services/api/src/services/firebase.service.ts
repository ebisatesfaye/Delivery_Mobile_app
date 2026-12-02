import fs from 'fs';
import path from 'path';
import {
  App,
  ServiceAccount,
  cert,
  getApps,
  initializeApp,
} from 'firebase-admin/app';
import {
  SendResponse,
  getMessaging,
} from 'firebase-admin/messaging';

export interface FcmMulticastPayload {
  tokens: string[];
  title: string;
  body: string;
  data?: Record<string, string>;
  channelId?: string;
}

export interface FcmMulticastResult {
  sentCount: number;
  failureCount: number;
  invalidTokens: string[];
  error?: string;
}

let missingConfigLogged = false;

function normalizePrivateKey(rawKey?: string): string | undefined {
  if (!rawKey) return undefined;
  return rawKey.replace(/\\n/g, '\n');
}

function loadServiceAccountCredential(): ServiceAccount | null {
  const inlineJson = process.env.FIREBASE_SERVICE_ACCOUNT_JSON?.trim();
  if (inlineJson) {
    const parsed = JSON.parse(inlineJson) as Record<string, unknown>;
    if (typeof parsed.private_key === 'string') {
      parsed.private_key = normalizePrivateKey(parsed.private_key);
    }
    return parsed as unknown as ServiceAccount;
  }

  const projectId = process.env.FIREBASE_PROJECT_ID?.trim();
  const clientEmail = process.env.FIREBASE_CLIENT_EMAIL?.trim();
  const privateKey = normalizePrivateKey(process.env.FIREBASE_PRIVATE_KEY?.trim());
  if (projectId && clientEmail && privateKey) {
    return {
      projectId,
      clientEmail,
      privateKey,
    };
  }

  const filePath =
    process.env.FIREBASE_SERVICE_ACCOUNT_PATH?.trim() ||
    process.env.GOOGLE_APPLICATION_CREDENTIALS?.trim();
  if (filePath) {
    const resolvedPath = path.isAbsolute(filePath)
      ? filePath
      : path.resolve(process.cwd(), filePath);
    if (fs.existsSync(resolvedPath)) {
      const parsed = JSON.parse(fs.readFileSync(resolvedPath, 'utf8')) as Record<string, unknown>;
      if (typeof parsed.private_key === 'string') {
        parsed.private_key = normalizePrivateKey(parsed.private_key);
      }
      return parsed as unknown as ServiceAccount;
    }
    console.warn(`[FIREBASE] Credential file not found at: ${resolvedPath}`);
  }

  return null;
}

export function getFirebaseApp(): App | null {
  const apps = getApps();
  if (apps.length > 0 && apps[0]) {
    return apps[0];
  }

  try {
    const serviceAccount = loadServiceAccountCredential();
    if (!serviceAccount) {
      if (!missingConfigLogged) {
        missingConfigLogged = true;
        console.warn(
          '[FIREBASE] Not configured: set FIREBASE_SERVICE_ACCOUNT_JSON or FIREBASE_PROJECT_ID / FIREBASE_CLIENT_EMAIL / FIREBASE_PRIVATE_KEY.',
        );
      }
      return null;
    }

    return initializeApp({
      credential: cert(serviceAccount),
    });
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : String(err);
    console.error('[FIREBASE] Initialization error:', message);
    return null;
  }
}

export async function sendFcmMulticast(
  payload: FcmMulticastPayload,
): Promise<FcmMulticastResult> {
  const uniqueTokens = Array.from(
    new Set(payload.tokens.map((t) => t.trim()).filter(Boolean)),
  );

  if (uniqueTokens.length === 0) {
    return {
      sentCount: 0,
      failureCount: 0,
      invalidTokens: [],
      error: 'NO_TOKENS',
    };
  }

  const app = getFirebaseApp();
  if (!app) {
    return {
      sentCount: 0,
      failureCount: uniqueTokens.length,
      invalidTokens: [],
      error: 'FIREBASE_NOT_CONFIGURED',
    };
  }

  try {
    const response = await getMessaging(app).sendEachForMulticast({
      tokens: uniqueTokens,
      notification: {
        title: payload.title,
        body: payload.body,
      },
      data: payload.data || {},
      android: {
        priority: 'high',
        notification: {
          channelId: payload.channelId || 'yeroo_otp_channel',
          sound: 'default',
          priority: 'max',
        },
      },
      apns: {
        headers: {
          'apns-priority': '10',
        },
        payload: {
          aps: {
            alert: {
              title: payload.title,
              body: payload.body,
            },
            sound: 'default',
            contentAvailable: true,
          },
        },
      },
    });

    const invalidTokens: string[] = [];
    response.responses.forEach((resp: SendResponse, idx: number) => {
      if (!resp.success) {
        const code = resp.error?.code;
        console.error(
          `[FIREBASE] Token delivery failed (${idx}): ${code || resp.error?.message}`,
        );
        if (
          code === 'messaging/registration-token-not-registered' ||
          code === 'messaging/invalid-registration-token'
        ) {
          invalidTokens.push(uniqueTokens[idx]);
        }
      }
    });

    return {
      sentCount: response.successCount,
      failureCount: response.failureCount,
      invalidTokens,
    };
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : String(err);
    console.error('[FIREBASE] Multicast send failed:', message);
    return {
      sentCount: 0,
      failureCount: uniqueTokens.length,
      invalidTokens: [],
      error: message || 'FCM_SEND_ERROR',
    };
  }
}
