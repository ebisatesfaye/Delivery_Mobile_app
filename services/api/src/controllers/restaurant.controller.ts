import { Request, Response } from 'express';
import { prisma } from '../utils/prisma';

function haversineKm(lat1: number, lon1: number, lat2: number, lon2: number): number {
  const toRad = (deg: number) => (deg * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a = Math.sin(dLat / 2) ** 2 + Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;
  return 6371 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

function coordinateBounds(latitude: number, longitude: number, radiusKm = 50) {
  const latitudeDelta = radiusKm / 111;
  const longitudeDelta = radiusKm / (111 * Math.max(0.2, Math.cos(latitude * Math.PI / 180)));
  return {
    latitude: { gte: Math.max(-90, latitude - latitudeDelta), lte: Math.min(90, latitude + latitudeDelta) },
    longitude: { gte: Math.max(-180, longitude - longitudeDelta), lte: Math.min(180, longitude + longitudeDelta) },
  };
}

function restaurantShape(vendor: any) {
  const { user, ...record } = vendor;
  return { ...record, name: user?.name || 'Vendor' };
}

export async function getRestaurants(req: Request, res: Response) {
  try {
    const { neighborhood, search, lat, lng } = req.query;
    const where: any = { active: true, businessType: 'RESTAURANT' };
    const userLat = lat !== undefined ? Number(lat) : NaN;
    const userLng = lng !== undefined ? Number(lng) : NaN;
    if (!Number.isNaN(userLat) && !Number.isNaN(userLng)) Object.assign(where, coordinateBounds(userLat, userLng));
    if (neighborhood && neighborhood !== 'All') where.neighborhood = { equals: String(neighborhood), mode: 'insensitive' };
    if (search) {
      const q = String(search).trim();
      where.OR = [
        { user: { name: { contains: q, mode: 'insensitive' } } },
        { description: { contains: q, mode: 'insensitive' } },
        { neighborhood: { contains: q, mode: 'insensitive' } },
        { products: { some: { active: true, OR: [
          { name: { contains: q, mode: 'insensitive' } },
          { description: { contains: q, mode: 'insensitive' } },
          { category: { contains: q, mode: 'insensitive' } },
        ] } } },
      ];
    }
    const vendors = await prisma.vendor.findMany({ where, include: { user: { select: { name: true } } }, orderBy: { rating: 'desc' }, take: 200 });
    const sorted = !Number.isNaN(userLat) && !Number.isNaN(userLng)
      ? vendors.sort((a, b) => {
          const aDistance = a.latitude === null || a.longitude === null ? Number.POSITIVE_INFINITY : haversineKm(userLat, userLng, a.latitude, a.longitude);
          const bDistance = b.latitude === null || b.longitude === null ? Number.POSITIVE_INFINITY : haversineKm(userLat, userLng, b.latitude, b.longitude);
          return aDistance - bDistance;
        })
      : vendors;
    return res.status(200).json(sorted.map(restaurantShape));
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function getRestaurantById(req: Request, res: Response) {
  try {
    const { category, search } = req.query;
    const productWhere: any = { active: true };
    if (search) {
      const q = String(search).trim();
      productWhere.OR = [
        { name: { contains: q, mode: 'insensitive' } },
        { description: { contains: q, mode: 'insensitive' } },
        { category: { contains: q, mode: 'insensitive' } },
      ];
    }
    if (category && category !== 'All Items' && category !== 'All') {
      const cat = String(category).trim();
      if (cat === 'Drinks') productWhere.category = { equals: 'Drinks', mode: 'insensitive' };
      else if (cat === 'Foods') productWhere.category = { not: 'Drinks' };
      else if (cat === 'Specials') productWhere.isSpecial = true;
      else productWhere.category = { equals: cat, mode: 'insensitive' };
    }

    const vendor = await prisma.vendor.findFirst({
      where: { id: req.params.id, businessType: 'RESTAURANT' },
      include: {
        user: { select: { name: true } },
        products: {
          where: productWhere,
          include: { variants: true, addons: true },
          orderBy: { createdAt: 'asc' },
        },
      },
    });
    if (!vendor) return res.status(404).json({ error: 'Restaurant not found' });
    const record = restaurantShape(vendor);
    const { products, ...restaurant } = record;
    return res.status(200).json({
      ...restaurant,
      menuItems: products.map((product: any) => ({ ...product, restaurantId: vendor.id })),
    });
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}
