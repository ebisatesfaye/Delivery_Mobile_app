"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.getRestaurants = getRestaurants;
exports.getRestaurantById = getRestaurantById;
const client_1 = require("@prisma/client");
const prisma = new client_1.PrismaClient();
async function getRestaurants(req, res) {
    try {
        const { neighborhood, search } = req.query;
        const filters = { active: true };
        if (neighborhood && neighborhood !== 'All') {
            filters.neighborhood = {
                equals: neighborhood,
                mode: 'insensitive'
            };
        }
        if (search) {
            filters.OR = [
                { name: { contains: search, mode: 'insensitive' } },
                { description: { contains: search, mode: 'insensitive' } }
            ];
        }
        const restaurants = await prisma.restaurant.findMany({
            where: filters,
            orderBy: { rating: 'desc' }
        });
        return res.status(200).json(restaurants);
    }
    catch (error) {
        return res.status(500).json({ error: error.message || 'Server error' });
    }
}
async function getRestaurantById(req, res) {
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
    }
    catch (error) {
        return res.status(500).json({ error: error.message || 'Server error' });
    }
}
