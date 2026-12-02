import { createClient, RedisClientOptions } from 'redis';

const RAW_REDIS_URL = process.env.REDIS_URL?.trim();
const DEFAULT_LOCAL_REDIS_URL = 'redis://localhost:6379';

function buildClientOptions(url: string): RedisClientOptions {
  const isTls = url.startsWith('rediss://');
  const allowSelfSigned = process.env.REDIS_TLS_REJECT_UNAUTHORIZED === 'false';

  return {
    url,
    pingInterval: 60_000,
    socket: {
      connectTimeout: 10_000,
      keepAlive: 5_000,
      ...(isTls && allowSelfSigned ? { tls: true, rejectUnauthorized: false } : {}),
      reconnectStrategy: (retries: number) => Math.min(retries * 250, 5_000),
    },
  };
}

const effectiveUrl = RAW_REDIS_URL || DEFAULT_LOCAL_REDIS_URL;

export const redisPublisher = createClient(buildClientOptions(effectiveUrl));
export const redisSubscriber = createClient(buildClientOptions(effectiveUrl));

let isRedisConnected = false;

function refreshRedisStatus() {
  isRedisConnected = Boolean(redisPublisher.isReady && redisSubscriber.isReady);
}

for (const [label, client] of [
  ['Publisher', redisPublisher],
  ['Subscriber', redisSubscriber],
] as const) {
  client.on('error', (err) => {
    refreshRedisStatus();
    console.error(`Redis ${label} Error:`, err?.message || err);
  });
  client.on('ready', () => {
    refreshRedisStatus();
  });
  client.on('end', () => {
    refreshRedisStatus();
  });
}

export async function connectRedis() {
  if (process.env.NODE_ENV === 'production' && !RAW_REDIS_URL) {
    console.log('REDIS_URL is not set in production; using in-process Socket.IO fallback.');
    isRedisConnected = false;
    return;
  }

  try {
    if (!redisPublisher.isOpen) {
      await redisPublisher.connect();
    }
    if (!redisSubscriber.isOpen) {
      await redisSubscriber.connect();
    }

    refreshRedisStatus();
    console.log('Redis connected successfully for Real-time Pub/Sub.');
  } catch (err) {
    console.error('Failed to connect to Redis. Running without Redis pub/sub fallback.', err);
    isRedisConnected = false;
  }
}

export async function disconnectRedis() {
  isRedisConnected = false;
  await Promise.allSettled([
    redisPublisher.isOpen ? redisPublisher.quit() : Promise.resolve(),
    redisSubscriber.isOpen ? redisSubscriber.quit() : Promise.resolve(),
  ]);
}

export function getRedisStatus() {
  return isRedisConnected && Boolean(redisPublisher.isReady);
}

export async function publishOrFallback(
  channel: string,
  payload: unknown,
  onFallback: () => void,
) {
  if (getRedisStatus()) {
    try {
      await redisPublisher.publish(channel, JSON.stringify(payload));
      return;
    } catch (err) {
      console.error(`Redis publish to "${channel}" failed, using local fallback:`, err);
    }
  }
  onFallback();
}
