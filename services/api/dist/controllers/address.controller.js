"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.getAddresses = getAddresses;
exports.createAddress = createAddress;
exports.deleteAddress = deleteAddress;
const client_1 = require("@prisma/client");
const prisma = new client_1.PrismaClient();
async function getAddresses(req, res) {
    try {
        if (!req.user) {
            return res.status(401).json({ error: 'Unauthorized' });
        }
        const addresses = await prisma.address.findMany({
            where: { userId: req.user.id },
            orderBy: { isDefault: 'desc' }
        });
        return res.status(200).json(addresses);
    }
    catch (error) {
        return res.status(500).json({ error: error.message || 'Server error' });
    }
}
async function createAddress(req, res) {
    try {
        if (!req.user) {
            return res.status(401).json({ error: 'Unauthorized' });
        }
        const { neighborhood, landmark, latitude, longitude, isDefault } = req.body;
        if (!neighborhood || !landmark) {
            return res.status(400).json({ error: 'Neighborhood and landmark are required' });
        }
        if (isDefault) {
            // Set all other addresses for this user to isDefault = false
            await prisma.address.updateMany({
                where: { userId: req.user.id },
                data: { isDefault: false }
            });
        }
        const address = await prisma.address.create({
            data: {
                userId: req.user.id,
                neighborhood,
                landmark,
                latitude: latitude || 9.0122, // default Addis Ababa center lat
                longitude: longitude || 38.7569, // default Addis Ababa center lng
                isDefault: isDefault || false
            }
        });
        return res.status(201).json(address);
    }
    catch (error) {
        return res.status(500).json({ error: error.message || 'Server error' });
    }
}
async function deleteAddress(req, res) {
    try {
        if (!req.user) {
            return res.status(401).json({ error: 'Unauthorized' });
        }
        const { id } = req.params;
        const address = await prisma.address.findFirst({
            where: { id, userId: req.user.id }
        });
        if (!address) {
            return res.status(404).json({ error: 'Address not found' });
        }
        await prisma.address.delete({
            where: { id }
        });
        return res.status(200).json({ message: 'Address deleted successfully' });
    }
    catch (error) {
        return res.status(500).json({ error: error.message || 'Server error' });
    }
}
