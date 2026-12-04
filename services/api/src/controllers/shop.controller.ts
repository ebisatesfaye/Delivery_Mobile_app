import { Request, Response } from 'express';
import { Prisma, ShopVendor } from '@prisma/client';
import bcrypt from 'bcryptjs';
import { prisma } from '../utils/prisma';
import { AuthenticatedRequest } from '../middleware/auth.middleware';

type ShopProductWithVendor = Prisma.ShopProductGetPayload<{
  include: {
    vendor: {
      select: {
        id: true;
        name: true;
        neighborhood: true;
        landmark: true;
        latitude: true;
        longitude: true;
        rating: true;
        deliveryTimeRange: true;
        deliveryFee: true;
      };
    };
  };
}>;

function haversineKm(lat1: number, lon1: number, lat2: number, lon2: number): number {
  const toRad = (deg: number) => (deg * Math.PI) / 180;
  const R = 6371;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;
  return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

const CORE_CATEGORIES = [
  'Electronics',
  'Fashion',
  'Home & Kitchen',
  'Beauty',
];

const DEFAULT_CATEGORIES = ['All', ...CORE_CATEGORIES, 'More'];

function isMissingSchemaError(error: any): boolean {
  return error?.code === 'P2021' || error?.code === 'P2022';
}

export async function getShopVendors(req: Request, res: Response) {
  try {
    const { neighborhood, search, lat, lng } = req.query;

    const filters: any = { active: true };
    if (neighborhood && neighborhood !== 'All') {
      filters.neighborhood = { equals: String(neighborhood), mode: 'insensitive' };
    }
    if (search) {
      const q = String(search).trim();
      filters.OR = [
        { name: { contains: q, mode: 'insensitive' } },
        { description: { contains: q, mode: 'insensitive' } },
        { neighborhood: { contains: q, mode: 'insensitive' } },
      ];
    }

    let vendors: ShopVendor[] = await prisma.shopVendor.findMany({
      where: filters,
      orderBy: { rating: 'desc' },
    });

    const userLat = lat !== undefined ? Number(lat) : NaN;
    const userLng = lng !== undefined ? Number(lng) : NaN;
    if (!Number.isNaN(userLat) && !Number.isNaN(userLng)) {
      vendors = vendors.sort(
        (a: ShopVendor, b: ShopVendor) =>
          haversineKm(userLat, userLng, a.latitude, a.longitude) -
          haversineKm(userLat, userLng, b.latitude, b.longitude),
      );
    }

    return res.status(200).json(vendors);
  } catch (error: any) {
    if (isMissingSchemaError(error)) {
      return res.status(200).json([]);
    }
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function getShopVendorById(req: Request, res: Response) {
  try {
    const { id } = req.params;
    const vendor = await prisma.shopVendor.findUnique({
      where: { id },
      include: {
        products: {
          where: { active: true, inStock: true },
          orderBy: [{ isPopular: 'desc' }, { rating: 'desc' }],
        },
      },
    });

    if (!vendor) {
      return res.status(404).json({ error: 'Shop vendor not found' });
    }
    return res.status(200).json(vendor);
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function getShopCategories(_req: Request, res: Response) {
  try {
    const rows: Array<{ category: string }> = await prisma.shopProduct.findMany({
      where: { active: true, inStock: true, vendor: { active: true } },
      select: { category: true },
      distinct: ['category'],
    });

    const dynamic: string[] = rows.map((r: { category: string }) => r.category).filter(Boolean);
    const coreSet = new Set(CORE_CATEGORIES.map((c: string) => c.toLowerCase()));
    const extra = dynamic.filter(
      (cat: string) =>
        !coreSet.has(cat.toLowerCase()) &&
        cat.toLowerCase() !== 'all' &&
        cat.toLowerCase() !== 'more',
    );
    const merged = Array.from(new Set(['All', ...CORE_CATEGORIES, ...extra, 'More']));
    return res.status(200).json(merged);
  } catch (error: any) {
    if (isMissingSchemaError(error)) {
      return res.status(200).json(DEFAULT_CATEGORIES);
    }
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function getShopProducts(req: Request, res: Response) {
  try {
    const { category, search, vendorId, popular, lat, lng } = req.query;

    const filters: any = {
      active: true,
      inStock: true,
      vendor: { active: true },
    };

    if (vendorId) {
      filters.vendorId = String(vendorId);
    }

    if (popular === 'true') {
      filters.isPopular = true;
    }

    if (category && category !== 'All') {
      const cat = String(category).trim();
      if (cat === 'More') {
        filters.category = {
          notIn: CORE_CATEGORIES,
        };
      } else {
        filters.category = { equals: cat, mode: 'insensitive' };
      }
    }

    if (search) {
      const q = String(search).trim();
      filters.OR = [
        { name: { contains: q, mode: 'insensitive' } },
        { description: { contains: q, mode: 'insensitive' } },
        { brand: { contains: q, mode: 'insensitive' } },
        { category: { contains: q, mode: 'insensitive' } },
        { vendor: { name: { contains: q, mode: 'insensitive' } } },
      ];
    }

    let products: ShopProductWithVendor[] = await prisma.shopProduct.findMany({
      where: filters,
      include: {
        vendor: {
          select: {
            id: true,
            name: true,
            neighborhood: true,
            landmark: true,
            latitude: true,
            longitude: true,
            rating: true,
            deliveryTimeRange: true,
            deliveryFee: true,
          },
        },
      },
      orderBy: [{ isPopular: 'desc' }, { rating: 'desc' }, { createdAt: 'desc' }],
    });

    const userLat = lat !== undefined ? Number(lat) : NaN;
    const userLng = lng !== undefined ? Number(lng) : NaN;
    if (!Number.isNaN(userLat) && !Number.isNaN(userLng)) {
      products = products.sort((a: ShopProductWithVendor, b: ShopProductWithVendor) => {
        const popularDiff = Number(b.isPopular) - Number(a.isPopular);
        if (popularDiff !== 0) return popularDiff;
        const distDiff =
          haversineKm(userLat, userLng, a.vendor.latitude, a.vendor.longitude) -
          haversineKm(userLat, userLng, b.vendor.latitude, b.vendor.longitude);
        return distDiff;
      });
    }

    return res.status(200).json(products);
  } catch (error: any) {
    if (isMissingSchemaError(error)) {
      return res.status(503).json({
        error: 'Shopping catalog is not initialized yet. Run database migrations and seed.',
      });
    }
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function createShopVendor(req: AuthenticatedRequest, res: Response) {
  try {
    const {
      ownerUserId: requestedOwnerUserId,
      name,
      description,
      neighborhood,
      landmark,
      latitude = 9.09,
      longitude = 36.55,
      logoUrl = null,
      coverImage,
      deliveryTimeRange = '25-40 min',
      deliveryFee = 50.0,
    } = req.body;

    if (!name || !description || !neighborhood || !landmark || !coverImage) {
      return res.status(400).json({
        error: 'name, description, neighborhood, landmark, and coverImage are required',
      });
    }

    const ownerUserId = req.user?.role === 'OWNER'
      ? req.user.id
      : requestedOwnerUserId ? String(requestedOwnerUserId).trim() : null;

    if (ownerUserId) {
      const owner = await prisma.user.findFirst({
        where: { id: ownerUserId, role: 'OWNER' },
        select: { id: true },
      });
      if (!owner) {
        return res.status(400).json({ error: 'A valid vendor owner account is required' });
      }
      const linkedVendor = await prisma.shopVendor.findUnique({
        where: { ownerUserId },
        select: { id: true },
      });
      if (linkedVendor) {
        return res.status(409).json({ error: 'This owner account already has a linked store' });
      }
    }

    const vendor = await prisma.shopVendor.create({
      data: {
        ownerUserId,
        name: String(name).trim(),
        description: String(description).trim(),
        neighborhood: String(neighborhood).trim(),
        landmark: String(landmark).trim(),
        latitude: Number(latitude) || 9.09,
        longitude: Number(longitude) || 36.55,
        logoUrl: logoUrl ? String(logoUrl).trim() : null,
        coverImage: String(coverImage).trim(),
        deliveryTimeRange: String(deliveryTimeRange).trim(),
        deliveryFee: Number(deliveryFee) || 50.0,
      },
    });

    return res.status(201).json(vendor);
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function createShopProduct(req: AuthenticatedRequest, res: Response) {
  try {
    const {
      vendorId,
      name,
      description,
      brand = '',
      category,
      price,
      imageUrl,
      inStock = true,
      isPopular = false,
    } = req.body;

    if (!vendorId || !name || !description || !category || price === undefined || !imageUrl) {
      return res.status(400).json({
        error: 'vendorId, name, description, category, price, and imageUrl are required',
      });
    }

    const numericPrice = Number(price);
    if (!Number.isFinite(numericPrice) || numericPrice <= 0) {
      return res.status(400).json({ error: 'price must be a positive number' });
    }

    const vendor = await prisma.shopVendor.findUnique({ where: { id: String(vendorId) } });
    if (!vendor) {
      return res.status(404).json({ error: 'Shop vendor not found' });
    }
    if (req.user?.role === 'OWNER' && vendor.ownerUserId !== req.user.id) {
      return res.status(403).json({ error: 'You cannot manage another store' });
    }

    const product = await prisma.shopProduct.create({
      data: {
        vendorId: vendor.id,
        name: String(name).trim(),
        description: String(description).trim(),
        brand: String(brand).trim(),
        category: String(category).trim(),
        price: numericPrice,
        imageUrl: String(imageUrl).trim(),
        inStock: Boolean(inStock),
        isPopular: Boolean(isPopular),
      },
      include: {
        vendor: {
          select: {
            id: true,
            name: true,
            neighborhood: true,
            deliveryTimeRange: true,
            deliveryFee: true,
          },
        },
      },
    });

    return res.status(201).json(product);
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function updateShopProduct(req: AuthenticatedRequest, res: Response) {
  try {
    const { id } = req.params;
    const existing = await prisma.shopProduct.findUnique({
      where: { id },
      include: { vendor: { select: { ownerUserId: true } } },
    });
    if (!existing) {
      return res.status(404).json({ error: 'Product not found' });
    }
    if (req.user?.role === 'OWNER' && existing.vendor.ownerUserId !== req.user.id) {
      return res.status(403).json({ error: 'You cannot manage another store' });
    }

    const { name, description, brand, category, price, imageUrl, inStock, active, isPopular } = req.body;
    const updated = await prisma.shopProduct.update({
      where: { id },
      data: {
        ...(name !== undefined && { name: String(name).trim() }),
        ...(description !== undefined && { description: String(description).trim() }),
        ...(brand !== undefined && { brand: String(brand).trim() }),
        ...(category !== undefined && { category: String(category).trim() }),
        ...(price !== undefined && { price: Number(price) }),
        ...(imageUrl !== undefined && { imageUrl: String(imageUrl).trim() }),
        ...(inStock !== undefined && { inStock: Boolean(inStock) }),
        ...(active !== undefined && { active: Boolean(active) }),
        ...(isPopular !== undefined && { isPopular: Boolean(isPopular) }),
      },
    });

    return res.status(200).json(updated);
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function deleteShopProduct(req: AuthenticatedRequest, res: Response) {
  try {
    const { id } = req.params;
    const existing = await prisma.shopProduct.findUnique({
      where: { id },
      include: { vendor: { select: { ownerUserId: true } } },
    });
    if (!existing) {
      return res.status(404).json({ error: 'Product not found' });
    }
    if (req.user?.role === 'OWNER' && existing.vendor.ownerUserId !== req.user.id) {
      return res.status(403).json({ error: 'You cannot manage another store' });
    }

    await prisma.shopProduct.delete({ where: { id } });
    return res.status(200).json({ message: 'Product deleted successfully' });
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function linkShopVendorOwner(req: AuthenticatedRequest, res: Response) {
  try {
    const { id } = req.params;
    const rawOwnerUserId = req.body?.ownerUserId;
    const ownerUserId = rawOwnerUserId ? String(rawOwnerUserId).trim() : null;

    if (ownerUserId) {
      const owner = await prisma.user.findFirst({
        where: { id: ownerUserId, role: 'OWNER' },
        select: { id: true },
      });
      if (!owner) {
        return res.status(400).json({ error: 'A valid vendor owner account is required' });
      }
      const linkedVendor = await prisma.shopVendor.findUnique({
        where: { ownerUserId },
        select: { id: true },
      });
      if (linkedVendor && linkedVendor.id !== id) {
        return res.status(409).json({ error: 'This owner account already has a linked store' });
      }
    }

    const vendor = await prisma.shopVendor.update({
      where: { id },
      data: { ownerUserId },
      select: { id: true, name: true, ownerUserId: true },
    });
    return res.status(200).json(vendor);
  } catch (error: any) {
    if (error?.code === 'P2025') {
      return res.status(404).json({ error: 'Shop vendor not found' });
    }
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function createShopVendorOwnerAccount(req: AuthenticatedRequest, res: Response) {
  try {
    const { id } = req.params;
    const { name, email, phone, password } = req.body || {};
    const normalizedEmail = typeof email === 'string' ? email.trim().toLowerCase() : '';

    if (
      typeof name !== 'string' || !name.trim() || !normalizedEmail ||
      typeof phone !== 'string' || !phone.trim() || !password
    ) {
      return res.status(400).json({ error: 'Name, email, phone, and password are required' });
    }
    if (String(password).length < 8) {
      return res.status(400).json({ error: 'Password must be at least 8 characters' });
    }

    const hashedPassword = await bcrypt.hash(String(password), 10);
    const result = await prisma.$transaction(async (tx) => {
      const vendor = await tx.shopVendor.findUnique({
        where: { id },
        select: { id: true, name: true, ownerUserId: true },
      });
      if (!vendor) return { error: 'Shop vendor not found', status: 404 as const };
      if (vendor.ownerUserId) return { error: 'This store already has an owner account', status: 409 as const };

      const user = await tx.user.create({
        data: {
          name: String(name).trim(),
          email: normalizedEmail,
          phone: String(phone).trim(),
          password: hashedPassword,
          role: 'OWNER',
        },
        select: { id: true, name: true, email: true, phone: true, role: true },
      });
      const linkedVendor = await tx.shopVendor.update({
        where: { id },
        data: { ownerUserId: user.id },
        select: { id: true, name: true, ownerUserId: true },
      });
      return { vendor: linkedVendor, owner: user };
    });

    if ('error' in result) return res.status(result.status ?? 409).json({ error: result.error });
    return res.status(201).json(result);
  } catch (error: any) {
    if (error?.code === 'P2002') {
      return res.status(409).json({ error: 'An account with this email is already registered' });
    }
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}
