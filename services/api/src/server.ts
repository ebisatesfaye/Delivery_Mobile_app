import express from 'express';
import cors from 'cors';
import { createServer } from 'http';
import { initSocket } from './utils/socket';
import { connectRedis } from './utils/redis';
import { authenticateToken } from './middleware/auth.middleware';
import * as authController from './controllers/auth.controller';
import * as restaurantController from './controllers/restaurant.controller';
import * as addressController from './controllers/address.controller';
import * as orderController from './controllers/order.controller';
import * as paymentController from './controllers/payment.controller';

const app = express();
const server = createServer(app);

// Initialize Socket.io
initSocket(server);

// Middleware
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Connect to Redis for real-time pub/sub sync
connectRedis().then(() => {
  orderController.setupRedisSubscription();
});

// Routes

// Auth
app.post('/api/auth/request-otp', authController.requestOtp);
app.post('/api/auth/verify-otp', authController.verifyOtp);
app.post('/api/auth/register', authController.register);
app.post('/api/auth/login', authController.login);
app.get('/api/auth/me', authenticateToken as any, authController.getMe);

// Restaurants
app.get('/api/restaurants', restaurantController.getRestaurants);
app.get('/api/restaurants/:id', restaurantController.getRestaurantById);

// Addresses
app.get('/api/addresses', authenticateToken as any, addressController.getAddresses);
app.post('/api/addresses', authenticateToken as any, addressController.createAddress);
app.delete('/api/addresses/:id', authenticateToken as any, addressController.deleteAddress);

// Orders
app.post('/api/orders', authenticateToken as any, orderController.createOrder);
app.get('/api/orders', authenticateToken as any, orderController.getOrders);
app.get('/api/orders/:id', authenticateToken as any, orderController.getOrderById);
// Simulated admin endpoint to change order status for real-time tracking demonstrations
app.patch('/api/orders/:id/status', orderController.updateOrderStatus);

// Payment Gateways
app.get('/api/payments/mock-checkout', paymentController.renderMockCheckout);
app.post('/api/payments/mock-callback', paymentController.processMockCallback);

// Health Check
app.get('/health', (req, res) => {
  res.status(200).json({ status: 'OK', timestamp: new Date() });
});

const PORT = process.env.PORT || 3000;
server.listen(PORT, () => {
  console.log(`Simbo Food Delivery API Server running on port ${PORT}`);
});
