import {
  Injectable,
  OnModuleInit,
  OnModuleDestroy,
  Logger,
  Optional,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import Redis, { RedisOptions } from 'ioredis';
import { MetricsService } from '../metrics/metrics.service';

/**
 * RedisService manages the Dual-Redis topology for Deal One:
 * 1. Redis Cache (Port 6379): Fast LRU cache, session tracking, rate limiting (allkeys-lru).
 * 2. Redis Queue (Port 6380): Dedicated message broker for BullMQ async jobs & Outbox (noeviction, AOF).
 *
 * Conforms to ADR-013 and Phase 02 Dual Topology requirements.
 */
@Injectable()
export class RedisService implements OnModuleInit, OnModuleDestroy {
  private readonly logger = new Logger(RedisService.name);

  // Dual Clients
  private cacheClient: Redis | null = null;
  private queueClient: Redis | null = null;

  private isCacheHealthy = false;
  private isQueueHealthy = false;

  private readonly inMemoryFallback = new Map<
    string,
    { value: string; expiresAt?: number }
  >();
  private readonly inMemoryRateLimits = new Map<
    string,
    { count: number; expiresAt: number }
  >();
  private readonly inFlightGets = new Map<string, Promise<any>>();
  private readonly maxInMemoryRateLimitKeys = 10_000;
  private readonly maxInMemoryFallbackKeys = 5_000;

  private static readonly RATE_LIMIT_LUA_SCRIPT = `
    local current = redis.call("INCR", KEYS[1])
    local ttl = redis.call("TTL", KEYS[1])
    if current == 1 or ttl == -1 then
      redis.call("EXPIRE", KEYS[1], tonumber(ARGV[1]))
      ttl = tonumber(ARGV[1])
    end
    return {current, ttl}
  `;

  constructor(
    private readonly configService: ConfigService,
    @Optional() private readonly metrics?: MetricsService,
  ) {}

  async onModuleInit() {
    this.validateStartupConfiguration();
    const topology = this.getTopologyStatus();
    if (topology.mode === 'dual_isolated') {
      this.logger.log(
        '✅ Redis Topology: DUAL ISOLATED (dedicated REDIS_CACHE_URL and REDIS_QUEUE_URL active)',
      );
    } else if (topology.mode === 'single_shared') {
      this.logger.warn(
        '⚠️ Redis Topology: SINGLE SHARED INSTANCE (Cache and BullMQ Queue resolve to the same Redis endpoint). Provision distinct REDIS_CACHE_URL and REDIS_QUEUE_URL in production to isolate eviction from queues.',
      );
    } else {
      this.logger.log(
        `ℹ️ Redis Topology: ${topology.mode.toUpperCase()} (Cache & Queue configured separately via host/port)`,
      );
    }
    await Promise.all([this.initCacheClient(), this.initQueueClient()]);
  }

  /**
   * Validates Redis configuration at startup without logging any credentials or URLs.
   */
  validateStartupConfiguration(): { valid: boolean; issues: string[] } {
    const issues: string[] = [];
    const urlKeys = [
      'REDIS_URL',
      'REDIS_CACHE_URL',
      'REDIS_QUEUE_URL',
    ] as const;

    for (const key of urlKeys) {
      const raw = this.configService.get<string>(key);
      if (raw && raw.trim().length > 0) {
        try {
          const parsed = new URL(raw.trim());
          if (parsed.protocol !== 'redis:' && parsed.protocol !== 'rediss:') {
            issues.push(`${key} must use redis:// or rediss:// protocol`);
          }
          if (!parsed.hostname) {
            issues.push(`${key} is missing a valid hostname`);
          }
        } catch {
          issues.push(`${key} is not a valid Redis URL`);
        }
      }
    }

    const nodeEnv = this.configService.get<string>('NODE_ENV', 'development');
    const hasAnyUrl = urlKeys.some((k) => !!this.configService.get<string>(k));
    const hasExplicitHost = !!(
      this.configService.get<string>('REDIS_CACHE_HOST') ||
      this.configService.get<string>('REDISHOST') ||
      this.configService.get<string>('REDIS_HOST')
    );

    if (nodeEnv === 'production' && !hasAnyUrl && !hasExplicitHost) {
      issues.push(
        'No Redis configuration (REDIS_CACHE_URL/REDIS_QUEUE_URL/REDIS_URL) provided in production',
      );
    }

    for (const issue of issues) {
      this.logger.error(`❌ Redis configuration validation error: ${issue}`);
    }

    return { valid: issues.length === 0, issues };
  }

  private normalizeRedisUrlForComparison(rawUrl: string): string {
    try {
      const parsed = new URL(rawUrl.trim());
      const host = parsed.hostname.toLowerCase();
      const port = parsed.port || '6379';
      const dbPath =
        parsed.pathname && parsed.pathname !== '/' ? parsed.pathname : '/0';
      return `${parsed.protocol}//${host}:${port}${dbPath}`;
    } catch {
      return rawUrl.trim();
    }
  }

  /**
   * Reports Redis cache/queue separation status without exposing any URLs, hosts, or credentials.
   */
  getTopologyStatus(): {
    mode: 'dual_isolated' | 'single_shared' | 'local_split';
    separated: boolean;
    cacheConnected: boolean;
    queueConnected: boolean;
  } {
    const cacheTarget = this.resolveCacheTarget();
    const queueTarget = this.resolveQueueTarget();

    let mode: 'dual_isolated' | 'single_shared' | 'local_split';
    let separated: boolean;

    if (cacheTarget.url && queueTarget.url) {
      const normalizedCache = this.normalizeRedisUrlForComparison(
        cacheTarget.url,
      );
      const normalizedQueue = this.normalizeRedisUrlForComparison(
        queueTarget.url,
      );
      if (normalizedCache === normalizedQueue) {
        mode = 'single_shared';
        separated = false;
      } else {
        mode = 'dual_isolated';
        separated = true;
      }
    } else if (!cacheTarget.url && !queueTarget.url) {
      const sameHostPort =
        cacheTarget.host === queueTarget.host &&
        cacheTarget.port === queueTarget.port;
      mode = sameHostPort ? 'single_shared' : 'local_split';
      separated = !sameHostPort;
    } else {
      mode = 'dual_isolated';
      separated = true;
    }

    return {
      mode,
      separated,
      cacheConnected: this.isCacheHealthy,
      queueConnected: this.isQueueHealthy,
    };
  }

  private resolveCacheTarget(): {
    url?: string;
    host: string;
    port: number;
    password?: string;
  } {
    const url =
      this.configService.get<string>('REDIS_CACHE_URL') ||
      this.configService.get<string>('REDIS_URL');
    if (url) {
      return { url, host: '', port: 0 };
    }
    const host =
      this.configService.get<string>('REDIS_CACHE_HOST') ||
      this.configService.get<string>('REDISHOST') ||
      this.configService.get<string>('REDIS_HOST', 'localhost');
    const port =
      this.configService.get<number>('REDIS_CACHE_PORT') ||
      this.configService.get<number>('REDISPORT') ||
      this.configService.get<number>('REDIS_PORT', 6379);
    const password =
      this.configService.get<string>('REDIS_CACHE_PASSWORD') ||
      this.configService.get<string>('REDISPASSWORD') ||
      this.configService.get<string>('REDIS_PASSWORD', '');

    return { host, port, password: password || undefined };
  }

  private resolveQueueTarget(): {
    url?: string;
    host: string;
    port: number;
    password?: string;
  } {
    const url =
      this.configService.get<string>('REDIS_QUEUE_URL') ||
      this.configService.get<string>('REDIS_URL');
    if (url) {
      return { url, host: '', port: 0 };
    }
    const host =
      this.configService.get<string>('REDIS_QUEUE_HOST') ||
      this.configService.get<string>('REDISHOST', 'localhost');
    const port =
      this.configService.get<number>('REDIS_QUEUE_PORT') ||
      this.configService.get<number>('REDISPORT', 6380);
    const password =
      this.configService.get<string>('REDIS_QUEUE_PASSWORD') ||
      this.configService.get<string>('REDISPASSWORD', '');

    return { host, port, password: password || undefined };
  }

  private async initCacheClient(): Promise<void> {
    const target = this.resolveCacheTarget();
    const displayEndpoint = target.url
      ? 'Cloud Redis URL'
      : `${target.host}:${target.port}`;

    try {
      const options: RedisOptions = {
        lazyConnect: true,
        maxRetriesPerRequest: 2,
        retryStrategy: (times) => {
          if (times > 5) {
            this.logger.warn(
              `⚠️ Redis Cache retry limit reached (${times}) at ${displayEndpoint}`,
            );
            return null;
          }
          return Math.min(times * 200, 2000);
        },
      };

      if (target.url) {
        this.cacheClient = new Redis(target.url, options);
      } else {
        this.cacheClient = new Redis({
          host: target.host,
          port: target.port,
          password: target.password,
          ...options,
        });
      }

      this.cacheClient.on('connect', () => {
        this.isCacheHealthy = true;
        this.logger.log(`⚡ Connected to Redis Cache at ${displayEndpoint}`);
      });

      this.cacheClient.on('error', (err) => {
        this.isCacheHealthy = false;
        this.logger.warn(`Redis Cache connection notice: ${err.message}`);
      });

      this.cacheClient.on('close', () => {
        this.isCacheHealthy = false;
      });

      await this.cacheClient.connect().catch((err) => {
        this.isCacheHealthy = false;
        this.logger.warn(
          `Redis Cache not accessible at startup (${err.message}) at ${displayEndpoint}.`,
        );
      });
    } catch (err: any) {
      this.isCacheHealthy = false;
      this.logger.error(`Redis Cache initialization failed: ${err.message}`);
    }
  }

  private async initQueueClient(): Promise<void> {
    const target = this.resolveQueueTarget();
    const displayEndpoint = target.url
      ? 'Cloud Redis URL'
      : `${target.host}:${target.port}`;

    try {
      const options: RedisOptions = {
        lazyConnect: true,
        maxRetriesPerRequest: null, // BullMQ requirement
        retryStrategy: (times) => {
          if (times > 5) {
            this.logger.warn(
              `⚠️ Redis Queue retry limit reached (${times}) at ${displayEndpoint}`,
            );
            return null;
          }
          return Math.min(times * 200, 2000);
        },
      };

      if (target.url) {
        this.queueClient = new Redis(target.url, options);
      } else {
        this.queueClient = new Redis({
          host: target.host,
          port: target.port,
          password: target.password,
          ...options,
        });
      }

      this.queueClient.on('connect', () => {
        this.isQueueHealthy = true;
        this.logger.log(`📦 Connected to Redis Queue at ${displayEndpoint}`);
      });

      this.queueClient.on('error', (err) => {
        this.isQueueHealthy = false;
        this.logger.warn(`Redis Queue connection notice: ${err.message}`);
      });

      this.queueClient.on('close', () => {
        this.isQueueHealthy = false;
      });

      await this.queueClient.connect().catch((err) => {
        this.isQueueHealthy = false;
        this.logger.warn(
          `Redis Queue not accessible at startup (${err.message}) at ${displayEndpoint}.`,
        );
      });
    } catch (err: any) {
      this.isQueueHealthy = false;
      this.logger.error(`Redis Queue initialization failed: ${err.message}`);
    }
  }

  async onModuleDestroy() {
    const disconnects: Promise<any>[] = [];

    if (this.cacheClient) {
      disconnects.push(
        this.cacheClient.quit().catch(() => this.cacheClient?.disconnect()),
      );
    }
    if (this.queueClient) {
      disconnects.push(
        this.queueClient.quit().catch(() => this.queueClient?.disconnect()),
      );
    }

    await Promise.allSettled(disconnects);
    this.isCacheHealthy = false;
    this.isQueueHealthy = false;
  }

  /**
   * Returns dedicated ioredis client for Redis Cache.
   */
  getCacheClient(): Redis | null {
    return this.cacheClient;
  }

  /**
   * Returns dedicated ioredis client for Redis Queue (BullMQ broker).
   */
  getQueueClient(): Redis | null {
    return this.queueClient;
  }

  /**
   * Returns connection options formatted for BullMQ Queue and Worker constructors.
   */
  getQueueConnectionOptions(): RedisOptions {
    const target = this.resolveQueueTarget();
    if (target.url) {
      try {
        const parsed = new URL(target.url);
        return {
          host: parsed.hostname,
          port: Number(parsed.port) || 6379,
          username: parsed.username || undefined,
          password: parsed.password || undefined,
          maxRetriesPerRequest: null,
        };
      } catch {
        // Fallback to default if URL parsing fails
      }
    }

    return {
      host: target.host,
      port: target.port,
      password: target.password || undefined,
      maxRetriesPerRequest: null, // Required by BullMQ
    };
  }

  /**
   * Real ping on Redis Cache (Port 6379).
   */
  async pingCache(): Promise<boolean> {
    if (!this.cacheClient || !this.isCacheHealthy) return false;
    try {
      const pong = await this.cacheClient.ping();
      return pong === 'PONG';
    } catch {
      return false;
    }
  }

  /**
   * Real ping on Redis Queue (Port 6380).
   */
  async pingQueue(): Promise<boolean> {
    if (!this.queueClient || !this.isQueueHealthy) return false;
    try {
      const pong = await this.queueClient.ping();
      return pong === 'PONG';
    } catch {
      return false;
    }
  }

  /**
   * Legacy and standard cache helper methods.
   */
  async get<T = any>(key: string): Promise<T | null> {
    if (this.isCacheHealthy && this.cacheClient) {
      try {
        const raw = await this.cacheClient.get(key);
        if (!raw) {
          this.metrics?.recordCacheMiss();
          return null;
        }
        this.metrics?.recordCacheHit();
        return JSON.parse(raw) as T;
      } catch (err) {
        this.metrics?.recordCacheMiss();
        this.metrics?.recordCacheError();
        this.logger.error(
          `Error reading from Redis Cache [${key}]: ${(err as Error).message}`,
        );
      }
    }

    // Controlled fallback for test mode only
    if (this.configService.get('NODE_ENV') === 'production') {
      return null;
    }

    const entry = this.inMemoryFallback.get(key);
    if (!entry) {
      this.metrics?.recordCacheMiss();
      return null;
    }
    if (entry.expiresAt && Date.now() > entry.expiresAt) {
      this.inMemoryFallback.delete(key);
      this.metrics?.recordCacheMiss();
      return null;
    }
    try {
      this.metrics?.recordCacheHit();
      return JSON.parse(entry.value) as T;
    } catch {
      this.metrics?.recordCacheHit();
      return entry.value as unknown as T;
    }
  }

  async set(key: string, value: any, ttlSeconds?: number): Promise<void> {
    const serialized = JSON.stringify(value);

    if (this.isCacheHealthy && this.cacheClient) {
      try {
        if (ttlSeconds && ttlSeconds > 0) {
          await this.cacheClient.set(key, serialized, 'EX', ttlSeconds);
        } else {
          await this.cacheClient.set(key, serialized);
        }
        this.metrics?.recordCacheWrite();
        return;
      } catch (err) {
        this.metrics?.recordCacheError();
        this.logger.error(
          `Error writing to Redis Cache [${key}]: ${(err as Error).message}`,
        );
      }
    }

    if (this.configService.get('NODE_ENV') === 'production') {
      return;
    }

    const expiresAt =
      ttlSeconds && ttlSeconds > 0 ? Date.now() + ttlSeconds * 1000 : undefined;
    if (
      !this.inMemoryFallback.has(key) &&
      this.inMemoryFallback.size >= this.maxInMemoryFallbackKeys
    ) {
      const now = Date.now();
      for (const [k, entry] of this.inMemoryFallback.entries()) {
        if (entry.expiresAt && now >= entry.expiresAt) {
          this.inMemoryFallback.delete(k);
        }
      }
      if (this.inMemoryFallback.size >= this.maxInMemoryFallbackKeys) {
        const oldestKey = this.inMemoryFallback.keys().next().value;
        if (oldestKey !== undefined) {
          this.inMemoryFallback.delete(oldestKey);
        }
      }
    }
    this.inMemoryFallback.set(key, { value: serialized, expiresAt });
  }

  /**
   * Cache-Aside helper with in-process Request Coalescing (single-flight)
   * and TTL Jitter to prevent Cache Stampede and Cache Avalanche.
   */
  async getOrSet<T>(
    key: string,
    ttlSeconds: number,
    factory: () => Promise<T>,
    options?: { jitterSeconds?: number },
  ): Promise<T> {
    const cached = await this.get<T>(key);
    if (cached !== null && cached !== undefined) {
      return cached;
    }

    const existingInFlight = this.inFlightGets.get(key) as
      Promise<T> | undefined;
    if (existingInFlight) {
      return existingInFlight;
    }

    const promise = (async () => {
      try {
        const value = await factory();
        if (value !== undefined) {
          const maxJitter =
            options?.jitterSeconds ??
            (ttlSeconds >= 10
              ? Math.min(5, Math.max(1, Math.floor(ttlSeconds * 0.1)))
              : 0);
          const jitter =
            maxJitter > 0 ? Math.floor(Math.random() * (maxJitter + 1)) : 0;
          await this.set(key, value, ttlSeconds + jitter);
        }
        return value;
      } finally {
        this.inFlightGets.delete(key);
      }
    })();

    this.inFlightGets.set(key, promise);
    return promise;
  }

  async del(key: string): Promise<void> {
    if (this.isCacheHealthy && this.cacheClient) {
      try {
        await this.cacheClient.del(key);
      } catch (err) {
        this.logger.error(
          `Error deleting from Redis Cache [${key}]: ${(err as Error).message}`,
        );
      }
    }
    this.inMemoryFallback.delete(key);
    this.inMemoryRateLimits.delete(key);
  }

  /**
   * Deletes all cache keys matching a glob pattern using non-blocking SCAN.
   */
  async delByPattern(pattern: string): Promise<void> {
    if (this.isCacheHealthy && this.cacheClient) {
      try {
        let cursor = '0';
        do {
          const [nextCursor, keys] = await this.cacheClient.scan(
            cursor,
            'MATCH',
            pattern,
            'COUNT',
            100,
          );
          cursor = nextCursor;
          if (keys.length > 0) {
            await this.cacheClient.del(...keys);
          }
        } while (cursor !== '0');
      } catch (err) {
        this.logger.error(
          `Error deleting pattern [${pattern}] from Redis Cache: ${(err as Error).message}`,
        );
      }
    }

    const regex = new RegExp(
      '^' +
        pattern.replace(/[.+^${}()|[\]\\]/g, '\\$&').replace(/\*/g, '.*') +
        '$',
    );
    for (const k of this.inMemoryFallback.keys()) {
      if (regex.test(k)) {
        this.inMemoryFallback.delete(k);
      }
    }
  }

  /**
   * Atomically sets a key only if it does not already exist, with a mandatory TTL.
   * Returns true if the key was created, false if it already existed.
   */
  async setIfNotExists(
    key: string,
    value: string,
    ttlSeconds: number,
  ): Promise<boolean> {
    const safeTtl = Math.max(1, Math.floor(ttlSeconds));
    if (this.isCacheHealthy && this.cacheClient) {
      try {
        const res = await this.cacheClient.set(key, value, 'EX', safeTtl, 'NX');
        return res === 'OK';
      } catch (err) {
        this.logger.warn(
          `Error executing SET NX EX on Redis Cache [${key}]: ${(err as Error).message}`,
        );
      }
    }

    const now = Date.now();
    const existing = this.inMemoryFallback.get(key);
    if (existing && (!existing.expiresAt || now < existing.expiresAt)) {
      return false;
    }
    this.inMemoryFallback.set(key, {
      value: JSON.stringify(value),
      expiresAt: now + safeTtl * 1000,
    });
    return true;
  }

  async incr(key: string): Promise<number> {
    if (this.isCacheHealthy && this.cacheClient) {
      try {
        return await this.cacheClient.incr(key);
      } catch (err) {
        this.logger.error(
          `Error incrementing Redis Cache [${key}]: ${(err as Error).message}`,
        );
      }
    }

    const current = (await this.get<number>(key)) || 0;
    const next = current + 1;
    await this.set(key, next);
    return next;
  }

  async checkRateLimit(
    key: string,
    maxRequests: number,
    windowSeconds: number,
  ): Promise<{ allowed: boolean; remaining: number; resetSeconds: number }> {
    const safeWindow = Math.max(1, Math.floor(windowSeconds));

    if (this.isCacheHealthy && this.cacheClient) {
      try {
        const result = (await this.cacheClient.eval(
          RedisService.RATE_LIMIT_LUA_SCRIPT,
          1,
          key,
          String(safeWindow),
        )) as [number | string, number | string];

        const current = Number(result?.[0] ?? 1);
        const ttl = Number(result?.[1] ?? safeWindow);
        const resetSeconds = ttl > 0 ? ttl : safeWindow;
        const allowed = current <= maxRequests;
        const remaining = Math.max(0, maxRequests - current);
        return { allowed, remaining, resetSeconds };
      } catch (err) {
        this.logger.warn(
          `Atomic Redis rate-limit failed for [${key}], using bounded in-memory fallback: ${(err as Error).message}`,
        );
      }
    }

    // Bounded local fallback so rate limiting degrades safely even when Redis is temporarily unreachable
    const now = Date.now();
    const existing = this.inMemoryRateLimits.get(key);

    if (!existing || now >= existing.expiresAt) {
      if (this.inMemoryRateLimits.size >= this.maxInMemoryRateLimitKeys) {
        // Evict expired entries first, then oldest entry if still full
        for (const [k, entry] of this.inMemoryRateLimits.entries()) {
          if (now >= entry.expiresAt) {
            this.inMemoryRateLimits.delete(k);
          }
        }
        if (this.inMemoryRateLimits.size >= this.maxInMemoryRateLimitKeys) {
          const firstKey = this.inMemoryRateLimits.keys().next().value;
          if (firstKey !== undefined) {
            this.inMemoryRateLimits.delete(firstKey);
          }
        }
      }

      const expiresAt = now + safeWindow * 1000;
      this.inMemoryRateLimits.set(key, { count: 1, expiresAt });
      return {
        allowed: 1 <= maxRequests,
        remaining: Math.max(0, maxRequests - 1),
        resetSeconds: safeWindow,
      };
    }

    existing.count += 1;
    const resetSeconds = Math.max(
      1,
      Math.ceil((existing.expiresAt - now) / 1000),
    );
    return {
      allowed: existing.count <= maxRequests,
      remaining: Math.max(0, maxRequests - existing.count),
      resetSeconds,
    };
  }

  isRedisConnected(): boolean {
    return this.isCacheHealthy;
  }

  isCacheClientConnected(): boolean {
    return this.isCacheHealthy;
  }

  isQueueClientConnected(): boolean {
    return this.isQueueHealthy;
  }

  /**
   * Acquires a distributed lock via Redis SET NX EX.
   * Returns an ownership lock token if acquired, or null if already locked.
   */
  async acquireLock(key: string, ttlSeconds: number): Promise<string | null> {
    const token = crypto.randomUUID();
    const lockKey = `lock:${key}`;

    if (this.isCacheHealthy && this.cacheClient) {
      try {
        const result = await this.cacheClient.set(
          lockKey,
          token,
          'EX',
          ttlSeconds,
          'NX',
        );
        return result === 'OK' ? token : null;
      } catch (err) {
        this.logger.warn(
          `Error acquiring Redis lock [${lockKey}]: ${(err as Error).message}`,
        );
      }
    }

    if (this.configService.get('NODE_ENV') === 'production') {
      return null;
    }

    const existing = this.inMemoryFallback.get(lockKey);
    if (existing && (!existing.expiresAt || Date.now() < existing.expiresAt)) {
      return null;
    }

    this.inMemoryFallback.set(lockKey, {
      value: token,
      expiresAt: Date.now() + ttlSeconds * 1000,
    });
    return token;
  }

  /**
   * Releases a distributed lock only if the caller owns the matching token.
   */
  async releaseLock(key: string, token: string): Promise<void> {
    const lockKey = `lock:${key}`;

    if (this.isCacheHealthy && this.cacheClient) {
      try {
        const luaScript = `
          if redis.call("get", KEYS[1]) == ARGV[1] then
            return redis.call("del", KEYS[1])
          else
            return 0
          end
        `;
        await this.cacheClient.eval(luaScript, 1, lockKey, token);
        return;
      } catch (err) {
        this.logger.warn(
          `Error releasing Redis lock [${lockKey}]: ${(err as Error).message}`,
        );
      }
    }

    const existing = this.inMemoryFallback.get(lockKey);
    if (existing && existing.value === token) {
      this.inMemoryFallback.delete(lockKey);
    }
  }

  /**
   * Publishes a real-time event message to a Redis Pub/Sub channel.
   */
  async publish(channel: string, message: string): Promise<void> {
    if (this.isCacheHealthy && this.cacheClient) {
      try {
        await this.cacheClient.publish(channel, message);
      } catch (err) {
        this.logger.warn(
          `Error publishing to Redis channel [${channel}]: ${(err as Error).message}`,
        );
      }
    }
  }

  /**
   * Creates a dedicated subscriber ioredis client for Pub/Sub listeners (SSE / WebSocket).
   */
  createSubscriber(): Redis | null {
    if (!this.isCacheHealthy || !this.cacheClient) {
      return null;
    }
    try {
      const subscriber = this.cacheClient.duplicate();
      subscriber.on('error', (err) => {
        this.logger.warn(
          `Redis Pub/Sub subscriber error: ${err?.message || err}`,
        );
      });
      return subscriber;
    } catch (err: any) {
      this.logger.warn(
        `Failed to create Redis Pub/Sub subscriber: ${err?.message || err}`,
      );
      return null;
    }
  }
}
