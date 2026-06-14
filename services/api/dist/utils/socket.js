"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.initSocket = initSocket;
exports.getIO = getIO;
exports.emitOrderUpdate = emitOrderUpdate;
const socket_io_1 = require("socket.io");
let ioInstance = null;
function initSocket(server) {
    ioInstance = new socket_io_1.Server(server, {
        cors: {
            origin: '*',
            methods: ['GET', 'POST']
        }
    });
    ioInstance.on('connection', (socket) => {
        console.log(`Socket client connected: ${socket.id}`);
        // Join order-specific room for real-time tracking
        socket.on('join_order', (orderId) => {
            socket.join(`order_${orderId}`);
            console.log(`Client ${socket.id} joined room: order_${orderId}`);
        });
        // Join user-specific room for general notifications
        socket.on('join_user', (userId) => {
            socket.join(`user_${userId}`);
            console.log(`Client ${socket.id} joined room: user_${userId}`);
        });
        socket.on('disconnect', () => {
            console.log(`Socket client disconnected: ${socket.id}`);
        });
    });
    return ioInstance;
}
function getIO() {
    return ioInstance;
}
function emitOrderUpdate(orderId, status, data) {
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
