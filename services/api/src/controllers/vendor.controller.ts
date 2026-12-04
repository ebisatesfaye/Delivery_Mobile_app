import { Response } from 'express';
import { prisma } from '../utils/prisma';
import { AuthenticatedRequest } from '../middleware/auth.middleware';

const BUSINESS_TIME_ZONE = 'Africa/Addis_Ababa';
const BUSINESS_UTC_OFFSET_HOURS = 3;

function addisAbabaDayRange(now = new Date()) {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: BUSINESS_TIME_ZONE,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).formatToParts(now);
  const values = Object.fromEntries(parts.map((part) => [part.type, part.value]));
  const start = Date.UTC(
    Number(values.year),
    Number(values.month) - 1,
    Number(values.day),
  ) - BUSINESS_UTC_OFFSET_HOURS * 60 * 60 * 1000;

  return {
    gte: new Date(start),
    lt: new Date(start + 24 * 60 * 60 * 1000),
  };
}

async function getOwnedVendor(req: AuthenticatedRequest, res: Response) {
  if (!req.user) {
    res.status(401).json({ error: 'Unauthorized' });
    return null;
  }

  if (req.user.role !== 'OWNER') {
    res.status(403).json({ error: 'Vendor owner access is required' });
    return null;
  }

  const vendor = await prisma.shopVendor.findUnique({
    where: { ownerUserId: req.user.id },
  });

  if (!vendor) {
    res.status(404).json({ error: 'No store is linked to this account' });
    return null;
  }

  return vendor;
}

function handleError(res: Response, error: any) {
  console.error('[VENDOR PORTAL]', error?.message || error);
  return res.status(500).json({ error: 'Unable to load vendor data' });
}

export async function getDashboard(req: AuthenticatedRequest, res: Response) {
  try {
    const vendor = await getOwnedVendor(req, res);
    if (!vendor) return;

    const todayRange = addisAbabaDayRange();
    const [totalProducts, totalOrders, todaysOrders, todaySalesOrders, recentOrders] =
      await Promise.all([
        prisma.shopProduct.count({ where: { vendorId: vendor.id } }),
        prisma.order.count({ where: { vendorId: vendor.id } }),
        prisma.order.count({
          where: { vendorId: vendor.id, createdAt: todayRange },
        }),
        prisma.order.findMany({
          where: {
            vendorId: vendor.id,
            createdAt: todayRange,
            status: { not: 'CANCELLED' },
          },
          select: { total: true, deliveryFee: true },
        }),
        prisma.order.findMany({
          where: { vendorId: vendor.id },
          orderBy: { createdAt: 'desc' },
          take: 3,
          select: {
            id: true,
            total: true,
            createdAt: true,
            customer: { select: { name: true } },
            _count: { select: { items: true } },
          },
        }),
      ]);

    return res.status(200).json({
      vendor: {
        id: vendor.id,
        name: vendor.name,
        description: vendor.description,
        neighborhood: vendor.neighborhood,
        landmark: vendor.landmark,
        logoUrl: vendor.logoUrl,
        coverImage: vendor.coverImage,
      },
      stats: {
        totalProducts,
        totalOrders,
        todaysOrders,
        todaysSales: todaySalesOrders.reduce(
          (sales, order) => sales + Math.max(0, order.total - order.deliveryFee),
          0,
        ),
      },
      recentOrders: recentOrders.map((order) => ({
        id: order.id,
        total: order.total,
        createdAt: order.createdAt,
        customerName: order.customer.name,
        itemCount: order._count.items,
      })),
    });
  } catch (error: any) {
    return handleError(res, error);
  }
}

export async function getProducts(req: AuthenticatedRequest, res: Response) {
  try {
    const vendor = await getOwnedVendor(req, res);
    if (!vendor) return;

    const products = await prisma.shopProduct.findMany({
      where: { vendorId: vendor.id },
      orderBy: { createdAt: 'desc' },
    });
    return res.status(200).json(products);
  } catch (error: any) {
    return handleError(res, error);
  }
}

export async function createProduct(req: AuthenticatedRequest, res: Response) {
  try {
    const vendor = await getOwnedVendor(req, res);
    if (!vendor) return;

    const {
      name,
      description,
      brand = '',
      category,
      price,
      imageUrl,
      inStock = true,
    } = req.body || {};
    const numericPrice = Number(price);

    if (
      typeof name !== 'string' || !name.trim() ||
      typeof description !== 'string' || !description.trim() ||
      typeof category !== 'string' || !category.trim() ||
      typeof imageUrl !== 'string' || !imageUrl.trim()
    ) {
      return res.status(400).json({
        error: 'Name, description, category, and image URL are required',
      });
    }
    if (!Number.isFinite(numericPrice) || numericPrice <= 0) {
      return res.status(400).json({ error: 'Price must be a positive number' });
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
      },
    });

    return res.status(201).json(product);
  } catch (error: any) {
    return handleError(res, error);
  }
}

export async function getOrders(req: AuthenticatedRequest, res: Response) {
  try {
    const vendor = await getOwnedVendor(req, res);
    if (!vendor) return;

    const orders = await prisma.order.findMany({
      where: { vendorId: vendor.id },
      orderBy: { createdAt: 'desc' },
      select: {
        id: true,
        total: true,
        createdAt: true,
        customer: { select: { name: true } },
        items: {
          select: { id: true, name: true, quantity: true, price: true },
        },
      },
    });
    return res.status(200).json(orders.map((order) => ({
      id: order.id,
      total: order.total,
      createdAt: order.createdAt,
      customerName: order.customer.name,
      items: order.items,
    })));
  } catch (error: any) {
    return handleError(res, error);
  }
}

export async function getOrderById(req: AuthenticatedRequest, res: Response) {
  try {
    const vendor = await getOwnedVendor(req, res);
    if (!vendor) return;

    const order = await prisma.order.findFirst({
      where: { id: req.params.id, vendorId: vendor.id },
      select: {
        id: true,
        total: true,
        deliveryFee: true,
        createdAt: true,
        customer: { select: { name: true } },
        items: {
          select: {
            id: true,
            name: true,
            quantity: true,
            price: true,
            variantName: true,
          },
        },
      },
    });

    if (!order) return res.status(404).json({ error: 'Order not found' });
    const { customer, ...orderDetails } = order;
    return res.status(200).json({ ...orderDetails, customerName: customer.name });
  } catch (error: any) {
    return handleError(res, error);
  }
}
