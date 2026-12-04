import { Response } from 'express';
import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { randomUUID } from 'crypto';
import { mkdir, rm, writeFile } from 'fs/promises';
import { basename, resolve } from 'path';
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

    if (existingUser?.role === 'VENDOR') {
      return res.status(403).json({ error: 'Vendor accounts sign in through the Vendor Portal' });
    }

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

    if (existingUser?.role === 'VENDOR') {
      return res.status(403).json({ error: 'Vendor accounts sign in through the Vendor Portal' });
    }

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
    const { name, email, phone, password } = req.body;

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
        role: 'CUSTOMER'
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

export async function registerVendor(req: AuthenticatedRequest, res: Response) {
  let savedDocument: string | null = null;
  try {
    const { name, email, phone, password, confirmPassword, licenseFile } = req.body || {};
    const normalizedName = typeof name === 'string' ? name.trim() : '';
    const normalizedEmail = typeof email === 'string' ? email.trim().toLowerCase() : '';
    const normalizedPhone = typeof phone === 'string' ? normalizePhone(phone) : '';

    if (!normalizedName || !normalizedEmail || !normalizedPhone || !password || !confirmPassword || !licenseFile) {
      return res.status(400).json({ error: 'Organization name, email, phone, password, password confirmation, and organization license are required' });
    }
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(normalizedEmail)) {
      return res.status(400).json({ error: 'A valid email address is required' });
    }
    if (normalizedPhone.length < 9) {
      return res.status(400).json({ error: 'A valid phone number is required' });
    }
    if (String(password).length < 8) {
      return res.status(400).json({ error: 'Password must be at least 8 characters' });
    }
    if (String(confirmPassword) !== String(password)) {
      return res.status(400).json({ error: 'Passwords do not match' });
    }
    if (!licenseFile || typeof licenseFile.base64 !== 'string' || typeof licenseFile.mimeType !== 'string' || typeof licenseFile.name !== 'string') {
      return res.status(400).json({ error: 'Upload an organization license as an image or PDF' });
    }
    const mimeType = licenseFile.mimeType.toLowerCase();
    const extensions: Record<string, string> = {
      'application/pdf': '.pdf',
      'image/jpeg': '.jpg',
      'image/png': '.png',
      'image/webp': '.webp',
    };
    const extension = extensions[mimeType];
    if (!extension) {
      return res.status(400).json({ error: 'License file must be a PDF, JPG, PNG, or WEBP image' });
    }
    const encoded = licenseFile.base64.replace(/^data:[^;]+;base64,/, '');
    if (!encoded || !/^[A-Za-z0-9+/]+={0,2}$/.test(encoded) || encoded.length > 14_000_000) {
      return res.status(400).json({ error: 'License file is empty or exceeds the 10 MB limit' });
    }
    const document = Buffer.from(encoded, 'base64');
    if (!document.length || document.length > 10 * 1024 * 1024) {
      return res.status(400).json({ error: 'License file is empty or exceeds the 10 MB limit' });
    }
    const isPdf = mimeType === 'application/pdf' && document.subarray(0, 5).toString() === '%PDF-';
    const isJpeg = mimeType === 'image/jpeg' && document[0] === 0xff && document[1] === 0xd8 && document[2] === 0xff;
    const isPng = mimeType === 'image/png' && document.subarray(0, 8).equals(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]));
    const isWebp = mimeType === 'image/webp' && document.subarray(0, 4).toString() === 'RIFF' && document.subarray(8, 12).toString() === 'WEBP';
    if (!isPdf && !isJpeg && !isPng && !isWebp) {
      return res.status(400).json({ error: 'The license file does not match its selected file type' });
    }
    const originalName = basename(licenseFile.name).replace(/[\r\n\0]/g, '').slice(0, 180) || `organization-license${extension}`;

    const existingUser = await prisma.user.findFirst({
      where: { OR: [{ email: normalizedEmail }, { phone: normalizedPhone }] },
    });
    if (existingUser) {
      return res.status(409).json({ error: 'An account already uses this email address or phone number' });
    }

    const hashedPassword = await bcrypt.hash(String(password), 10);
    const storageDir = resolve(process.env.VENDOR_LICENSE_DIR || 'uploads/vendor-licenses');
    const documentKey = `${randomUUID()}${extension}`;
    savedDocument = resolve(storageDir, documentKey.split('/').at(-1)!);
    await mkdir(storageDir, { recursive: true });
    await writeFile(savedDocument, document, { flag: 'wx', mode: 0o600 });
    const { user, vendor } = await prisma.$transaction(async (tx) => {
      const createdUser = await tx.user.create({
        data: {
          name: normalizedName,
          email: normalizedEmail,
          phone: normalizedPhone,
          password: hashedPassword,
          role: 'VENDOR',
        },
      });
      const createdVendor = await tx.vendor.create({
        data: {
          userId: createdUser.id,
          licenseFilePath: documentKey,
          licenseFileName: originalName,
          licenseMimeType: mimeType,
        },
      });
      return { user: createdUser, vendor: createdVendor };
    });

    return res.status(201).json({
      token: signToken(user),
      user: publicUser(user),
      vendor: { id: vendor.id, name: user.name },
    });
  } catch (error: any) {
    if (savedDocument) await rm(savedDocument, { force: true }).catch(() => undefined);
    if (error?.code === 'P2002') {
      return res.status(409).json({ error: 'Email already registered' });
    }
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function updateVendorAccount(req: AuthenticatedRequest, res: Response) {
  try {
    if (!req.user || req.user.role !== 'VENDOR') return res.status(403).json({ error: 'Vendor account access is required' });
    const { email, phone, currentPassword } = req.body || {};
    const normalizedEmail = typeof email === 'string' ? email.trim().toLowerCase() : undefined;
    const normalizedPhone = typeof phone === 'string' ? normalizePhone(phone) : undefined;
    if (normalizedEmail !== undefined && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(normalizedEmail)) {
      return res.status(400).json({ error: 'A valid email address is required' });
    }
    if (normalizedPhone !== undefined && normalizedPhone.length < 9) {
      return res.status(400).json({ error: 'A valid phone number is required' });
    }
    const user = await prisma.user.findUnique({ where: { id: req.user.id } });
    if (!user) return res.status(404).json({ error: 'User not found' });
    const emailChanged = normalizedEmail !== undefined && normalizedEmail !== user.email;
    if (emailChanged && (!currentPassword || !(await bcrypt.compare(String(currentPassword), user.password)))) {
      return res.status(401).json({ error: 'Enter your current password to change your email' });
    }
    const updated = await prisma.user.update({
      where: { id: user.id },
      data: {
        ...(normalizedEmail !== undefined && { email: normalizedEmail }),
        ...(normalizedPhone !== undefined && { phone: normalizedPhone }),
      },
    });
    return res.status(200).json(publicUser(updated));
  } catch (error: any) {
    if (error?.code === 'P2002') return res.status(409).json({ error: 'Email already registered' });
    return res.status(500).json({ error: error.message || 'Unable to update account' });
  }
}

export async function changeVendorPassword(req: AuthenticatedRequest, res: Response) {
  try {
    if (!req.user || req.user.role !== 'VENDOR') return res.status(403).json({ error: 'Vendor account access is required' });
    const { currentPassword, newPassword, confirmPassword } = req.body || {};
    if (!currentPassword || !newPassword || !confirmPassword) return res.status(400).json({ error: 'All password fields are required' });
    if (String(newPassword).length < 8) return res.status(400).json({ error: 'Password must be at least 8 characters' });
    if (String(newPassword) !== String(confirmPassword)) return res.status(400).json({ error: 'Passwords do not match' });
    const user = await prisma.user.findUnique({ where: { id: req.user.id } });
    if (!user || !(await bcrypt.compare(String(currentPassword), user.password))) {
      return res.status(401).json({ error: 'Current password is incorrect' });
    }
    const password = await bcrypt.hash(String(newPassword), 10);
    await prisma.user.update({ where: { id: user.id }, data: { password } });
    return res.status(200).json({ message: 'Password changed successfully' });
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Unable to change password' });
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
