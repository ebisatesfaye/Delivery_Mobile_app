"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.redisSubscriber = exports.redisPublisher = void 0;
exports.connectRedis = connectRedis;
exports.getRedisStatus = getRedisStatus;
const redis_1 = require("redis");
const REDIS_URL = process.env.REDIS_URL || 'redis://localhost:6379';
exports.redisPublisher = (0, redis_1.createClient)({ url: REDIS_URL });
exports.redisSubscriber = (0, redis_1.createClient)({ url: REDIS_URL });
let isRedisConnected = false;
async function connectRedis() {
    try {
        exports.redisPublisher.on('error', (err) => console.error('Redis Publisher Error:', err));
        exports.redisSubscriber.on('error', (err) => console.error('Redis Subscriber Error:', err));
        await exports.redisPublisher.connect();
        await exports.redisSubscriber.connect();
        isRedisConnected = true;
        console.log('Redis connected successfully for Real-time Pub/Sub.');
    }
    catch (err) {
        console.error('Failed to connect to Redis. Running without Redis pub/sub fallback.', err);
        isRedisConnected = false;
    }
}
function getRedisStatus() {
    return isRedisConnected;
}
