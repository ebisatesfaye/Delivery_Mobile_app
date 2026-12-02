import { Response } from 'express';
import { prisma } from '../utils/prisma';
import { AuthenticatedRequest } from '../middleware/auth.middleware';
import {
  registerDeviceToken,
  unregisterDeviceToken,
} from '../services/deviceToken.service';

export async function registerFcmToken(req: AuthenticatedRequest, res: Response) {
  try {
    if (!req.user) {
      return res.status(401).json({ error: 'Unauthorized' });
    }

    const { token, fcmToken, platform } = req.body || {};
    const resolvedToken = String(token || fcmToken || '').trim();

    if (!resolvedToken) {
      return res.status(400).json({ error: 'Valid FCM token is required' });
    }

    const user = await prisma.user.findUnique({
      where: { id: req.user.id },
      select: { id: true, phone: true },
    });

    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }

    const saved = await registerDeviceToken({
      token: resolvedToken,
      platform,
      phone: user.phone,
      userId: user.id,
      verifiedOwner: true,
    });

    if (!saved) {
      return res.status(400).json({ error: 'Invalid FCM token format' });
    }

    return res.status(200).json({
      message: 'FCM token registered successfully',
    });
  } catch (error: any) {
    console.error('[NOTIFICATION] registerFcmToken error:', error?.message || error);
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function removeFcmToken(req: AuthenticatedRequest, res: Response) {
  try {
    if (!req.user) {
      return res.status(401).json({ error: 'Unauthorized' });
    }

    const { token, fcmToken } = req.body || {};
    const queryToken = req.query?.token;
    const resolvedToken = String(token || fcmToken || queryToken || '').trim();

    if (resolvedToken) {
      await unregisterDeviceToken(resolvedToken, req.user.id);
    }

    return res.status(200).json({ message: 'FCM token unregistered successfully' });
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}
