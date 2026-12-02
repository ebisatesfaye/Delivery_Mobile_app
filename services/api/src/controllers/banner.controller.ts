import { Request, Response } from 'express';
import { prisma } from '../utils/prisma';
import { AuthenticatedRequest } from '../middleware/auth.middleware';

export const FALLBACK_HOME_BANNERS = [
  {
    id: 'default-food-banner',
    title: 'Delicious Food',
    highlightTitle: 'Delivered Fast!',
    subtitle: 'Enjoy your favorite meals with Yeroo Delivery',
    ctaText: 'Order Now',
    imageUrl:
      'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&q=80&w=800',
    placement: 'HOME',
    targetType: 'CATEGORY',
    targetId: 'FOOD',
    sortOrder: 0,
    active: true,
  },
  {
    id: 'default-shopping-banner',
    title: 'Shop Local,',
    highlightTitle: 'Delivered Today!',
    subtitle: 'Groceries, electronics & market items across Nekemte',
    ctaText: 'Shop Now',
    imageUrl:
      'https://images.unsplash.com/photo-1542838132-92c53300491e?auto=format&fit=crop&q=80&w=800',
    placement: 'HOME',
    targetType: 'CATEGORY',
    targetId: 'SHOPPING',
    sortOrder: 1,
    active: true,
  },
  {
    id: 'default-package-banner',
    title: 'Send Packages',
    highlightTitle: 'In Minutes!',
    subtitle: 'Safe door-to-door courier anywhere in Nekemte',
    ctaText: 'Send Now',
    imageUrl:
      'https://images.unsplash.com/photo-1566576912321-d58ddd7a6088?auto=format&fit=crop&q=80&w=800',
    placement: 'HOME',
    targetType: 'CATEGORY',
    targetId: 'PACKAGE',
    sortOrder: 2,
    active: true,
  },
];

export const FALLBACK_SHOPPING_BANNERS = [
  {
    id: 'default-shop-banner-1',
    title: 'Shop More,',
    highlightTitle: 'Pay Less',
    subtitle: 'Get your favorite products delivered to your doorstep.',
    ctaText: 'Shop Now',
    imageUrl:
      'https://images.unsplash.com/photo-1607082348824-0a96f2a4b9da?auto=format&fit=crop&q=80&w=800',
    placement: 'SHOPPING',
    targetType: 'SHOP_CATEGORY',
    targetId: 'All',
    sortOrder: 0,
    active: true,
  },
  {
    id: 'default-shop-banner-2',
    title: 'Latest Tech &',
    highlightTitle: 'Accessories',
    subtitle: 'Earbuds, smartphones & gadgets from trusted Nekemte shops',
    ctaText: 'Explore Tech',
    imageUrl:
      'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?auto=format&fit=crop&q=80&w=800',
    placement: 'SHOPPING',
    targetType: 'SHOP_CATEGORY',
    targetId: 'Electronics',
    sortOrder: 1,
    active: true,
  },
  {
    id: 'default-shop-banner-3',
    title: 'Fresh Style &',
    highlightTitle: 'Everyday Gear',
    subtitle: 'Fashion, backpacks & home essentials with fast delivery',
    ctaText: 'Browse Fashion',
    imageUrl:
      'https://images.unsplash.com/photo-1483985988635-76728e1935b8?auto=format&fit=crop&q=80&w=800',
    placement: 'SHOPPING',
    targetType: 'SHOP_CATEGORY',
    targetId: 'Fashion',
    sortOrder: 2,
    active: true,
  },
];

function isMissingSchemaError(error: any): boolean {
  return error?.code === 'P2021' || error?.code === 'P2022';
}

export async function getActiveBanners(req: Request, res: Response) {
  const placement = req.query.placement
    ? String(req.query.placement).toUpperCase()
    : undefined;

  try {
    const banners = await prisma.promotionalBanner.findMany({
      where: {
        active: true,
        ...(placement && { placement }),
      },
      orderBy: [{ sortOrder: 'asc' }, { createdAt: 'desc' }],
    });
    return res.status(200).json(banners);
  } catch (error: any) {
    if (isMissingSchemaError(error)) {
      return res.status(200).json(
        placement === 'SHOPPING'
          ? FALLBACK_SHOPPING_BANNERS
          : FALLBACK_HOME_BANNERS,
      );
    }
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function getAllBanners(req: AuthenticatedRequest, res: Response) {
  try {
    const placement = req.query.placement
      ? String(req.query.placement).toUpperCase()
      : undefined;
    const banners = await prisma.promotionalBanner.findMany({
      where: placement ? { placement } : undefined,
      orderBy: [{ sortOrder: 'asc' }, { createdAt: 'desc' }],
    });
    return res.status(200).json(banners);
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function createBanner(req: AuthenticatedRequest, res: Response) {
  try {
    const {
      title,
      highlightTitle = '',
      subtitle,
      ctaText = 'Order Now',
      imageUrl,
      placement = 'HOME',
      targetType = 'CATEGORY',
      targetId = null,
      sortOrder = 0,
      active = true,
    } = req.body;

    if (!title || !subtitle || !imageUrl) {
      return res.status(400).json({ error: 'title, subtitle, and imageUrl are required' });
    }

    const banner = await prisma.promotionalBanner.create({
      data: {
        title: String(title).trim(),
        highlightTitle: String(highlightTitle).trim(),
        subtitle: String(subtitle).trim(),
        ctaText: String(ctaText).trim() || 'Order Now',
        imageUrl: String(imageUrl).trim(),
        placement: String(placement).toUpperCase(),
        targetType: String(targetType).trim(),
        targetId: targetId ? String(targetId).trim() : null,
        sortOrder: Number(sortOrder) || 0,
        active: Boolean(active),
      },
    });

    return res.status(201).json(banner);
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function updateBanner(req: AuthenticatedRequest, res: Response) {
  try {
    const { id } = req.params;
    const {
      title,
      highlightTitle,
      subtitle,
      ctaText,
      imageUrl,
      placement,
      targetType,
      targetId,
      sortOrder,
      active,
    } = req.body;

    const existing = await prisma.promotionalBanner.findUnique({ where: { id } });
    if (!existing) {
      return res.status(404).json({ error: 'Banner not found' });
    }

    const updated = await prisma.promotionalBanner.update({
      where: { id },
      data: {
        ...(title !== undefined && { title: String(title).trim() }),
        ...(highlightTitle !== undefined && { highlightTitle: String(highlightTitle).trim() }),
        ...(subtitle !== undefined && { subtitle: String(subtitle).trim() }),
        ...(ctaText !== undefined && { ctaText: String(ctaText).trim() }),
        ...(imageUrl !== undefined && { imageUrl: String(imageUrl).trim() }),
        ...(placement !== undefined && { placement: String(placement).toUpperCase() }),
        ...(targetType !== undefined && { targetType: String(targetType).trim() }),
        ...(targetId !== undefined && { targetId: targetId ? String(targetId).trim() : null }),
        ...(sortOrder !== undefined && { sortOrder: Number(sortOrder) || 0 }),
        ...(active !== undefined && { active: Boolean(active) }),
      },
    });

    return res.status(200).json(updated);
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function deleteBanner(req: AuthenticatedRequest, res: Response) {
  try {
    const { id } = req.params;
    const existing = await prisma.promotionalBanner.findUnique({ where: { id } });
    if (!existing) {
      return res.status(404).json({ error: 'Banner not found' });
    }

    await prisma.promotionalBanner.delete({ where: { id } });
    return res.status(200).json({ message: 'Banner deleted successfully' });
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}
