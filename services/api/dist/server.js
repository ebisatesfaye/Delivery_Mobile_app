"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
const express_1 = __importDefault(require("express"));
const cors_1 = __importDefault(require("cors"));
const http_1 = require("http");
const socket_1 = require("./utils/socket");
const redis_1 = require("./utils/redis");
const auth_middleware_1 = require("./middleware/auth.middleware");
const authController = __importStar(require("./controllers/auth.controller"));
const restaurantController = __importStar(require("./controllers/restaurant.controller"));
const addressController = __importStar(require("./controllers/address.controller"));
const orderController = __importStar(require("./controllers/order.controller"));
const paymentController = __importStar(require("./controllers/payment.controller"));
const app = (0, express_1.default)();
const server = (0, http_1.createServer)(app);
// Initialize Socket.io
(0, socket_1.initSocket)(server);
// Middleware
app.use((0, cors_1.default)());
app.use(express_1.default.json());
app.use(express_1.default.urlencoded({ extended: true }));
// Connect to Redis for real-time pub/sub sync
(0, redis_1.connectRedis)().then(() => {
    orderController.setupRedisSubscription();
});
// Routes
// Auth
app.post('/api/auth/register', authController.register);
app.post('/api/auth/login', authController.login);
app.get('/api/auth/me', auth_middleware_1.authenticateToken, authController.getMe);
// Restaurants
app.get('/api/restaurants', restaurantController.getRestaurants);
app.get('/api/restaurants/:id', restaurantController.getRestaurantById);
// Addresses
app.get('/api/addresses', auth_middleware_1.authenticateToken, addressController.getAddresses);
app.post('/api/addresses', auth_middleware_1.authenticateToken, addressController.createAddress);
app.delete('/api/addresses/:id', auth_middleware_1.authenticateToken, addressController.deleteAddress);
// Orders
app.post('/api/orders', auth_middleware_1.authenticateToken, orderController.createOrder);
app.get('/api/orders', auth_middleware_1.authenticateToken, orderController.getOrders);
app.get('/api/orders/:id', auth_middleware_1.authenticateToken, orderController.getOrderById);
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
