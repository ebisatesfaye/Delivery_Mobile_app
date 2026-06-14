import { Response } from 'express';
import { PrismaClient } from '@prisma/client';
import { AuthenticatedRequest } from '../middleware/auth.middleware';
import { emitOrderUpdate } from '../utils/socket';
import { redisPublisher, getRedisStatus } from '../utils/redis';

const prisma = new PrismaClient();

// Setup Redis subscriber listener to broadcast updates received from other backend nodes (if any)
export async function setupRedisSubscription() {
  if (getRedisStatus()) {
    try {
      await redisPublisher.subscribe('order_updates', (message) => {
        const { orderId, status, data } = JSON.parse(message);
        emitOrderUpdate(orderId, status, data);
      });
      console.log('Subscribed to Redis order_updates channel.');
    } catch (err) {
      console.error('Redis subscription failed:', err);
    }
  }
}

export async function createOrder(req: AuthenticatedRequest, res: Response) {
  try {
    if (!req.user) {
      return res.status(401).json({ error: 'Unauthorized' });
    }

    const { restaurantId, paymentMethod, neighborhood, landmark, latitude, longitude, items } = req.body;

    if (!restaurantId || !items || !Array.isArray(items) || items.length === 0 || !neighborhood || !landmark) {
      return res.status(400).json({ error: 'Incomplete order details' });
    }

    // Check restaurant
    const restaurant = await prisma.restaurant.findUnique({
      where: { id: restaurantId }
    });

    if (!restaurant) {
      return res.status(404).json({ error: 'Restaurant not found' });
    }

    if (!restaurant.active) {
      return res.status(400).json({ error: 'Restaurant is currently closed' });
    }

    // Process and calculate prices in database transaction
    const order = await prisma.$transaction(async (tx) => {
      let subtotal = 0;
      const orderItemsData = [];

      for (const item of items) {
        const menuItem = await tx.menuItem.findFirst({
          where: { id: item.menuItemId, restaurantId },
          include: {
            variants: true,
            addons: true
          }
        });

        if (!menuItem) {
          throw new Error(`Menu item not found: ${item.menuItemId}`);
        }

        let itemPrice = menuItem.price;
        let variantName = null;

        if (item.variantId) {
          const variant = menuItem.variants.find(v => v.id === item.variantId);
          if (!variant) {
            throw new Error(`Variant not found: ${item.variantId}`);
          }
          itemPrice += variant.additionalPrice;
          variantName = variant.name;
        }

        let itemTotal = itemPrice;
        const addonsData = [];

        if (item.addonIds && Array.isArray(item.addonIds)) {
          for (const addonId of item.addonIds) {
            const addon = menuItem.addons.find(a => a.id === addonId);
            if (!addon) {
              throw new Error(`Addon not found: ${addonId}`);
            }
            itemTotal += addon.price;
            addonsData.push({
              name: addon.name,
              price: addon.price
            });
          }
        }

        subtotal += itemTotal * item.quantity;

        orderItemsData.push({
          menuItemId: menuItem.id,
          name: menuItem.name,
          quantity: item.quantity,
          price: itemPrice, // base price with variant
          variantName,
          addons: {
            create: addonsData
          }
        });
      }

      const deliveryFee = restaurant.deliveryFee;
      const total = subtotal + deliveryFee;

      // Create Order
      const newOrder = await tx.order.create({
        data: {
          customerId: req.user!.id,
          restaurantId,
          status: 'PENDING',
          total,
          deliveryFee,
          paymentMethod,
          paymentStatus: 'PENDING',
          neighborhood,
          landmark,
          latitude: latitude || 9.0122,
          longitude: longitude || 38.7569,
          items: {
            create: orderItemsData
          }
        },
        include: {
          items: {
            include: {
              addons: true
            }
          }
        }
      });

      return newOrder;
    });

    // Provide mock payment URL if using digital payments (Telebirr/Chapa)
    let checkoutUrl = null;
    if (paymentMethod === 'TELEBIRR' || paymentMethod === 'CHAPA') {
      checkoutUrl = `http://localhost:3000/api/payments/mock-checkout?orderId=${order.id}&method=${paymentMethod}`;
    }

    // Broadcast initial state
    const orderWithRestaurant = {
      ...order,
      restaurantName: restaurant.name
    };
    
    // Notify via Socket.io/Redis
    const updatePayload = {
      orderId: order.id,
      status: order.status,
      data: orderWithRestaurant
    };
    
    if (getRedisStatus()) {
      await redisPublisher.publish('order_updates', JSON.stringify(updatePayload));
    } else {
      emitOrderUpdate(order.id, order.status, orderWithRestaurant);
    }

    return res.status(201).json({
      message: 'Order created successfully',
      order: orderWithRestaurant,
      checkoutUrl
    });

  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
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
            addons: true
          }
        },
        restaurant: {
          select: {
            name: true,
            coverImage: true
          }
        }
      },
      orderBy: { createdAt: 'desc' }
    });

    // Flatten restaurant name
    const formattedOrders = orders.map(order => ({
      ...order,
      restaurantName: order.restaurant.name,
      restaurantCoverImage: order.restaurant.coverImage
    }));

    return res.status(200).json(formattedOrders);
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
            addons: true
          }
        },
        restaurant: {
          select: {
            name: true,
            coverImage: true,
            neighborhood: true,
            landmark: true
          }
        }
      }
    });

    if (!order) {
      return res.status(404).json({ error: 'Order not found' });
    }

    const formattedOrder = {
      ...order,
      restaurantName: order.restaurant.name,
      restaurantCoverImage: order.restaurant.coverImage,
      restaurantNeighborhood: order.restaurant.neighborhood,
      restaurantLandmark: order.restaurant.landmark
    };

    return res.status(200).json(formattedOrder);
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
        ...(paymentStatus && { paymentStatus })
      },
      include: {
        restaurant: {
          select: {
            name: true
          }
        }
      }
    });

    const formattedOrder = {
      ...updatedOrder,
      restaurantName: updatedOrder.restaurant.name
    };

    // Broadcast status change
    const updatePayload = {
      orderId: updatedOrder.id,
      status: updatedOrder.status,
      data: formattedOrder
    };

    if (getRedisStatus()) {
      await redisPublisher.publish('order_updates', JSON.stringify(updatePayload));
    } else {
      emitOrderUpdate(updatedOrder.id, updatedOrder.status, formattedOrder);
    }

    return res.status(200).json(formattedOrder);
  } catch (error: any) {
    return res.status(500).json({ error: error.message || 'Server error' });
  }
}
