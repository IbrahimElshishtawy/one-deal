import {
  Injectable,
  UnauthorizedException,
  ForbiddenException,
  Logger,
  Optional,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import { PrismaService } from '../../../core/database/prisma.service';
import { RedisService } from '../../../core/redis/redis.service';
import { SecurityAuditService } from '../../../core/security/security-audit.service';
import {
  AuthPolicyService,
  isUserBanned,
  isUserSuspended,
} from '../../auth-policy/auth-policy.service';

export interface TokenPair {
  accessToken: string;
  refreshToken: string;
  expiresIn: number;
  tokenType: string;
  sessionId: string;
}

export interface ActiveSessionDto {
  id: string;
  userAgent: string | null;
  ipAddress: string;
  createdAt: Date;
  lastUsedAt: Date;
  expiresAt: Date;
  isCurrent?: boolean;
}

@Injectable()
export class SessionService {
  private readonly logger = new Logger(SessionService.name);
  private readonly accessTokenExpiry = '15m';
  private readonly accessTokenTtlSeconds = 900;
  private readonly refreshTokenExpiryDays = 30;
  private readonly jwtIssuer = 'deal-one.eg';
  private readonly jwtAudience = 'deal-one-mobile';

  constructor(
    private readonly prisma: PrismaService,
    private readonly jwtService: JwtService,
    private readonly configService: ConfigService,
    private readonly securityAudit: SecurityAuditService,
    @Optional() private readonly redis?: RedisService,
    @Optional() private readonly authPolicy?: AuthPolicyService,
  ) {}

  /**
   * Mints an authoritative JWT access token and cryptographic refresh token session.
   */
  async createSession(
    userId: string,
    phone: string,
    role: string = 'USER',
    userAgent?: string,
    ipAddress?: string,
    deviceFingerprint?: string,
    existingFamilyId?: string,
  ): Promise<TokenPair> {
    const accessSecret = this.configService.get<string>('JWT_ACCESS_SECRET');
    if (!accessSecret || accessSecret.length < 16) {
      throw new Error(
        'JWT_ACCESS_SECRET must be at least 16 characters in configuration.',
      );
    }

    const policy = this.authPolicy ? await this.authPolicy.getPolicy() : null;
    const accessTtlMinutes = policy?.accessTokenTtlMinutes ?? 15;
    const accessTtlSeconds = accessTtlMinutes * 60;
    const refreshTtlDays =
      policy?.refreshTokenTtlDays ?? this.refreshTokenExpiryDays;
    const maxSessions = policy?.maxActiveSessionsPerUser ?? 5;

    // Enforce max active sessions per user (evict oldest active sessions if exceeded)
    if (!existingFamilyId && maxSessions > 0) {
      const activeSessions = await this.prisma.userSession.findMany({
        where: {
          userId,
          isRevoked: false,
          expiresAt: { gt: new Date() },
        },
        orderBy: { createdAt: 'asc' },
        select: { id: true },
      });
      if (Array.isArray(activeSessions) && activeSessions.length >= maxSessions) {
        const toRevoke = activeSessions
          .slice(0, activeSessions.length - maxSessions + 1)
          .map((s) => s.id);
        await this.prisma.userSession.updateMany({
          where: { id: { in: toRevoke } },
          data: { isRevoked: true },
        });
        await Promise.all(
          toRevoke.map((sid) => this.denylistSessionId(sid, accessTtlSeconds)),
        );
      }
    }

    // 1. Mint cryptographically secure random Refresh Token (40 bytes hex)
    const rawRefreshToken = crypto.randomBytes(40).toString('hex');
    const refreshTokenHash = this.hashRefreshToken(rawRefreshToken);
    const expiresAt = new Date(
      Date.now() + refreshTtlDays * 24 * 60 * 60 * 1000,
    );
    const familyId = existingFamilyId || crypto.randomUUID();

    // 2. Persist session record
    const session = await this.prisma.userSession.create({
      data: {
        userId,
        familyId,
        refreshTokenHash,
        userAgent: userAgent?.substring(0, 500) || null,
        ipAddress: (ipAddress || '127.0.0.1').substring(0, 50),
        deviceFingerprint: deviceFingerprint?.substring(0, 255) || null,
        isRevoked: false,
        expiresAt,
      },
    });

    // 3. Mint short-lived JWT Access Token bound to session ID (sid) and unique token ID (jti)
    const jti = crypto.randomUUID();
    const accessToken = this.jwtService.sign(
      {
        sub: userId,
        phone,
        role,
        sid: session.id,
        jti,
      },
      {
        secret: accessSecret,
        expiresIn: `${accessTtlMinutes}m`,
        issuer: this.jwtIssuer,
        audience: this.jwtAudience,
      },
    );

    await this.securityAudit.logEvent({
      action: 'SESSION_CREATED',
      actorType: 'user',
      actorId: userId,
      targetEntity: 'UserSession',
      targetId: session.id,
      ipAddress,
      userAgent,
      metadata: { familyId, expiresAt },
    });

    return {
      accessToken,
      refreshToken: rawRefreshToken,
      expiresIn: accessTtlSeconds,
      tokenType: 'Bearer',
      sessionId: session.id,
    };
  }

  /**
   * Rotates refresh token with strict reuse detection and concurrency-safe invalidation.
   */
  async rotateRefreshToken(
    rawRefreshToken: string,
    userAgent?: string,
    ipAddress?: string,
    correlationId?: string,
  ): Promise<TokenPair> {
    if (!rawRefreshToken || typeof rawRefreshToken !== 'string') {
      throw new UnauthorizedException('Refresh token must be provided.');
    }

    const incomingHash = this.hashRefreshToken(rawRefreshToken);

    const session = await this.prisma.userSession.findFirst({
      where: { refreshTokenHash: incomingHash },
      include: { user: true },
    });

    if (!session) {
      await this.securityAudit.logEvent({
        action: 'REFRESH_TOKEN_NOT_FOUND',
        targetEntity: 'UserSession',
        ipAddress,
        userAgent,
        correlationId,
        metadata: { reason: 'UNKNOWN_TOKEN_HASH' },
      });
      throw new UnauthorizedException('Invalid or unrecognized refresh token.');
    }

    // --- CRITICAL REUSE DETECTION ---
    if (session.isRevoked) {
      this.logger.error(
        `🚨 SECURITY ALERT: Refresh token reuse detected for session [${session.id}] (Family: ${session.familyId}, User: ${session.userId})!`,
      );

      // Revoke the entire compromised session family or all sessions for this user
      const activeFamilySessions = await this.prisma.userSession.findMany({
        where: {
          userId: session.userId,
          isRevoked: false,
          ...(session.familyId ? { familyId: session.familyId } : {}),
        },
        select: { id: true },
      });

      await this.prisma.userSession.updateMany({
        where: {
          userId: session.userId,
          isRevoked: false,
          ...(session.familyId ? { familyId: session.familyId } : {}),
        },
        data: { isRevoked: true },
      });

      // Immediately denylist access tokens for the compromised session(s) in Redis
      await this.denylistSessionId(session.id);
      if (Array.isArray(activeFamilySessions)) {
        await Promise.all(
          activeFamilySessions.map((s) => this.denylistSessionId(s.id)),
        );
      }

      await this.securityAudit.logEvent({
        action: 'REFRESH_TOKEN_REUSE_DETECTED',
        actorType: 'user',
        actorId: session.userId,
        targetEntity: 'UserSession',
        targetId: session.id,
        ipAddress,
        userAgent,
        correlationId,
        metadata: {
          severity: 'HIGH_SECURITY_ALERT',
          compromisedFamilyId: session.familyId,
          revokedSessionsCount: 'FAMILY_REVOKED',
        },
      });

      throw new UnauthorizedException(
        'Security violation: Refresh token reuse detected. All active sessions in this family have been terminated. Please log in again.',
      );
    }

    // Check expiration
    if (session.expiresAt <= new Date()) {
      await this.prisma.userSession.update({
        where: { id: session.id },
        data: { isRevoked: true },
      });

      await this.securityAudit.logEvent({
        action: 'REFRESH_TOKEN_EXPIRED',
        actorType: 'user',
        actorId: session.userId,
        targetEntity: 'UserSession',
        targetId: session.id,
        ipAddress,
        userAgent,
        correlationId,
      });

      throw new UnauthorizedException(
        'Refresh token has expired. Please log in again.',
      );
    }

    // Check user account status
    if (!session.user || session.user.deletedAt) {
      await this.prisma.userSession.update({
        where: { id: session.id },
        data: { isRevoked: true },
      });
      await this.denylistSessionId(session.id);
      throw new UnauthorizedException(
        'User account is deactivated or suspended.',
      );
    }

    if (isUserBanned(session.user)) {
      await this.prisma.userSession.update({
        where: { id: session.id },
        data: { isRevoked: true },
      });
      await this.denylistSessionId(session.id);
      await this.securityAudit.logEvent({
        action: 'REFRESH_TOKEN_REJECTED_BLOCKED_USER',
        actorType: 'user',
        actorId: session.userId,
        targetEntity: 'UserSession',
        targetId: session.id,
        ipAddress,
        userAgent,
        correlationId,
        metadata: { reason: 'ACCOUNT_BANNED' },
      });
      throw new ForbiddenException({
        error: 'ACCOUNT_BANNED',
        message: 'This account has been permanently banned.',
      });
    }

    if (isUserSuspended(session.user)) {
      await this.prisma.userSession.update({
        where: { id: session.id },
        data: { isRevoked: true },
      });
      await this.denylistSessionId(session.id);
      await this.securityAudit.logEvent({
        action: 'REFRESH_TOKEN_REJECTED_BLOCKED_USER',
        actorType: 'user',
        actorId: session.userId,
        targetEntity: 'UserSession',
        targetId: session.id,
        ipAddress,
        userAgent,
        correlationId,
        metadata: { reason: 'ACCOUNT_SUSPENDED' },
      });
      throw new ForbiddenException({
        error: 'ACCOUNT_SUSPENDED',
        message: 'This account is currently suspended.',
      });
    }

    if (!session.user.isActive) {
      await this.prisma.userSession.update({
        where: { id: session.id },
        data: { isRevoked: true },
      });
      await this.denylistSessionId(session.id);
      throw new UnauthorizedException(
        'User account is deactivated or suspended.',
      );
    }

    // Concurrency-safe atomic invalidation of the old refresh token
    const updateResult = await this.prisma.userSession.updateMany({
      where: {
        id: session.id,
        isRevoked: false,
      },
      data: {
        isRevoked: true,
        lastUsedAt: new Date(),
      },
    });

    if (updateResult.count === 0) {
      // Another concurrent request rotated this token milliseconds ago!
      await this.securityAudit.logEvent({
        action: 'CONCURRENT_REFRESH_COLLISION',
        actorType: 'user',
        actorId: session.userId,
        targetEntity: 'UserSession',
        targetId: session.id,
        ipAddress,
        userAgent,
        correlationId,
      });
      throw new UnauthorizedException(
        'Concurrent refresh conflict. Please sign in again.',
      );
    }

    // Issue rotated token pair linked to the same session family
    const newTokens = await this.createSession(
      session.user.id,
      session.user.phone,
      'USER',
      userAgent || session.userAgent || undefined,
      ipAddress || session.ipAddress,
      session.deviceFingerprint || undefined,
      session.familyId || session.id,
    );

    await this.securityAudit.logEvent({
      action: 'REFRESH_TOKEN_ROTATED',
      actorType: 'user',
      actorId: session.userId,
      targetEntity: 'UserSession',
      targetId: newTokens.sessionId,
      ipAddress,
      userAgent,
      correlationId,
      metadata: {
        previousSessionId: session.id,
        familyId: session.familyId,
      },
    });

    return newTokens;
  }

  /**
   * Revokes an active session by refresh token and denylists associated access tokens in Redis.
   */
  async revokeSessionByToken(
    rawRefreshToken: string,
    authenticatedUserId?: string,
    correlationId?: string,
    rawAccessToken?: string,
  ): Promise<{ success: boolean; message: string }> {
    if (rawAccessToken) {
      await this.denylistRawAccessToken(rawAccessToken);
    }

    const hash = this.hashRefreshToken(rawRefreshToken);

    const session = await this.prisma.userSession.findFirst({
      where: { refreshTokenHash: hash },
    });

    if (!session) {
      return {
        success: true,
        message: 'Session already terminated or not found.',
      };
    }

    // Strict ownership verification
    if (authenticatedUserId && session.userId !== authenticatedUserId) {
      await this.securityAudit.logEvent({
        action: 'UNAUTHORIZED_SESSION_REVOCATION_ATTEMPT',
        actorType: 'user',
        actorId: authenticatedUserId,
        targetEntity: 'UserSession',
        targetId: session.id,
        correlationId,
        metadata: { ownerUserId: session.userId },
      });
      throw new UnauthorizedException(
        'You cannot revoke a session that does not belong to you.',
      );
    }

    await this.prisma.userSession.update({
      where: { id: session.id },
      data: { isRevoked: true },
    });

    // Immediately denylist the session's access tokens in Redis until expiration
    await this.denylistSessionId(session.id);

    await this.securityAudit.logEvent({
      action: 'SESSION_REVOKED',
      actorType: 'user',
      actorId: session.userId,
      targetEntity: 'UserSession',
      targetId: session.id,
      correlationId,
    });

    return {
      success: true,
      message: 'Active session revoked successfully.',
    };
  }

  /**
   * Revokes all active sessions belonging to the user and invalidates all existing access tokens.
   */
  async revokeAllUserSessions(
    userId: string,
    correlationId?: string,
  ): Promise<{ success: boolean; revokedCount: number }> {
    const activeSessions = this.prisma.userSession.findMany
      ? await this.prisma.userSession.findMany({
          where: { userId, isRevoked: false },
          select: { id: true },
        })
      : [];

    const result = await this.prisma.userSession.updateMany({
      where: {
        userId,
        isRevoked: false,
      },
      data: { isRevoked: true },
    });

    if (Array.isArray(activeSessions) && activeSessions.length > 0) {
      await Promise.all(
        activeSessions.map((s) => this.denylistSessionId(s.id)),
      );
    }

    // Mark all access tokens issued strictly before this second as revoked in Redis
    await this.denylistUserTokensBeforeNow(userId);

    await this.securityAudit.logEvent({
      action: 'ALL_USER_SESSIONS_REVOKED',
      actorType: 'user',
      actorId: userId,
      targetEntity: 'User',
      targetId: userId,
      correlationId,
      metadata: { revokedCount: result.count },
    });

    return {
      success: true,
      revokedCount: result.count,
    };
  }

  /**
   * Revokes all active sessions belonging to the user except the current session (if known),
   * and denylists those revoked sessions' access tokens in Redis while preserving the current device.
   */
  async revokeOtherUserSessions(
    userId: string,
    currentSessionId?: string,
    correlationId?: string,
  ): Promise<{ success: boolean; revokedCount: number }> {
    const otherSessions = await this.prisma.userSession.findMany({
      where: {
        userId,
        isRevoked: false,
        ...(currentSessionId ? { id: { not: currentSessionId } } : {}),
      },
      select: { id: true },
    });

    const result = await this.prisma.userSession.updateMany({
      where: {
        userId,
        isRevoked: false,
        ...(currentSessionId ? { id: { not: currentSessionId } } : {}),
      },
      data: { isRevoked: true },
    });

    if (Array.isArray(otherSessions)) {
      await Promise.all(otherSessions.map((s) => this.denylistSessionId(s.id)));
    }

    await this.securityAudit.logEvent({
      action: 'OTHER_USER_SESSIONS_REVOKED',
      actorType: 'user',
      actorId: userId,
      targetEntity: 'User',
      targetId: userId,
      correlationId,
      metadata: {
        excludedSessionId: currentSessionId ?? null,
        revokedCount: result.count,
      },
    });

    return {
      success: true,
      revokedCount: result.count,
    };
  }

  private async resolveAccessTokenTtlSeconds(): Promise<number> {
    const policy = this.authPolicy ? await this.authPolicy.getPolicy() : null;
    const accessTtlMinutes = policy?.accessTokenTtlMinutes;
    if (typeof accessTtlMinutes === 'number' && accessTtlMinutes > 0) {
      return accessTtlMinutes * 60;
    }
    return this.accessTokenTtlSeconds;
  }

  /**
   * Denylists a session ID in Redis for the maximum access-token lifetime.
   */
  async denylistSessionId(
    sessionId: string,
    ttlSeconds?: number,
  ): Promise<void> {
    if (!sessionId || !this.redis) return;
    const effectiveTtl =
      ttlSeconds ?? (await this.resolveAccessTokenTtlSeconds());
    await this.redis.set(
      `auth:revoked:sid:${sessionId}`,
      '1',
      Math.max(1, effectiveTtl),
    );
  }

  /**
   * Denylists a specific JWT JTI in Redis until its expiration.
   */
  async denylistJti(jti: string, ttlSeconds?: number): Promise<void> {
    if (!jti || !this.redis) return;
    const effectiveTtl =
      ttlSeconds ?? (await this.resolveAccessTokenTtlSeconds());
    await this.redis.set(
      `auth:revoked:jti:${jti}`,
      '1',
      Math.max(1, effectiveTtl),
    );
  }

  /**
   * Denylists all access tokens issued for a user at or before the current timestamp.
   */
  async denylistUserTokensBeforeNow(
    userId: string,
    ttlSeconds?: number,
  ): Promise<void> {
    if (!userId || !this.redis) return;
    const effectiveTtl =
      ttlSeconds ?? (await this.resolveAccessTokenTtlSeconds());
    const nowEpoch = Math.floor(Date.now() / 1000);
    await this.redis.set(
      `auth:revoked:user_before:${userId}`,
      nowEpoch,
      Math.max(1, effectiveTtl),
    );
  }

  /**
   * Safely verifies and denylists a raw Bearer access token (by jti and sid) until its exp.
   */
  async denylistRawAccessToken(rawAccessToken: string): Promise<void> {
    if (!rawAccessToken || !this.redis) return;
    const accessSecret = this.configService.get<string>('JWT_ACCESS_SECRET');
    if (!accessSecret) return;

    try {
      const payload = this.jwtService.verify<{
        jti?: string;
        sid?: string;
        exp?: number;
      }>(rawAccessToken, {
        secret: accessSecret,
        issuer: this.jwtIssuer,
        audience: this.jwtAudience,
      });

      const nowEpoch = Math.floor(Date.now() / 1000);
      const remainingTtl = payload.exp
        ? Math.max(1, payload.exp - nowEpoch)
        : await this.resolveAccessTokenTtlSeconds();

      if (payload.jti) {
        await this.denylistJti(payload.jti, remainingTtl);
      }
      if (payload.sid) {
        await this.denylistSessionId(payload.sid, remainingTtl);
      }
    } catch {
      // Token is already expired or invalid; no denylist action required.
    }
  }

  /**
   * Checks whether an access token payload has been revoked in Redis.
   */
  async isAccessTokenRevoked(payload: {
    sub: string;
    sid?: string;
    jti?: string;
    iat?: number;
  }): Promise<boolean> {
    if (!this.redis) return false;

    const [jtiRevoked, sidRevoked, revokedBefore] = await Promise.all([
      payload.jti
        ? this.redis.get(`auth:revoked:jti:${payload.jti}`)
        : Promise.resolve(null),
      payload.sid
        ? this.redis.get(`auth:revoked:sid:${payload.sid}`)
        : Promise.resolve(null),
      payload.sub
        ? this.redis.get<number>(`auth:revoked:user_before:${payload.sub}`)
        : Promise.resolve(null),
    ]);

    if (jtiRevoked || sidRevoked) {
      return true;
    }

    if (
      typeof revokedBefore === 'number' &&
      (payload.iat ?? 0) < revokedBefore
    ) {
      return true;
    }

    return false;
  }

  /**
   * Retrieves active, non-expired sessions for the authenticated user.
   */
  async getUserActiveSessions(
    userId: string,
    currentSessionId?: string,
  ): Promise<ActiveSessionDto[]> {
    const sessions = await this.prisma.userSession.findMany({
      where: {
        userId,
        isRevoked: false,
        expiresAt: { gt: new Date() },
      },
      orderBy: { lastUsedAt: 'desc' },
      select: {
        id: true,
        userAgent: true,
        ipAddress: true,
        createdAt: true,
        lastUsedAt: true,
        expiresAt: true,
      },
    });

    return sessions.map((session) => ({
      ...session,
      isCurrent: Boolean(currentSessionId && session.id === currentSessionId),
    }));
  }

  /**
   * Revokes a single session strictly owned by `userId` and denylists its access token.
   * Returns false if the session does not exist or belongs to another user.
   */
  async revokeUserSessionById(
    userId: string,
    sessionId: string,
  ): Promise<boolean> {
    const existing = await this.prisma.userSession.findFirst({
      where: { id: sessionId, userId, isRevoked: false },
      select: { id: true },
    });
    if (!existing) return false;

    await this.prisma.userSession.update({
      where: { id: sessionId },
      data: { isRevoked: true },
    });

    await this.denylistSessionId(sessionId);

    this.securityAudit
      .logEvent({
        action: 'SESSION_REVOKED_INDIVIDUAL',
        targetEntity: 'UserSession',
        targetId: sessionId,
        actorId: userId,
        actorType: 'user',
      })
      .catch(() => undefined);

    return true;
  }

  /**
   * Computes SHA-256 hash of refresh token.
   */
  hashRefreshToken(token: string): string {
    return crypto.createHash('sha256').update(token).digest('hex');
  }
}
