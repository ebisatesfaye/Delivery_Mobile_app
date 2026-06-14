import { createClient } from 'redis';

const REDIS_URL = process.env.REDIS_URL || 'redis://localhost:6379';

export const redisPublisher = createClient({ url: REDIS_URL });
export const redisSubscriber = createClient({ url: REDIS_URL });

let isRedisConnected = false;

export async function connectRedis() {
  try {
    redisPublisher.on('error', (err) => console.error('Redis Publisher Error:', err));
    redisSubscriber.on('error', (err) => console.error('Redis Subscriber Error:', err));

    await redisPublisher.connect();
    await redisSubscriber.connect();
    
    isRedisConnected = true;
    console.log('Redis connected successfully for Real-time Pub/Sub.');
  } catch (err) {
    console.error('Failed to connect to Redis. Running without Redis pub/sub fallback.', err);
    isRedisConnected = false;
  }
}

export function getRedisStatus() {
  return isRedisConnected;
}
