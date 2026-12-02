import './utils/env';
import express from 'express';
import cors from 'cors';
import { createServer } from 'http';
import { initSocket } from './utils/socket';
import { connectRedis } from './utils/redis';
import { authenticateToken, requireRole } from './middleware/auth.middleware';
import * as authController from './controllers/auth.controller';
import * as restaurantController from './controllers/restaurant.controller';
import * as addressController from './controllers/address.controller';
import * as orderController from './controllers/order.controller';
import * as paymentController from './controllers/payment.controller';
import * as bannerController from './controllers/banner.controller';
import * as serviceController from './controllers/service.controller';
import * as shopController from './controllers/shop.controller';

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
app.post('/api/auth/update-name', authenticateToken as any, authController.updateName);

// Restaurants
app.get('/api/restaurants', restaurantController.getRestaurants);
app.get('/api/restaurants/:id', restaurantController.getRestaurantById);

// Promotional Banners (Public + Admin Dashboard management)
app.get('/api/banners', bannerController.getActiveBanners);
app.get('/api/admin/banners', authenticateToken as any, requireRole('ADMIN', 'OWNER') as any, bannerController.getAllBanners);
app.post('/api/admin/banners', authenticateToken as any, requireRole('ADMIN', 'OWNER') as any, bannerController.createBanner);
app.patch('/api/admin/banners/:id', authenticateToken as any, requireRole('ADMIN', 'OWNER') as any, bannerController.updateBanner);
app.delete('/api/admin/banners/:id', authenticateToken as any, requireRole('ADMIN', 'OWNER') as any, bannerController.deleteBanner);

// Multi-Service Delivery & Unified Search
app.get('/api/services', serviceController.getDeliveryServices);
app.post('/api/services/requests', authenticateToken as any, serviceController.createServiceRequest);
app.get('/api/services/requests', authenticateToken as any, serviceController.getMyServiceRequests);
app.get('/api/search', serviceController.unifiedSearch);

// Shopping Catalog (Vendors, Categories & Products)
app.get('/api/shop/vendors', shopController.getShopVendors);
app.get('/api/shop/vendors/:id', shopController.getShopVendorById);
app.get('/api/shop/categories', shopController.getShopCategories);
app.get('/api/shop/products', shopController.getShopProducts);
app.post('/api/admin/shop/vendors', authenticateToken as any, requireRole('ADMIN', 'OWNER') as any, shopController.createShopVendor);
app.post('/api/admin/shop/products', authenticateToken as any, requireRole('ADMIN', 'OWNER') as any, shopController.createShopProduct);
app.patch('/api/admin/shop/products/:id', authenticateToken as any, requireRole('ADMIN', 'OWNER') as any, shopController.updateShopProduct);
app.delete('/api/admin/shop/products/:id', authenticateToken as any, requireRole('ADMIN', 'OWNER') as any, shopController.deleteShopProduct);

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

const PORT = Number(process.env.PORT) || 3002;
server.listen({
  port: PORT,
  host: '0.0.0.0',
}, () => {
  console.log(`Server running on http://0.0.0.0:${PORT}`);
});
