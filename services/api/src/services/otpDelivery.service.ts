import { FcmMulticastPayload, FcmMulticastResult, sendFcmMulticast } from './firebase.service';
import { getTokensForPhone, removeInvalidTokens } from './deviceToken.service';

export interface OtpDeliveryPayload {
  phone: string;
  code: string;
  fcmTokens?: string[];
}

export interface OtpDeliveryResult {
  provider: string;
  delivered: boolean;
  sentCount?: number;
  skippedReason?: string;
  error?: string;
}

export interface OtpDeliveryProvider {
  readonly name: string;
  sendOtp(payload: OtpDeliveryPayload): Promise<OtpDeliveryResult>;
}

export interface OtpDeliveryDependencies {
  sendFcm?: (payload: FcmMulticastPayload) => Promise<FcmMulticastResult>;
  lookupTokens?: (phone: string, extraTokens?: Array<string | null | undefined>) => Promise<string[]>;
  pruneInvalidTokens?: (tokens: string[]) => Promise<void>;
  getNodeEnv?: () => string | undefined;
}

export class FcmOtpDeliveryProvider implements OtpDeliveryProvider {
  readonly name = 'FCM';

  constructor(private readonly deps: OtpDeliveryDependencies = {}) {}

  async sendOtp(payload: OtpDeliveryPayload): Promise<OtpDeliveryResult> {
    const nodeEnv = (this.deps.getNodeEnv?.() ?? process.env.NODE_ENV ?? '').trim().toLowerCase();
    if (nodeEnv === 'production') {
      console.warn(
        `[OTP DELIVERY] Blocked OTP push notification in production (NODE_ENV=production) for ${payload.phone}.`,
      );
      return {
        provider: this.name,
        delivered: false,
        skippedReason: 'DISABLED_IN_PRODUCTION',
      };
    }

    const lookup = this.deps.lookupTokens ?? getTokensForPhone;
    const sendFcm = this.deps.sendFcm ?? sendFcmMulticast;
    const prune = this.deps.pruneInvalidTokens ?? removeInvalidTokens;

    try {
      const tokens = await lookup(payload.phone, payload.fcmTokens || []);
      if (tokens.length === 0) {
        console.warn(
          `[OTP DELIVERY] No FCM token registered for ${payload.phone}; OTP stored safely without push notification.`,
        );
        return {
          provider: this.name,
          delivered: false,
          skippedReason: 'NO_FCM_TOKEN',
        };
      }

      const result = await sendFcm({
        tokens,
        title: 'Yeroo Verification Code',
        body: `Your Yeroo OTP code is ${payload.code}. It expires in 5 minutes.`,
        data: {
          type: 'OTP_VERIFICATION',
          otp: payload.code,
          phone: payload.phone,
        },
        channelId: 'yeroo_otp_channel',
      });

      if (result.invalidTokens.length > 0) {
        await prune(result.invalidTokens);
      }

      if (result.sentCount > 0) {
        console.log(
          `[OTP DELIVERY] Sent dev/test OTP via FCM to ${result.sentCount}/${tokens.length} device(s) for ${payload.phone}.`,
        );
        return {
          provider: this.name,
          delivered: true,
          sentCount: result.sentCount,
        };
      }

      console.error(
        `[OTP DELIVERY] FCM failed to deliver OTP for ${payload.phone}: ${result.error || 'delivery failed'}`,
      );
      return {
        provider: this.name,
        delivered: false,
        sentCount: 0,
        error: result.error || 'FCM_DELIVERY_FAILED',
      };
    } catch (err: any) {
      console.error(
        `[OTP DELIVERY] Unexpected error while sending OTP via FCM for ${payload.phone}:`,
        err?.message || err,
      );
      return {
        provider: this.name,
        delivered: false,
        error: err?.message || 'FCM_UNEXPECTED_ERROR',
      };
    }
  }
}

/**
 * Placeholder provider for future SMS integration (e.g. AfroMessage, Twilio, Ethio Telecom).
 * Set OTP_DELIVERY_PROVIDER=SMS and implement the HTTP dispatch call here without modifying
 * OTP generation, expiration, or verification in auth.controller.ts.
 */
export class SmsOtpDeliveryProvider implements OtpDeliveryProvider {
  readonly name = 'SMS';

  async sendOtp(payload: OtpDeliveryPayload): Promise<OtpDeliveryResult> {
    const smsGatewayUrl = process.env.SMS_PROVIDER_URL?.trim();
    const smsApiKey = process.env.SMS_API_KEY?.trim();

    if (!smsGatewayUrl || !smsApiKey) {
      console.warn(
        `[OTP DELIVERY] SMS provider selected for ${payload.phone}, but SMS_PROVIDER_URL/SMS_API_KEY is not configured yet.`,
      );
      return {
        provider: this.name,
        delivered: false,
        skippedReason: 'SMS_PROVIDER_NOT_CONFIGURED',
      };
    }

    // Future SMS gateway HTTP call goes here.
    console.log(`[OTP DELIVERY] Ready to dispatch SMS OTP to ${payload.phone} via configured SMS gateway.`);
    return {
      provider: this.name,
      delivered: false,
      skippedReason: 'SMS_ADAPTER_STUB',
    };
  }
}

export class ConsoleOtpDeliveryProvider implements OtpDeliveryProvider {
  readonly name = 'CONSOLE';

  async sendOtp(payload: OtpDeliveryPayload): Promise<OtpDeliveryResult> {
    if ((process.env.NODE_ENV || '').toLowerCase() !== 'production') {
      console.log(`[OTP DELIVERY] Console provider active for ${payload.phone}.`);
    }
    return {
      provider: this.name,
      delivered: true,
    };
  }
}

export function getConfiguredOtpDeliveryProviderName(): string {
  const configured = (process.env.OTP_DELIVERY_PROVIDER || 'FCM').trim().toUpperCase();
  return configured || 'FCM';
}

export function createOtpDeliveryProvider(
  providerName = getConfiguredOtpDeliveryProviderName(),
  deps: OtpDeliveryDependencies = {},
): OtpDeliveryProvider {
  switch (providerName.trim().toUpperCase()) {
    case 'SMS':
      return new SmsOtpDeliveryProvider();
    case 'CONSOLE':
    case 'NONE':
      return new ConsoleOtpDeliveryProvider();
    case 'FCM':
    default:
      return new FcmOtpDeliveryProvider(deps);
  }
}

export async function deliverOtpNotification(
  payload: OtpDeliveryPayload,
  provider: OtpDeliveryProvider = createOtpDeliveryProvider(),
): Promise<OtpDeliveryResult> {
  try {
    return await provider.sendOtp(payload);
  } catch (err: any) {
    // Never let delivery errors propagate up to invalidate OTP generation/storage.
    console.error('[OTP DELIVERY] Delivery provider threw unexpectedly:', err?.message || err);
    return {
      provider: provider.name,
      delivered: false,
      error: err?.message || 'DELIVERY_ERROR',
    };
  }
}
