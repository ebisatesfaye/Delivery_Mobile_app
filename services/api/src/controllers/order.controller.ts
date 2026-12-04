import { Response } from 'express';
import { Prisma } from '@prisma/client';
import { prisma } from '../utils/prisma';
import { AuthenticatedRequest } from '../middleware/auth.middleware';
import { emitOrderUpdate } from '../utils/socket';
import { publishOrFallback, redisSubscriber, getRedisStatus } from '../utils/redis';

export async function setupRedisSubscription() {
  if (!getRedisStatus()) return;
  try {
    await redisSubscriber.subscribe('order_updates', (message: string) => {
      const { orderId, status, data } = JSON.parse(message);
      emitOrderUpdate(orderId, status, data);
    });
    console.log('Subscribed to Redis order_updates channel.');
  } catch (err) {
    console.error('Redis subscription failed:', err);
  }
}

function vendorName(vendor: any) {
  return vendor?.user?.name || 'Yeroo Partner';
}

function formatOrderRecord(order: any) {
  const vendor = order.vendor;
  return {
    ...order,
    restaurantId: order.vendorId || '',
    restaurantName: vendorName(vendor),
    restaurantCoverImage: vendor?.coverImage || null,
    ...(vendor?.neighborhood && { restaurantNeighborhood: vendor.neighborhood }),
    ...(vendor?.landmark !== undefined && { restaurantLandmark: vendor.landmark }),
    ...(Array.isArray(order.items) && {
      items: order.items.map((item: any) => ({ ...item, menuItemId: item.productId || '' })),
    }),
  };
}

export async function createOrder(req: AuthenticatedRequest, res: Response) {
  try {
    if (!req.user) return res.status(401).json({ error: 'Unauthorized' });
    const { restaurantId, vendorId, paymentMethod, neighborhood, landmark, latitude, longitude, items } = req.body || {};
    if (!Array.isArray(items) || items.length === 0 || !neighborhood || !landmark) {
      return res.status(400).json({ error: 'Incomplete order details' });
    }

    const groups = new Map<string, any[]>();
    for (const item of items) {
      const quantity = Number(item.quantity);
      if (!Number.isInteger(quantity) || quantity <= 0) return res.status(400).json({ error: 'Item quantity must be a positive integer' });
      const productId = String(item.productId || item.menuItemId || '');
      if (!productId) return res.status(400).json({ error: 'Cart item is missing a product id' });
      let itemVendorId = String(item.vendorId || item.restaurantId || vendorId || restaurantId || '');
      if (!itemVendorId) {
        const product = await prisma.product.findUnique({ where: { id: productId }, select: { vendorId: true } });
        itemVendorId = product?.vendorId || '';
      }
      if (!itemVendorId) return res.status(400).json({ error: 'Cart item is missing a vendor id' });
      const group = groups.get(itemVendorId) || [];
      group.push({ ...item, productId, quantity });
      groups.set(itemVendorId, group);
    }

    const createdOrders = await prisma.$transaction(async (tx: Prisma.TransactionClient) => {
      const orders: any[] = [];
      for (const [groupVendorId, groupItems] of groups.entries()) {
        const vendor = await tx.vendor.findUnique({ where: { id: groupVendorId }, include: { user: { select: { name: true } } } });
        if (!vendor) throw new Error('Vendor not found');
        if (!vendor.active) throw new Error(`${vendor.user.name} is currently unavailable`);
        const orderItems: any[] = [];
        let subtotal = 0;

        for (const item of groupItems) {
          const product = await tx.product.findFirst({
            where: { id: item.productId, vendorId: vendor.id, active: true, inStock: true },
            include: { variants: true, addons: true },
          });
          if (!product) throw new Error(`Product unavailable: ${item.productId}`);
          let unitPrice = product.price;
          let variantName: string | null = null;
          if (item.variantId) {
            const variant = product.variants.find((entry) => entry.id === String(item.variantId));
            if (!variant) throw new Error(`Product option not found: ${item.variantId}`);
            unitPrice += variant.additionalPrice;
            variantName = variant.name;
          }
          const addons: Array<{ name: string; price: number }> = [];
          if (Array.isArray(item.addonIds)) {
            for (const addonId of item.addonIds) {
              const addon = product.addons.find((entry) => entry.id === String(addonId));
              if (!addon) throw new Error(`Product extra not found: ${addonId}`);
              addons.push({ name: addon.name, price: addon.price });
            }
          }
          subtotal += (unitPrice + addons.reduce((sum, addon) => sum + addon.price, 0)) * item.quantity;
          orderItems.push({
            productId: product.id,
            name: product.name,
            quantity: item.quantity,
            price: unitPrice,
            variantName,
            addons: { create: addons },
          });
        }

        const order = await tx.order.create({
          data: {
            customerId: req.user!.id,
            vendorId: vendor.id,
            status: 'PENDING',
            total: subtotal + vendor.deliveryFee,
            deliveryFee: vendor.deliveryFee,
            paymentMethod: paymentMethod || 'CASH_ON_DELIVERY',
            paymentStatus: 'PENDING',
            neighborhood: String(neighborhood),
            landmark: String(landmark),
            latitude: latitude === undefined ? 9.09 : Number(latitude),
            longitude: longitude === undefined ? 36.55 : Number(longitude),
            items: { create: orderItems },
          },
          include: {
            items: { include: { addons: true } },
            vendor: { include: { user: { select: { name: true } } } },
          },
        });
        orders.push(formatOrderRecord(order));
      }
      return orders;
    });

    const primaryOrder = createdOrders[0];
    let checkoutUrl = null;
    if (paymentMethod === 'TELEBIRR' || paymentMethod === 'CHAPA') {
      const envPublicUrl = process.env.PUBLIC_URL || process.env.RENDER_EXTERNAL_URL;
      const baseUrl = envPublicUrl ? envPublicUrl.replace(/\/$/, '')
        : typeof req.get === 'function' && req.get('host')
          ? `${req.protocol || 'http'}://${req.get('host')}`
          : `http://localhost:${process.env.PORT || 3001}`;
      checkoutUrl = `${baseUrl}/api/payments/mock-checkout?orderId=${primaryOrder.id}&method=${paymentMethod}`;
    }

    for (const order of createdOrders) {
      const payload = { orderId: order.id, status: order.status, data: order };
      await publishOrFallback('order_updates', payload, () => emitOrderUpdate(order.id, order.status, order));
    }
    return res.status(201).json({ message: 'Order created successfully', order: primaryOrder, orders: createdOrders, checkoutUrl });
  } catch (error: any) {
    const message = error?.message || 'Unable to create order';
    if (/not found|unavailable|currently/i.test(message)) return res.status(400).json({ error: message });
    return res.status(500).json({ error: message });
  }
}

export async function getOrders(req: AuthenticatedRequest, res: Response) {
  try {
    if (!req.user) return res.status(401).json({ error: 'Unauthorized' });
    const orders = await prisma.order.findMany({
      where: { customerId: req.user.id },
      include: {
        items: { include: { addons: true } },
        vendor: { include: { user: { select: { name: true } } } },
      },
      orderBy: { createdAt: 'desc' },
    });
    return res.status(200).json(orders.map(formatOrderRecord));
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function getOrderById(req: AuthenticatedRequest, res: Response) {
  try {
    if (!req.user) return res.status(401).json({ error: 'Unauthorized' });
    const order = await prisma.order.findFirst({
      where: { id: req.params.id, customerId: req.user.id },
      include: {
        items: { include: { addons: true } },
        vendor: { include: { user: { select: { name: true } } } },
      },
    });
    if (!order) return res.status(404).json({ error: 'Order not found' });
    return res.status(200).json(formatOrderRecord(order));
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function updateOrderStatus(req: AuthenticatedRequest, res: Response) {
  try {
    const { status, paymentStatus } = req.body || {};
    if (!status) return res.status(400).json({ error: 'Status is required' });
    const order = await prisma.order.update({
      where: { id: req.params.id },
      data: { status, ...(paymentStatus && { paymentStatus }) },
      include: { vendor: { include: { user: { select: { name: true } } } } },
    });
    const formattedOrder = { ...order, restaurantName: vendorName(order.vendor) };
    const payload = { orderId: order.id, status: order.status, data: formattedOrder };
    await publishOrFallback('order_updates', payload, () => emitOrderUpdate(order.id, order.status, formattedOrder));
    return res.status(200).json(formattedOrder);
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}
