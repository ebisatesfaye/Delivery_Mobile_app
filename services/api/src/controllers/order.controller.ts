import { Response } from 'express';
import { MenuItemAddon, MenuVariant, Prisma } from '@prisma/client';
import { prisma } from '../utils/prisma';
import { AuthenticatedRequest } from '../middleware/auth.middleware';
import { emitOrderUpdate } from '../utils/socket';
import { publishOrFallback, redisSubscriber, getRedisStatus } from '../utils/redis';

// Setup Redis subscriber listener to broadcast updates received from other backend nodes (if any)
export async function setupRedisSubscription() {
  if (getRedisStatus()) {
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
}

function sourceDisplayName(order: {
  restaurant?: { name: string } | null;
  vendor?: { name: string } | null;
}) {
  return order.restaurant?.name || order.vendor?.name || 'Yeroo Partner';
}

function sourceCoverImage(order: {
  restaurant?: { coverImage: string } | null;
  vendor?: { coverImage: string } | null;
}) {
  return order.restaurant?.coverImage || order.vendor?.coverImage || null;
}

export async function createOrder(req: AuthenticatedRequest, res: Response) {
  try {
    if (!req.user) {
      return res.status(401).json({ error: 'Unauthorized' });
    }

    const { restaurantId, vendorId, paymentMethod, neighborhood, landmark, latitude, longitude, items } = req.body;

    if ((!restaurantId && !vendorId && !Array.isArray(items)) || !items || !Array.isArray(items) || items.length === 0 || !neighborhood || !landmark) {
      return res.status(400).json({ error: 'Incomplete order details' });
    }

    // Group items by source (restaurantId vs vendorId) to support both single-restaurant and multi-vendor shopping checkout
    type GroupKey = string;
    const groups = new Map<GroupKey, { sourceType: 'RESTAURANT' | 'SHOP'; sourceId: string; items: any[] }>();

    for (const item of items) {
      const qty = Number(item.quantity);
      if (!Number.isFinite(qty) || qty <= 0) {
        return res.status(400).json({ error: 'Item quantity must be positive' });
      }

      if (item.productId) {
        const key = `SHOP:${item.vendorId || vendorId || 'lookup'}`;
        const existing = groups.get(key);
        if (existing) {
          existing.items.push(item);
        } else {
          groups.set(key, {
            sourceType: 'SHOP',
            sourceId: String(item.vendorId || vendorId || ''),
            items: [item],
          });
        }
      } else {
        const restId = String(item.restaurantId || restaurantId || '');
        if (!restId) {
          return res.status(400).json({ error: 'Missing restaurantId or productId on cart item' });
        }
        const key = `RESTAURANT:${restId}`;
        const existing = groups.get(key);
        if (existing) {
          existing.items.push(item);
        } else {
          groups.set(key, {
            sourceType: 'RESTAURANT',
            sourceId: restId,
            items: [item],
          });
        }
      }
    }

    const createdOrders = await prisma.$transaction(async (tx: Prisma.TransactionClient) => {
      const ordersList: any[] = [];

      for (const group of groups.values()) {
        if (group.sourceType === 'RESTAURANT') {
          const restaurant = await tx.restaurant.findUnique({ where: { id: group.sourceId } });
          if (!restaurant) throw new Error(`Restaurant not found: ${group.sourceId}`);
          if (!restaurant.active) throw new Error('Restaurant is currently closed');

          let subtotal = 0;
          const orderItemsData: any[] = [];

          for (const item of group.items) {
            const menuItem = await tx.menuItem.findFirst({
              where: { id: item.menuItemId, restaurantId: restaurant.id },
              include: { variants: true, addons: true },
            });
            if (!menuItem) throw new Error(`Menu item not found: ${item.menuItemId}`);

            let itemPrice = menuItem.price;
            let variantName: string | null = null;

            if (item.variantId) {
              const variant = menuItem.variants.find((v: MenuVariant) => v.id === item.variantId);
              if (!variant) throw new Error(`Variant not found: ${item.variantId}`);
              itemPrice += variant.additionalPrice;
              variantName = variant.name;
            }

            let itemTotal = itemPrice;
            const addonsData: { name: string; price: number }[] = [];

            if (item.addonIds && Array.isArray(item.addonIds)) {
              for (const addonId of item.addonIds) {
                const addon = menuItem.addons.find((a: MenuItemAddon) => a.id === addonId);
                if (!addon) throw new Error(`Addon not found: ${addonId}`);
                itemTotal += addon.price;
                addonsData.push({ name: addon.name, price: addon.price });
              }
            }

            subtotal += itemTotal * item.quantity;
            orderItemsData.push({
              menuItemId: menuItem.id,
              name: menuItem.name,
              quantity: item.quantity,
              price: itemPrice,
              variantName,
              addons: { create: addonsData },
            });
          }

          const newOrder = await tx.order.create({
            data: {
              customerId: req.user!.id,
              restaurantId: restaurant.id,
              sourceType: 'RESTAURANT',
              status: 'PENDING',
              total: subtotal + restaurant.deliveryFee,
              deliveryFee: restaurant.deliveryFee,
              paymentMethod: paymentMethod || 'CASH_ON_DELIVERY',
              paymentStatus: 'PENDING',
              neighborhood,
              landmark,
              latitude: latitude || 9.09,
              longitude: longitude || 36.55,
              items: { create: orderItemsData },
            },
            include: {
              items: { include: { addons: true } },
              restaurant: { select: { name: true, coverImage: true } },
            },
          });

          ordersList.push({
            ...newOrder,
            restaurantName: restaurant.name,
            restaurantCoverImage: restaurant.coverImage,
          });
        } else {
          // SHOP order grouped by vendor
          const firstProduct = await tx.shopProduct.findUnique({
            where: { id: group.items[0].productId },
            include: { vendor: true },
          });
          if (!firstProduct) throw new Error(`Product not found: ${group.items[0].productId}`);
          const vendor = group.sourceId
            ? await tx.shopVendor.findUnique({ where: { id: group.sourceId } })
            : firstProduct.vendor;

          if (!vendor) throw new Error('Vendor not found');
          if (!vendor.active) throw new Error(`Vendor ${vendor.name} is currently closed`);

          let subtotal = 0;
          const orderItemsData: any[] = [];

          for (const item of group.items) {
            const product = await tx.shopProduct.findFirst({
              where: { id: item.productId, vendorId: vendor.id },
            });
            if (!product) throw new Error(`Product not found for vendor: ${item.productId}`);
            if (!product.active || !product.inStock) throw new Error(`Product unavailable: ${product.name}`);

            subtotal += product.price * item.quantity;
            orderItemsData.push({
              productId: product.id,
              name: product.name,
              quantity: item.quantity,
              price: product.price,
              variantName: product.brand || vendor.name,
            });
          }

          const newOrder = await tx.order.create({
            data: {
              customerId: req.user!.id,
              vendorId: vendor.id,
              sourceType: 'SHOP',
              status: 'PENDING',
              total: subtotal + vendor.deliveryFee,
              deliveryFee: vendor.deliveryFee,
              paymentMethod: paymentMethod || 'CASH_ON_DELIVERY',
              paymentStatus: 'PENDING',
              neighborhood,
              landmark,
              latitude: latitude || 9.09,
              longitude: longitude || 36.55,
              items: { create: orderItemsData },
            },
            include: {
              items: { include: { addons: true } },
              vendor: { select: { name: true, coverImage: true } },
            },
          });

          ordersList.push({
            ...newOrder,
            restaurantName: vendor.name,
            restaurantCoverImage: vendor.coverImage,
          });
        }
      }

      return ordersList;
    });

    const primaryOrder = createdOrders[0];

    let checkoutUrl = null;
    if (paymentMethod === 'TELEBIRR' || paymentMethod === 'CHAPA') {
      const envPublicUrl = process.env.PUBLIC_URL || process.env.RENDER_EXTERNAL_URL;
      const baseUrl = envPublicUrl
        ? envPublicUrl.replace(/\/$/, '')
        : typeof req.get === 'function' && req.get('host')
          ? `${req.protocol || 'http'}://${req.get('host')}`
          : `http://localhost:${process.env.PORT || 3001}`;
      checkoutUrl = `${baseUrl}/api/payments/mock-checkout?orderId=${primaryOrder.id}&method=${paymentMethod}`;
    }

    for (const ord of createdOrders) {
      const updatePayload = {
        orderId: ord.id,
        status: ord.status,
        data: ord,
      };
      await publishOrFallback('order_updates', updatePayload, () =>
        emitOrderUpdate(ord.id, ord.status, ord),
      );
    }

    return res.status(201).json({
      message: 'Order created successfully',
      order: primaryOrder,
      orders: createdOrders,
      checkoutUrl,
    });
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

function formatOrderRecord(order: any) {
  const source = order.restaurant || order.vendor;
  return {
    ...order,
    restaurantId: order.restaurantId || order.vendorId || '',
    restaurantName: sourceDisplayName(order),
    restaurantCoverImage: sourceCoverImage(order),
    ...(source?.neighborhood && { restaurantNeighborhood: source.neighborhood }),
    ...(source?.landmark !== undefined && { restaurantLandmark: source.landmark }),
    ...(Array.isArray(order.items) && {
      items: order.items.map((item: any) => ({
        ...item,
        menuItemId: item.menuItemId || item.productId || '',
      })),
    }),
  };
}

export async function getOrders(req: AuthenticatedRequest, res: Response) {
  try {
    if (!req.user) {
      return res.status(401).json({ error: 'Unauthorized' });
    }

    const orders = await prisma.order.findMany({
      where: { customerId: req.user.id },
      include: {
        items: {
          include: {
            addons: true,
          },
        },
        restaurant: {
          select: {
            name: true,
            coverImage: true,
          },
        },
        vendor: {
          select: {
            name: true,
            coverImage: true,
          },
        },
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
    if (!req.user) {
      return res.status(401).json({ error: 'Unauthorized' });
    }

    const { id } = req.params;

    const order = await prisma.order.findFirst({
      where: { id, customerId: req.user.id },
      include: {
        items: {
          include: {
            addons: true,
          },
        },
        restaurant: {
          select: {
            name: true,
            coverImage: true,
            neighborhood: true,
            landmark: true,
          },
        },
        vendor: {
          select: {
            name: true,
            coverImage: true,
            neighborhood: true,
            landmark: true,
          },
        },
      },
    });

    if (!order) {
      return res.status(404).json({ error: 'Order not found' });
    }

    return res.status(200).json(formatOrderRecord(order));
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}

export async function updateOrderStatus(req: AuthenticatedRequest, res: Response) {
  try {
    const { id } = req.params;
    const { status, paymentStatus } = req.body;

    if (!status) {
      return res.status(400).json({ error: 'Status is required' });
    }

    const updatedOrder = await prisma.order.update({
      where: { id },
      data: {
        status,
        ...(paymentStatus && { paymentStatus }),
      },
      include: {
        restaurant: {
          select: {
            name: true,
          },
        },
        vendor: {
          select: {
            name: true,
          },
        },
      },
    });

    const formattedOrder = {
      ...updatedOrder,
      restaurantName: sourceDisplayName(updatedOrder),
    };

    const updatePayload = {
      orderId: updatedOrder.id,
      status: updatedOrder.status,
      data: formattedOrder,
    };

    await publishOrFallback('order_updates', updatePayload, () =>
      emitOrderUpdate(updatedOrder.id, updatedOrder.status, formattedOrder),
    );

    return res.status(200).json(formattedOrder);
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}
