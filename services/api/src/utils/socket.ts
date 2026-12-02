import { Server as SocketServer } from 'socket.io';
import { Server as HttpServer } from 'http';

let ioInstance: SocketServer | null = null;

export function getCorsOriginConfig(): string | string[] {
  const raw = process.env.CORS_ORIGIN?.trim();
  if (!raw || raw === '*') {
    return '*';
  }
  const origins = raw
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean);
  return origins.length > 0 ? origins : '*';
}

export function initSocket(server: HttpServer) {
  ioInstance = new SocketServer(server, {
    cors: {
      origin: getCorsOriginConfig(),
      methods: ['GET', 'POST', 'PATCH', 'DELETE'],
    },
    transports: ['websocket', 'polling'],
  });

  ioInstance.on('connection', (socket) => {
    console.log(`Socket client connected: ${socket.id}`);

    // Join order-specific room for real-time tracking
    socket.on('join_order', (orderId: string) => {
      socket.join(`order_${orderId}`);
      console.log(`Client ${socket.id} joined room: order_${orderId}`);
    });

    // Join user-specific room for general notifications
    socket.on('join_user', (userId: string) => {
      socket.join(`user_${userId}`);
      console.log(`Client ${socket.id} joined room: user_${userId}`);
    });

    socket.on('disconnect', () => {
      console.log(`Socket client disconnected: ${socket.id}`);
    });
  });

  return ioInstance;
}

export function getIO() {
  return ioInstance;
}

export function emitOrderUpdate(orderId: string, status: string, data: any) {
  if (ioInstance) {
    // Emit to order room
    ioInstance.to(`order_${orderId}`).emit('order_status_updated', { orderId, status, data });
    // Emit to customer room if available
    if (data.customerId) {
      ioInstance.to(`user_${data.customerId}`).emit('notification', {
        title: 'Order Status Update',
        body: `Your order is now: ${status.replace(/_/g, ' ')}`,
        orderId
      });
    }
  }
}
