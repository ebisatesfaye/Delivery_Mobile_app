import { Response } from 'express';
import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { prisma } from '../utils/prisma';
import { AuthenticatedRequest } from '../middleware/auth.middleware';
import {
  normalizePhoneNumber,
  registerDeviceToken,
} from '../services/deviceToken.service';
import { deliverOtpNotification } from '../services/otpDelivery.service';

const JWT_SECRET = process.env.JWT_SECRET || 'simbo-secret-key-12345';
const OTP_EXPIRY_MS = 5 * 60 * 1000;
const otpStore = new Map<string, { code: string; expiresAt: number }>();

function normalizePhone(phone: string) {
  return normalizePhoneNumber(phone);
}

function emailFromPhone(phone: string) {
  return `${normalizePhone(phone)}@simbo.local`;
}

function publicUser(user: {
  id: string;
  name: string;
  email: string;
  phone: string;
  role: string;
  createdAt: Date;
}) {
  return {
    id: user.id,
    name: user.name,
    email: user.email,
    phone: user.phone,
    role: user.role,
    createdAt: user.createdAt
  };
}

function signToken(user: { id: string; email: string; role: string }) {
  return jwt.sign(
    { id: user.id, email: user.email, role: user.role },
    JWT_SECRET,
    { expiresIn: '7d' }
  );
}

async function bindVerifiedFcmToken(
  fcmToken: unknown,
  platform: unknown,
  user: { id: string; phone: string },
) {
  const trimmedFcmToken = typeof fcmToken === 'string' ? fcmToken.trim() : '';
  if (!trimmedFcmToken) return;
  await registerDeviceToken({
    token: trimmedFcmToken,
    platform: typeof platform === 'string' ? platform : undefined,
    phone: user.phone,
    userId: user.id,
    verifiedOwner: true,
  }).catch(() => false);
}

export async function requestOtp(req: AuthenticatedRequest, res: Response) {
  try {
    const { phone, fcmToken, platform } = req.body;
    const normalizedPhone = normalizePhone(phone || '');

    if (!normalizedPhone || normalizedPhone.length < 9) {
      return res.status(400).json({ error: 'Valid phone number is required' });
    }

    const trimmedFcmToken =
      typeof fcmToken === 'string' ? fcmToken.trim() : '';

    const email = emailFromPhone(normalizedPhone);
    const existingUser = await prisma.user.findFirst({
      where: {
        OR: [
          { phone: normalizedPhone },
          { email }
        ]
      }
    });

    if (existingUser && !existingUser.name.startsWith('Customer ')) {
      await bindVerifiedFcmToken(fcmToken, platform, existingUser);

      const token = signToken(existingUser);
      console.log(`[SIMBO AUTH] Phone: ${normalizedPhone} | Direct Login (User: ${existingUser.name})`);
      return res.status(200).json({
        message: 'Logged in successfully',
        token,
        user: publicUser(existingUser),
        alreadyRegistered: true
      });
    }

    // const code = Math.floor(100000 + Math.random() * 900000).toString();
    const code = '123456'; // 4-digit OTP for testing

    otpStore.set(normalizedPhone, {
      code,
      expiresAt: Date.now() + OTP_EXPIRY_MS
    });

    const isProduction = (process.env.NODE_ENV || '').trim().toLowerCase() === 'production';
    if (!isProduction) {
      console.log(`[SIMBO OTP] Phone: ${normalizedPhone} | Code: ${code}`);
    } else {
      console.log(`[SIMBO OTP] Phone: ${normalizedPhone} | OTP generated`);
    }

    if (trimmedFcmToken) {
      await registerDeviceToken({
        token: trimmedFcmToken,
        platform,
        phone: normalizedPhone,
        verifiedOwner: false,
      }).catch((err) => {
        console.error('[SIMBO OTP] Failed to pre-register device FCM token:', err?.message || err);
        return false;
      });
    }

    // Delivery errors must never invalidate or mutate the generated OTP in otpStore.
    const deliveryResult = await deliverOtpNotification({
      phone: normalizedPhone,
      code,
      fcmTokens: trimmedFcmToken ? [trimmedFcmToken] : [],
    });

    return res.status(200).json({
      message: 'OTP sent successfully',
      phone: normalizedPhone,
      alreadyRegistered: false,
      deliveryProvider: deliveryResult.provider,
      notificationDelivered: deliveryResult.delivered,
      ...(isProduction ? {} : { code }),
    });
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function verifyOtp(req: AuthenticatedRequest, res: Response) {
  try {
    const { phone, otp, fcmToken, platform } = req.body;
    const normalizedPhone = normalizePhone(phone || '');

    if (!normalizedPhone || !otp) {
      return res.status(400).json({ error: 'Phone number and OTP are required' });
    }

    const otpRecord = otpStore.get(normalizedPhone);
    if (!otpRecord) {
      return res.status(401).json({ error: 'Request a new OTP first' });
    }

    if (Date.now() > otpRecord.expiresAt) {
      otpStore.delete(normalizedPhone);
      return res.status(401).json({ error: 'OTP expired. Request a new one' });
    }

    if (otpRecord.code !== otp.toString().trim()) {
      return res.status(401).json({ error: 'Invalid OTP' });
    }

    otpStore.delete(normalizedPhone);

    const email = emailFromPhone(normalizedPhone);
    const existingUser = await prisma.user.findFirst({
      where: {
        OR: [
          { phone: normalizedPhone },
          { email }
        ]
      }
    });

    const isNewCustomer = !existingUser || existingUser.name.startsWith('Customer ');

    const user = existingUser || await prisma.user.create({
      data: {
        name: `Customer ${normalizedPhone.slice(-4)}`,
        email,
        phone: normalizedPhone,
        password: '',
        role: 'CUSTOMER'
      }
    });

    const token = signToken(user);

    await bindVerifiedFcmToken(fcmToken, platform, user);

    return res.status(200).json({
      token,
      user: publicUser(user),
      isNewCustomer
    });
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function updateName(req: AuthenticatedRequest, res: Response) {
  try {
    if (!req.user) {
      return res.status(401).json({ error: 'Unauthorized' });
    }
    const { name } = req.body;
    if (!name || name.trim().length === 0) {
      return res.status(400).json({ error: 'Name is required' });
    }

    const user = await prisma.user.update({
      where: { id: req.user.id },
      data: { name: name.trim() }
    });

    return res.status(200).json(publicUser(user));
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function register(req: AuthenticatedRequest, res: Response) {
  try {
    const { name, email, phone, password, role } = req.body;

    if (!name || !email || !phone || !password) {
      return res.status(400).json({ error: 'All fields are required' });
    }

    const existingUser = await prisma.user.findUnique({
      where: { email }
    });

    if (existingUser) {
      return res.status(400).json({ error: 'Email already registered' });
    }

    const hashedPassword = await bcrypt.hash(password, 10);
    const user = await prisma.user.create({
      data: {
        name,
        email,
        phone,
        password: hashedPassword,
        role: role || 'CUSTOMER'
      }
    });

    const token = signToken(user);

    return res.status(201).json({
      token,
      user: publicUser(user)
    });
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function login(req: AuthenticatedRequest, res: Response) {
  try {
    const { email, password, fcmToken, platform } = req.body;

    if (!email || !password) {
      return res.status(400).json({ error: 'Email and password are required' });
    }

    const user = await prisma.user.findUnique({
      where: { email }
    });

    if (!user) {
      return res.status(401).json({ error: 'Invalid email or password' });
    }

    const isValidPassword = await bcrypt.compare(password, user.password);
    if (!isValidPassword) {
      return res.status(401).json({ error: 'Invalid email or password' });
    }

    const token = signToken(user);

    await bindVerifiedFcmToken(fcmToken, platform, user);

    return res.status(200).json({
      token,
      user: publicUser(user)
    });
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function getMe(req: AuthenticatedRequest, res: Response) {
  try {
    if (!req.user) {
      return res.status(401).json({ error: 'Unauthorized' });
    }

    const user = await prisma.user.findUnique({
      where: { id: req.user.id }
    });

    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }

    return res.status(200).json(publicUser(user));
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}
