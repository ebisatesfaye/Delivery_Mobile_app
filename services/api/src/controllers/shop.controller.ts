import { Request, Response } from 'express';
import { prisma } from '../utils/prisma';

const CORE_CATEGORIES = ['Electronics', 'Fashion', 'Home & Kitchen', 'Beauty'];
const DEFAULT_CATEGORIES = ['All', ...CORE_CATEGORIES, 'More'];

function haversineKm(lat1: number, lon1: number, lat2: number, lon2: number): number {
  const toRad = (deg: number) => (deg * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a = Math.sin(dLat / 2) ** 2 + Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;
  return 6371 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

function isMissingSchemaError(error: any) {
  return error?.code === 'P2021' || error?.code === 'P2022';
}

function serializeVendor(vendor: any) {
  const { user, ...record } = vendor;
  const publicRecord = { ...record };
  delete publicRecord.licenseFilePath;
  delete publicRecord.licenseFileName;
  delete publicRecord.licenseMimeType;
  return { ...publicRecord, name: user?.name || 'Vendor' };
}

function coordinateBounds(latitude: number, longitude: number, radiusKm: number) {
  const latitudeDelta = radiusKm / 111;
  const longitudeDelta = radiusKm / (111 * Math.max(0.2, Math.cos(latitude * Math.PI / 180)));
  return {
    latitude: { gte: Math.max(-90, latitude - latitudeDelta), lte: Math.min(90, latitude + latitudeDelta) },
    longitude: { gte: Math.max(-180, longitude - longitudeDelta), lte: Math.min(180, longitude + longitudeDelta) },
  };
}

export async function getVendors(req: Request, res: Response) {
  try {
    const latitude = req.query.lat === undefined ? NaN : Number(req.query.lat);
    const longitude = req.query.lng === undefined ? NaN : Number(req.query.lng);
    const radiusKm = Math.max(1, Math.min(Number(req.query.radiusKm) || 50, 250));
    const where: any = { active: true };
    if (req.query.businessType) where.businessType = String(req.query.businessType).toUpperCase();
    if (req.query.neighborhood && req.query.neighborhood !== 'All') where.neighborhood = { equals: String(req.query.neighborhood), mode: 'insensitive' };
    if (!Number.isNaN(latitude) && !Number.isNaN(longitude)) Object.assign(where, coordinateBounds(latitude, longitude, radiusKm));
    if (req.query.search) {
      const q = String(req.query.search).trim();
      where.OR = [
        { user: { name: { contains: q, mode: 'insensitive' } } },
        { description: { contains: q, mode: 'insensitive' } },
        { neighborhood: { contains: q, mode: 'insensitive' } },
      ];
    }
    const vendors = await prisma.vendor.findMany({ where, include: { user: { select: { name: true } } }, take: 200 });
    const sorted = !Number.isNaN(latitude) && !Number.isNaN(longitude)
      ? vendors.sort((a, b) => haversineKm(latitude, longitude, a.latitude!, a.longitude!) - haversineKm(latitude, longitude, b.latitude!, b.longitude!))
      : vendors.sort((a, b) => b.rating - a.rating);
    return res.status(200).json(sorted.map((vendor) => ({
      ...serializeVendor(vendor),
      ...(!Number.isNaN(latitude) && !Number.isNaN(longitude) && vendor.latitude !== null && vendor.longitude !== null
        ? { distanceKm: haversineKm(latitude, longitude, vendor.latitude, vendor.longitude) }
        : {}),
    })));
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function getVendorById(req: Request, res: Response) {
  try {
    const vendor = await prisma.vendor.findUnique({
      where: { id: req.params.id },
      include: { user: { select: { name: true } }, products: { where: { active: true, inStock: true }, include: { variants: true, addons: true }, orderBy: { createdAt: 'desc' } } },
    });
    if (!vendor || !vendor.active) return res.status(404).json({ error: 'Vendor not found' });
    return res.status(200).json(serializeVendor(vendor));
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function getProducts(req: Request, res: Response) {
  try {
    const latitude = req.query.lat === undefined ? NaN : Number(req.query.lat);
    const longitude = req.query.lng === undefined ? NaN : Number(req.query.lng);
    const radiusKm = Math.max(1, Math.min(Number(req.query.radiusKm) || 50, 250));
    const vendorFilter: any = { active: true };
    if (req.query.businessType) vendorFilter.businessType = String(req.query.businessType).toUpperCase();
    if (!Number.isNaN(latitude) && !Number.isNaN(longitude)) Object.assign(vendorFilter, coordinateBounds(latitude, longitude, radiusKm));
    const where: any = { active: true, inStock: true, vendor: vendorFilter };
    if (req.query.vendorId) where.vendorId = String(req.query.vendorId);
    if (req.query.category && req.query.category !== 'All') where.category = { equals: String(req.query.category), mode: 'insensitive' };
    if (req.query.search) {
      const q = String(req.query.search).trim();
      where.OR = [
        { name: { contains: q, mode: 'insensitive' } },
        { description: { contains: q, mode: 'insensitive' } },
        { brand: { contains: q, mode: 'insensitive' } },
        { category: { contains: q, mode: 'insensitive' } },
        { vendor: { user: { name: { contains: q, mode: 'insensitive' } } } },
      ];
    }
    const products = await prisma.product.findMany({
      where, include: { vendor: { include: { user: { select: { name: true } } } } }, take: 500,
      orderBy: [{ isPopular: 'desc' }, { rating: 'desc' }, { createdAt: 'desc' }],
    });
    const sorted = !Number.isNaN(latitude) && !Number.isNaN(longitude)
      ? products.sort((a, b) => haversineKm(latitude, longitude, a.vendor.latitude!, a.vendor.longitude!) - haversineKm(latitude, longitude, b.vendor.latitude!, b.vendor.longitude!))
      : products;
    return res.status(200).json(sorted.map((product) => ({
      ...product,
      vendor: serializeVendor(product.vendor),
      ...(!Number.isNaN(latitude) && !Number.isNaN(longitude) && product.vendor.latitude !== null && product.vendor.longitude !== null
        ? { distanceKm: haversineKm(latitude, longitude, product.vendor.latitude, product.vendor.longitude) }
        : {}),
    })));
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function getShopVendors(req: Request, res: Response) {
  try {
    const { neighborhood, search, lat, lng } = req.query;
    const where: any = { active: true, businessType: { not: 'RESTAURANT' } };
    const userLat = lat !== undefined ? Number(lat) : NaN;
    const userLng = lng !== undefined ? Number(lng) : NaN;
    if (!Number.isNaN(userLat) && !Number.isNaN(userLng)) Object.assign(where, coordinateBounds(userLat, userLng, 50));
    if (neighborhood && neighborhood !== 'All') where.neighborhood = { equals: String(neighborhood), mode: 'insensitive' };
    if (search) {
      const q = String(search).trim();
      where.OR = [
        { user: { name: { contains: q, mode: 'insensitive' } } },
        { description: { contains: q, mode: 'insensitive' } },
        { neighborhood: { contains: q, mode: 'insensitive' } },
      ];
    }
    const vendors = await prisma.vendor.findMany({ where, include: { user: { select: { name: true } } }, orderBy: { rating: 'desc' } });
    const sorted = !Number.isNaN(userLat) && !Number.isNaN(userLng)
      ? vendors.sort((a, b) => {
          if (a.latitude === null || a.longitude === null) return 1;
          if (b.latitude === null || b.longitude === null) return -1;
          return haversineKm(userLat, userLng, a.latitude, a.longitude) - haversineKm(userLat, userLng, b.latitude, b.longitude);
        })
      : vendors;
    return res.status(200).json(sorted.map(serializeVendor));
  } catch (error: any) {
    if (isMissingSchemaError(error)) return res.status(200).json([]);
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function getShopVendorById(req: Request, res: Response) {
  try {
    const vendor = await prisma.vendor.findFirst({
      where: { id: req.params.id, businessType: { not: 'RESTAURANT' } },
      include: {
        user: { select: { name: true } },
        products: { where: { active: true, inStock: true }, orderBy: [{ isPopular: 'desc' }, { rating: 'desc' }] },
      },
    });
    if (!vendor) return res.status(404).json({ error: 'Shop vendor not found' });
    return res.status(200).json(serializeVendor(vendor));
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function getShopCategories(_req: Request, res: Response) {
  try {
    const rows = await prisma.product.findMany({
      where: { active: true, inStock: true, vendor: { active: true, businessType: { not: 'RESTAURANT' } } },
      select: { category: true }, distinct: ['category'],
    });
    const coreSet = new Set(CORE_CATEGORIES.map((category) => category.toLowerCase()));
    const extra = rows.map((row) => row.category).filter((category) => category && !coreSet.has(category.toLowerCase()) && !['all', 'more'].includes(category.toLowerCase()));
    return res.status(200).json(Array.from(new Set(['All', ...CORE_CATEGORIES, ...extra, 'More'])));
  } catch (error: any) {
    if (isMissingSchemaError(error)) return res.status(200).json(DEFAULT_CATEGORIES);
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function getShopProducts(req: Request, res: Response) {
  try {
    const { category, search, vendorId, popular, lat, lng } = req.query;
    const vendorFilter: any = { active: true, businessType: { not: 'RESTAURANT' } };
    const userLat = lat !== undefined ? Number(lat) : NaN;
    const userLng = lng !== undefined ? Number(lng) : NaN;
    if (!Number.isNaN(userLat) && !Number.isNaN(userLng)) Object.assign(vendorFilter, coordinateBounds(userLat, userLng, 50));
    const where: any = { active: true, inStock: true, vendor: vendorFilter };
    if (vendorId) where.vendorId = String(vendorId);
    if (popular === 'true') where.isPopular = true;
    if (category && category !== 'All') {
      const cat = String(category).trim();
      where.category = cat === 'More' ? { notIn: CORE_CATEGORIES } : { equals: cat, mode: 'insensitive' };
    }
    if (search) {
      const q = String(search).trim();
      where.OR = [
        { name: { contains: q, mode: 'insensitive' } },
        { description: { contains: q, mode: 'insensitive' } },
        { brand: { contains: q, mode: 'insensitive' } },
        { category: { contains: q, mode: 'insensitive' } },
        { vendor: { user: { name: { contains: q, mode: 'insensitive' } } } },
      ];
    }
    const products = await prisma.product.findMany({
      where,
      include: { vendor: { include: { user: { select: { name: true } } } } },
      orderBy: [{ isPopular: 'desc' }, { rating: 'desc' }, { createdAt: 'desc' }],
      take: 500,
    });
    const sorted = !Number.isNaN(userLat) && !Number.isNaN(userLng)
      ? products.sort((a, b) => {
          const aVendor = a.vendor;
          const bVendor = b.vendor;
          const aDistance = aVendor.latitude === null || aVendor.longitude === null ? Number.POSITIVE_INFINITY : haversineKm(userLat, userLng, aVendor.latitude, aVendor.longitude);
          const bDistance = bVendor.latitude === null || bVendor.longitude === null ? Number.POSITIVE_INFINITY : haversineKm(userLat, userLng, bVendor.latitude, bVendor.longitude);
          return Number(b.isPopular) - Number(a.isPopular) || aDistance - bDistance;
        })
      : products;
    return res.status(200).json(sorted.map((product) => ({ ...product, vendor: serializeVendor(product.vendor) })));
  } catch (error: any) {
    if (isMissingSchemaError(error)) return res.status(503).json({ error: 'Shopping catalog is not initialized yet. Run database migrations and seed.' });
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}
