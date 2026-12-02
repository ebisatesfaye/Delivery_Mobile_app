import { Request, Response } from 'express';
import { prisma } from '../utils/prisma';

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

function isMissingColumnError(error: any): boolean {
  return error?.code === 'P2022';
}

export async function getRestaurants(req: Request, res: Response) {
  try {
    const { neighborhood, search, lat, lng } = req.query;

    const filters: any = { active: true };

    if (neighborhood && neighborhood !== 'All') {
      filters.neighborhood = {
        equals: neighborhood as string,
        mode: 'insensitive',
      };
    }

    if (search) {
      const q = String(search).trim();
      filters.OR = [
        { name: { contains: q, mode: 'insensitive' } },
        { description: { contains: q, mode: 'insensitive' } },
        { neighborhood: { contains: q, mode: 'insensitive' } },
        {
          menuItems: {
            some: {
              active: true,
              OR: [
                { name: { contains: q, mode: 'insensitive' } },
                { description: { contains: q, mode: 'insensitive' } },
                { category: { contains: q, mode: 'insensitive' } },
              ],
            },
          },
        },
      ];
    }

    let restaurants: any[];
    try {
      restaurants = await prisma.restaurant.findMany({
        where: filters,
        orderBy: { rating: 'desc' },
      });
    } catch (err: any) {
      if (!isMissingColumnError(err)) throw err;
      restaurants = await prisma.restaurant.findMany({
        where: filters,
        select: {
          id: true,
          name: true,
          description: true,
          neighborhood: true,
          landmark: true,
          latitude: true,
          longitude: true,
          coverImage: true,
          active: true,
          rating: true,
          deliveryTimeRange: true,
          deliveryFee: true,
          createdAt: true,
          updatedAt: true,
        },
        orderBy: { rating: 'desc' },
      });
    }

    const userLat = lat !== undefined ? Number(lat) : NaN;
    const userLng = lng !== undefined ? Number(lng) : NaN;

    if (!Number.isNaN(userLat) && !Number.isNaN(userLng)) {
      restaurants = restaurants.sort(
        (a: { latitude: number; longitude: number }, b: { latitude: number; longitude: number }) =>
          haversineKm(userLat, userLng, a.latitude, a.longitude) -
          haversineKm(userLat, userLng, b.latitude, b.longitude),
      );
    }

    return res.status(200).json(restaurants);
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function getRestaurantById(req: Request, res: Response) {
  try {
    const { id } = req.params;
    const { category, search } = req.query;

    const menuItemWhere: any = { active: true };
    if (search) {
      const q = String(search).trim();
      menuItemWhere.OR = [
        { name: { contains: q, mode: 'insensitive' } },
        { description: { contains: q, mode: 'insensitive' } },
        { category: { contains: q, mode: 'insensitive' } },
      ];
    }

    if (category && category !== 'All Items' && category !== 'All') {
      const cat = String(category).trim();
      if (cat === 'Drinks') {
        menuItemWhere.category = { equals: 'Drinks', mode: 'insensitive' };
      } else if (cat === 'Foods') {
        menuItemWhere.category = { not: 'Drinks' };
      } else if (cat === 'Specials') {
        menuItemWhere.isSpecial = true;
      } else {
        menuItemWhere.category = { equals: cat, mode: 'insensitive' };
      }
    }

    let restaurant: any;
    try {
      restaurant = await prisma.restaurant.findUnique({
        where: { id },
        include: {
          menuItems: {
            where: menuItemWhere,
            include: {
              variants: true,
              addons: true,
            },
            orderBy: { createdAt: 'asc' },
          },
        },
      });
    } catch (err: any) {
      if (!isMissingColumnError(err)) throw err;
      delete menuItemWhere.isSpecial;
      restaurant = await prisma.restaurant.findUnique({
        where: { id },
        select: {
          id: true,
          name: true,
          description: true,
          neighborhood: true,
          landmark: true,
          latitude: true,
          longitude: true,
          coverImage: true,
          active: true,
          rating: true,
          deliveryTimeRange: true,
          deliveryFee: true,
          createdAt: true,
          updatedAt: true,
          menuItems: {
            where: menuItemWhere,
            select: {
              id: true,
              restaurantId: true,
              name: true,
              description: true,
              price: true,
              imageUrl: true,
              category: true,
              active: true,
              variants: true,
              addons: true,
            },
          },
        },
      });
    }

    if (!restaurant) {
      return res.status(404).json({ error: 'Restaurant not found' });
    }

    return res.status(200).json(restaurant);
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}
