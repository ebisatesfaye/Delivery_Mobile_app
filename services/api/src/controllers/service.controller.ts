import { Request, Response } from 'express';
import { DeliveryService } from '@prisma/client';
import { prisma } from '../utils/prisma';
import { AuthenticatedRequest } from '../middleware/auth.middleware';

interface GeoPoint {
  latitude: number | null;
  longitude: number | null;
}

export const FALLBACK_SERVICES = [
  {
    id: 'svc-shopping-1',
    category: 'SHOPPING',
    name: 'Nekemte Supermart & Groceries',
    description: 'Fresh produce, household essentials, beverages, and daily groceries.',
    providerName: 'Yeroo Mart Partners',
    neighborhood: 'Bake Jama',
    landmark: 'Near Nekemte Main Square',
    latitude: 9.0894,
    longitude: 36.5512,
    coverImage: 'https://images.unsplash.com/photo-1542838132-92c53300491e?auto=format&fit=crop&q=80&w=600',
    rating: 4.8,
    estimatedTime: '25-40 min',
    baseFee: 45.0,
    active: true,
  },
  {
    id: 'svc-shopping-2',
    category: 'SHOPPING',
    name: 'Wollega Pharmacy & Care',
    description: 'Over-the-counter medicines, wellness products, and baby supplies.',
    providerName: 'Wollega Pharmacy',
    neighborhood: 'Darge',
    landmark: 'Opposite Nekemte Referral Hospital',
    latitude: 9.0872,
    longitude: 36.5441,
    coverImage: 'https://images.unsplash.com/photo-1587854692152-cbe660dbde88?auto=format&fit=crop&q=80&w=600',
    rating: 4.9,
    estimatedTime: '20-30 min',
    baseFee: 40.0,
    active: true,
  },
  {
    id: 'svc-package-1',
    category: 'PACKAGE',
    name: 'Express City Parcel Courier',
    description: 'Same-hour pickup and drop-off for documents, parcels, and boxes in Nekemte.',
    providerName: 'Yeroo Express Riders',
    neighborhood: 'Burka Jato',
    landmark: 'Central Dispatch Hub',
    latitude: 9.0912,
    longitude: 36.5540,
    coverImage: 'https://images.unsplash.com/photo-1566576912321-d58ddd7a6088?auto=format&fit=crop&q=80&w=600',
    rating: 4.9,
    estimatedTime: '15-25 min',
    baseFee: 50.0,
    active: true,
  },
  {
    id: 'svc-laundry-1',
    category: 'LAUNDRY',
    name: 'Clean & Press Nekemte Laundry',
    description: 'Doorstep laundry pickup, wash, fold, steam ironing, and dry cleaning.',
    providerName: 'Clean & Press Hub',
    neighborhood: 'Cheleleki',
    landmark: 'Behind Commercial Bank Branch',
    latitude: 9.0928,
    longitude: 36.5478,
    coverImage: 'https://images.unsplash.com/photo-1545173168-9f1947eebb7f?auto=format&fit=crop&q=80&w=600',
    rating: 4.7,
    estimatedTime: '30-45 min pickup',
    baseFee: 55.0,
    active: true,
  },
  {
    id: 'svc-others-1',
    category: 'OTHERS',
    name: 'Custom Errand & Material Delivery',
    description: 'Hardware, stationery, electronics accessories, or custom errands anywhere in Nekemte.',
    providerName: 'Yeroo Concierge',
    neighborhood: 'Kumsa Moroda',
    landmark: 'Near Wollega University Gate',
    latitude: 9.0840,
    longitude: 36.5585,
    coverImage: 'https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d?auto=format&fit=crop&q=80&w=600',
    rating: 4.6,
    estimatedTime: '25-45 min',
    baseFee: 60.0,
    active: true,
  },
];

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

function isMissingTableError(error: any): boolean {
  return error?.code === 'P2021';
}

export async function getDeliveryServices(req: Request, res: Response) {
  try {
    const { category, search, neighborhood, lat, lng } = req.query;

    const filters: any = { active: true };
    if (category && category !== 'ALL') {
      filters.category = String(category).toUpperCase();
    }
    if (neighborhood && neighborhood !== 'All') {
      filters.neighborhood = { equals: String(neighborhood), mode: 'insensitive' };
    }
    if (search) {
      const q = String(search).trim();
      filters.OR = [
        { name: { contains: q, mode: 'insensitive' } },
        { description: { contains: q, mode: 'insensitive' } },
        { providerName: { contains: q, mode: 'insensitive' } },
        { category: { contains: q, mode: 'insensitive' } },
      ];
    }

    let services: DeliveryService[] = await prisma.deliveryService.findMany({
      where: filters,
      orderBy: { rating: 'desc' },
    });

    const userLat = lat !== undefined ? Number(lat) : NaN;
    const userLng = lng !== undefined ? Number(lng) : NaN;
    if (!Number.isNaN(userLat) && !Number.isNaN(userLng)) {
      services = services.sort(
        (a: DeliveryService, b: DeliveryService) =>
          haversineKm(userLat, userLng, a.latitude, a.longitude) -
          haversineKm(userLat, userLng, b.latitude, b.longitude),
      );
    }

    return res.status(200).json(services);
  } catch (error: any) {
    if (isMissingTableError(error)) {
      const { category, search } = req.query;
      const filtered = FALLBACK_SERVICES.filter((svc: (typeof FALLBACK_SERVICES)[number]) => {
        if (category && category !== 'ALL' && svc.category !== String(category).toUpperCase()) {
          return false;
        }
        if (search) {
          const q = String(search).toLowerCase();
          return (
            svc.name.toLowerCase().includes(q) ||
            svc.description.toLowerCase().includes(q) ||
            svc.providerName.toLowerCase().includes(q)
          );
        }
        return true;
      });
      return res.status(200).json(filtered);
    }
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function createServiceRequest(req: AuthenticatedRequest, res: Response) {
  try {
    if (!req.user) {
      return res.status(401).json({ error: 'Unauthorized' });
    }

    const {
      category,
      title,
      details,
      pickupPoint,
      dropoffPoint,
      neighborhood,
      latitude,
      longitude,
    } = req.body;

    if (!category || !title || !details || !pickupPoint || !dropoffPoint || !neighborhood) {
      return res.status(400).json({ error: 'All delivery request details are required' });
    }

    const requestRecord = await prisma.serviceRequest.create({
      data: {
        customerId: req.user.id,
        category: String(category).toUpperCase(),
        title: String(title).trim(),
        details: String(details).trim(),
        pickupPoint: String(pickupPoint).trim(),
        dropoffPoint: String(dropoffPoint).trim(),
        neighborhood: String(neighborhood).trim(),
        latitude: Number(latitude) || 9.09,
        longitude: Number(longitude) || 36.55,
        status: 'PENDING',
        estimatedFee: 60.0,
      },
    });

    return res.status(201).json(requestRecord);
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function getMyServiceRequests(req: AuthenticatedRequest, res: Response) {
  try {
    if (!req.user) {
      return res.status(401).json({ error: 'Unauthorized' });
    }

    const requests = await prisma.serviceRequest.findMany({
      where: { customerId: req.user.id },
      orderBy: { createdAt: 'desc' },
    });

    return res.status(200).json(requests);
  } catch (error: any) {
    if (isMissingTableError(error)) {
      return res.status(200).json([]);
    }
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function unifiedSearch(req: Request, res: Response) {
  try {
    const q = String(req.query.q || '').trim();
    const lat = req.query.lat !== undefined ? Number(req.query.lat) : NaN;
    const lng = req.query.lng !== undefined ? Number(req.query.lng) : NaN;

    if (!q) return res.status(200).json({ restaurants: [], menuItems: [], services: [], shopProducts: [] });

    const productMatch = {
      active: true,
      inStock: true,
      OR: [
        { name: { contains: q, mode: 'insensitive' as const } },
        { description: { contains: q, mode: 'insensitive' as const } },
        { brand: { contains: q, mode: 'insensitive' as const } },
        { category: { contains: q, mode: 'insensitive' as const } },
      ],
    };
    const [restaurantsRaw, allProducts, servicesRaw] = await Promise.all([
      prisma.vendor.findMany({
        where: {
          active: true,
          businessType: 'RESTAURANT',
          OR: [
            { user: { name: { contains: q, mode: 'insensitive' } } },
            { description: { contains: q, mode: 'insensitive' } },
            { neighborhood: { contains: q, mode: 'insensitive' } },
            { products: { some: productMatch } },
          ],
        },
        include: { user: { select: { name: true } } },
        orderBy: { rating: 'desc' },
      }),
      prisma.product.findMany({
        where: { ...productMatch, vendor: { active: true } },
        include: { vendor: { include: { user: { select: { name: true } } } } },
        take: 40,
      }),
      prisma.deliveryService.findMany({
        where: {
          active: true,
          OR: [
            { name: { contains: q, mode: 'insensitive' } },
            { description: { contains: q, mode: 'insensitive' } },
            { providerName: { contains: q, mode: 'insensitive' } },
            { category: { contains: q, mode: 'insensitive' } },
          ],
        },
        orderBy: { rating: 'desc' },
      }).catch((err: any) => {
        if (isMissingTableError(err)) {
          const lower = q.toLowerCase();
          return FALLBACK_SERVICES.filter((service) => service.name.toLowerCase().includes(lower) || service.description.toLowerCase().includes(lower) || service.providerName.toLowerCase().includes(lower) || service.category.toLowerCase().includes(lower));
        }
        throw err;
      }),
    ]);

    const restaurantNameById = new Map(restaurantsRaw.map((vendor) => [vendor.id, vendor.user.name]));
    const menuItems = allProducts
      .filter((product) => product.vendor.businessType === 'RESTAURANT')
      .slice(0, 20)
      .map((product) => ({
        ...product,
        restaurantId: product.vendorId,
        restaurant: {
          id: product.vendor.id,
          name: product.vendor.user.name,
          neighborhood: product.vendor.neighborhood,
          deliveryTimeRange: product.vendor.deliveryTimeRange,
          latitude: product.vendor.latitude,
          longitude: product.vendor.longitude,
        },
      }));
    const shopProducts = allProducts
      .filter((product) => product.vendor.businessType !== 'RESTAURANT')
      .slice(0, 20)
      .map((product) => ({
        ...product,
        vendor: { ...product.vendor, name: product.vendor.user.name },
      }));
    let restaurants = restaurantsRaw.map((vendor) => ({ ...vendor, name: restaurantNameById.get(vendor.id) || 'Vendor' }));
    let services = servicesRaw;

    if (!Number.isNaN(lat) && !Number.isNaN(lng)) {
      const distance = (point: GeoPoint) => point.latitude === null || point.longitude === null ? Number.POSITIVE_INFINITY : haversineKm(lat, lng, point.latitude, point.longitude);
      restaurants = restaurants.sort((a: GeoPoint, b: GeoPoint) => distance(a) - distance(b));
      services = [...servicesRaw].sort((a: GeoPoint, b: GeoPoint) => distance(a) - distance(b));
    }

    return res.status(200).json({ restaurants, menuItems, services, shopProducts });
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}
