import { Request, Response } from 'express';
import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

export async function getRestaurants(req: Request, res: Response) {
  try {
    const { neighborhood, search } = req.query;

    const filters: any = { active: true };

    if (neighborhood && neighborhood !== 'All') {
      filters.neighborhood = {
        equals: neighborhood as string,
        mode: 'insensitive'
      };
    }

    if (search) {
      filters.OR = [
        { name: { contains: search as string, mode: 'insensitive' } },
        { description: { contains: search as string, mode: 'insensitive' } }
      ];
    }

    const restaurants = await prisma.restaurant.findMany({
      where: filters,
      orderBy: { rating: 'desc' }
    });

    return res.status(200).json(restaurants);
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function getRestaurantById(req: Request, res: Response) {
  try {
    const { id } = req.params;

    const restaurant = await prisma.restaurant.findUnique({
      where: { id },
      include: {
        menuItems: {
          where: { active: true },
          include: {
            variants: true,
            addons: true
          }
        }
      }
    });

    if (!restaurant) {
      return res.status(404).json({ error: 'Restaurant not found' });
    }

    return res.status(200).json(restaurant);
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}
