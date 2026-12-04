import { Response } from 'express';
import { Prisma } from '@prisma/client';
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
    Number(values.year), Number(values.month) - 1, Number(values.day),
  ) - BUSINESS_UTC_OFFSET_HOURS * 60 * 60 * 1000;
  return { gte: new Date(start), lt: new Date(start + 24 * 60 * 60 * 1000) };
}

async function getOwnedVendor(req: AuthenticatedRequest, res: Response) {
  if (!req.user) {
    res.status(401).json({ error: 'Unauthorized' });
    return null;
  }
  if (req.user.role !== 'VENDOR') {
    res.status(403).json({ error: 'Vendor account access is required' });
    return null;
  }

  const vendor = await prisma.vendor.findUnique({ where: { userId: req.user.id } });
  if (!vendor) {
    res.status(404).json({ error: 'No vendor profile is linked to this account' });
    return null;
  }
  return vendor;
}

function handleError(res: Response, error: any) {
  console.error('[VENDOR PORTAL]', error?.message || error);
  return res.status(500).json({ error: 'Unable to load vendor data' });
}

function profileResponse(vendor: any, name: string) {
  return {
    id: vendor.id,
    name,
    businessType: vendor.businessType,
    description: vendor.description,
    neighborhood: vendor.neighborhood,
    landmark: vendor.landmark,
    latitude: vendor.latitude,
    longitude: vendor.longitude,
    logoUrl: vendor.logoUrl,
    coverImage: vendor.coverImage,
    licenseFileName: vendor.licenseFileName,
    deliveryTimeRange: vendor.deliveryTimeRange,
    deliveryFee: vendor.deliveryFee,
    active: vendor.active,
  };
}

export async function getDashboard(req: AuthenticatedRequest, res: Response) {
  try {
    const vendor = await getOwnedVendor(req, res);
    if (!vendor) return;

    const todayRange = addisAbabaDayRange();
    const [totalProducts, totalOrders, todaysOrders, todaySalesOrders, recentOrders] = await Promise.all([
      prisma.product.count({ where: { vendorId: vendor.id } }),
      prisma.order.count({ where: { vendorId: vendor.id } }),
      prisma.order.count({ where: { vendorId: vendor.id, createdAt: todayRange } }),
      prisma.order.findMany({
        where: { vendorId: vendor.id, createdAt: todayRange, status: { not: 'CANCELLED' } },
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

    const user = await prisma.user.findUnique({ where: { id: vendor.userId }, select: { name: true } });
    return res.status(200).json({
      vendor: profileResponse(vendor, user?.name || 'Vendor'),
      stats: {
        totalProducts,
        totalOrders,
        todaysOrders,
        todaysSales: todaySalesOrders.reduce((sales, order) => sales + Math.max(0, order.total - order.deliveryFee), 0),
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

export async function getProfile(req: AuthenticatedRequest, res: Response) {
  try {
    const vendor = await getOwnedVendor(req, res);
    if (!vendor) return;
    const user = await prisma.user.findUnique({ where: { id: vendor.userId }, select: { name: true } });
    return res.status(200).json(profileResponse(vendor, user?.name || 'Vendor'));
  } catch (error: any) {
    return handleError(res, error);
  }
}

export async function updateProfile(req: AuthenticatedRequest, res: Response) {
  try {
    const vendor = await getOwnedVendor(req, res);
    if (!vendor) return;
    const body = req.body || {};
    const name = typeof body.name === 'string' ? body.name.trim() : undefined;
    if (name !== undefined && !name) return res.status(400).json({ error: 'Organization name is required' });
    const businessType = body.businessType === undefined ? undefined : String(body.businessType).trim().toUpperCase();
    if (businessType !== undefined && !['RESTAURANT', 'HOTEL', 'SHOP', 'SERVICE', 'OTHER'].includes(businessType)) {
      return res.status(400).json({ error: 'Choose a supported organization type' });
    }

    const latitude = body.latitude === undefined ? vendor.latitude : body.latitude === null ? null : Number(body.latitude);
    const longitude = body.longitude === undefined ? vendor.longitude : body.longitude === null ? null : Number(body.longitude);
    const hasLocation = latitude !== null && longitude !== null;
    if ((latitude === null) !== (longitude === null)) {
      return res.status(400).json({ error: 'Select both map coordinates or clear the location' });
    }
    if (hasLocation && (!Number.isFinite(latitude) || latitude < -90 || latitude > 90 || !Number.isFinite(longitude) || longitude < -180 || longitude > 180)) {
      return res.status(400).json({ error: 'Map coordinates are invalid' });
    }
    const deliveryFee = body.deliveryFee === undefined ? undefined : Number(body.deliveryFee);
    if (deliveryFee !== undefined && (!Number.isFinite(deliveryFee) || deliveryFee < 0)) {
      return res.status(400).json({ error: 'Delivery fee must be zero or greater' });
    }

    const updated = await prisma.$transaction(async (tx) => {
      if (name !== undefined) await tx.user.update({ where: { id: vendor.userId }, data: { name } });
      return tx.vendor.update({
        where: { id: vendor.id },
        data: {
          ...(businessType !== undefined && { businessType }),
          ...(body.description !== undefined && { description: String(body.description).trim() }),
          ...(body.neighborhood !== undefined && { neighborhood: String(body.neighborhood).trim() || null }),
          ...(body.landmark !== undefined && { landmark: String(body.landmark).trim() || null }),
          ...(body.latitude !== undefined && { latitude }),
          ...(body.longitude !== undefined && { longitude }),
          ...(body.logoUrl !== undefined && { logoUrl: String(body.logoUrl).trim() || null }),
          ...(body.coverImage !== undefined && { coverImage: String(body.coverImage).trim() || null }),
          ...(body.deliveryTimeRange !== undefined && { deliveryTimeRange: String(body.deliveryTimeRange).trim() }),
          ...(deliveryFee !== undefined && { deliveryFee }),
        },
      });
    });
    return res.status(200).json(profileResponse(updated, name ?? (await prisma.user.findUnique({ where: { id: vendor.userId }, select: { name: true } }))?.name ?? 'Vendor'));
  } catch (error: any) {
    return handleError(res, error);
  }
}

export async function getProducts(req: AuthenticatedRequest, res: Response) {
  try {
    const vendor = await getOwnedVendor(req, res);
    if (!vendor) return;
    const products = await prisma.product.findMany({ where: { vendorId: vendor.id }, orderBy: { createdAt: 'desc' } });
    return res.status(200).json(products);
  } catch (error: any) {
    return handleError(res, error);
  }
}

function productInput(body: any, partial = false) {
  const data: Record<string, any> = {};
  const textFields = ['name', 'description', 'brand', 'category', 'imageUrl'];
  for (const field of textFields) {
    if (body[field] !== undefined) data[field] = String(body[field]).trim();
    if (!partial && !data[field] && field !== 'brand') throw new Error(`${field} is required`);
  }
  if (body.price !== undefined || !partial) {
    data.price = Number(body.price);
    if (!Number.isFinite(data.price) || data.price <= 0) throw new Error('Price must be a positive number');
  }
  for (const field of ['inStock', 'active', 'isPopular', 'isSpecial']) {
    if (body[field] !== undefined) data[field] = Boolean(body[field]);
  }
  return data;
}

export async function createProduct(req: AuthenticatedRequest, res: Response) {
  try {
    const vendor = await getOwnedVendor(req, res);
    if (!vendor) return;
    const product = await prisma.product.create({ data: { ...(productInput(req.body) as Prisma.ProductUncheckedCreateInput), vendorId: vendor.id, active: false } });
    return res.status(201).json(product);
  } catch (error: any) {
    if (error instanceof Error && error.message.endsWith('is required')) return res.status(400).json({ error: error.message });
    if (error instanceof Error && error.message.startsWith('Price')) return res.status(400).json({ error: error.message });
    return handleError(res, error);
  }
}

export async function updateProduct(req: AuthenticatedRequest, res: Response) {
  try {
    const vendor = await getOwnedVendor(req, res);
    if (!vendor) return;
    const existing = await prisma.product.findFirst({ where: { id: req.params.id, vendorId: vendor.id } });
    if (!existing) return res.status(404).json({ error: 'Product not found' });
    const updated = await prisma.product.update({ where: { id: existing.id }, data: productInput(req.body, true) });
    return res.status(200).json(updated);
  } catch (error: any) {
    if (error instanceof Error && error.message.startsWith('Price')) return res.status(400).json({ error: error.message });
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
        id: true, total: true, deliveryFee: true, status: true, createdAt: true,
        customer: { select: { name: true } },
        items: { select: { id: true, name: true, quantity: true, price: true } },
      },
    });
    return res.status(200).json(orders.map((order) => ({ ...order, customerName: order.customer.name, customer: undefined })));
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
        id: true, total: true, deliveryFee: true, status: true, paymentMethod: true, paymentStatus: true,
        neighborhood: true, landmark: true, latitude: true, longitude: true, createdAt: true,
        customer: { select: { name: true, phone: true } },
        items: { select: { id: true, name: true, quantity: true, price: true, variantName: true, addons: true } },
      },
    });
    if (!order) return res.status(404).json({ error: 'Order not found' });
    const { customer, ...details } = order;
    return res.status(200).json({ ...details, customerName: customer.name, customerPhone: customer.phone });
  } catch (error: any) {
    return handleError(res, error);
  }
}
