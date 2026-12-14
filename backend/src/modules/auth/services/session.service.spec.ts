import { Test, TestingModule } from '@nestjs/testing';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { ForbiddenException, UnauthorizedException } from '@nestjs/common';
import { SessionService } from './session.service';
import { PrismaService } from '../../../core/database/prisma.service';
import { SecurityAuditService } from '../../../core/security/security-audit.service';

describe('SessionService', () => {
  let service: SessionService;

  const mockPrisma = {
    userSession: {
      create: jest.fn(),
      findFirst: jest.fn(),
      update: jest.fn(),
      updateMany: jest.fn(),
      findMany: jest.fn(),
    },
  };

  const mockJwtService = {
    sign: jest.fn().mockReturnValue('mock.jwt.signed.access.token'),
  };

  const mockConfigService = {
    get: jest.fn((key: string, defaultValue?: string) => {
      if (key === 'JWT_ACCESS_SECRET')
        return 'test_super_secret_access_jwt_key_12345';
      return defaultValue;
    }),
  };

  const mockSecurityAudit = {
    logEvent: jest.fn().mockResolvedValue(undefined),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        SessionService,
        { provide: PrismaService, useValue: mockPrisma },
        { provide: JwtService, useValue: mockJwtService },
        { provide: ConfigService, useValue: mockConfigService },
        { provide: SecurityAuditService, useValue: mockSecurityAudit },
      ],
    }).compile();

    service = module.get<SessionService>(SessionService);
    jest.clearAllMocks();
  });

  describe('createSession', () => {
    it('should mint signed JWT with issuer/audience and persist session with familyId', async () => {
      mockPrisma.userSession.create.mockResolvedValue({
        id: 'session-uuid-1',
        userId: 'user-uuid-1',
      });

      const result = await service.createSession(
        'user-uuid-1',
        '+201012345678',
        'USER',
        'Mozilla/5.0',
        '127.0.0.1',
      );

      expect(result.accessToken).toBe('mock.jwt.signed.access.token');
      expect(result.refreshToken).toBeDefined();
      expect(result.expiresIn).toBe(900);
      expect(result.sessionId).toBe('session-uuid-1');

      expect(mockJwtService.sign).toHaveBeenCalledWith(
        expect.objectContaining({
          sub: 'user-uuid-1',
          phone: '+201012345678',
          role: 'USER',
        }),
        expect.objectContaining({
          issuer: 'deal-one.eg',
          audience: 'deal-one-mobile',
          expiresIn: '15m',
        }),
      );

      expect(mockPrisma.userSession.create).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({
            userId: 'user-uuid-1',
            familyId: expect.any(String),
            isRevoked: false,
          }),
        }),
      );
    });

    it('should revoke and Redis-denylist oldest active sessions when maxActiveSessionsPerUser is reached', async () => {
      const mockRedis = {
        get: jest.fn().mockResolvedValue(null),
        set: jest.fn().mockResolvedValue(undefined),
        del: jest.fn().mockResolvedValue(undefined),
      };
      const serviceWithRedis = new SessionService(
        mockPrisma as any,
        mockJwtService as any,
        mockConfigService as any,
        mockSecurityAudit as any,
        mockRedis as any,
      );

      mockPrisma.userSession.findMany.mockResolvedValue([
        { id: 'oldest-session-1' },
        { id: 'session-2' },
        { id: 'session-3' },
        { id: 'session-4' },
        { id: 'session-5' },
      ]);
      mockPrisma.userSession.updateMany.mockResolvedValue({ count: 1 });
      mockPrisma.userSession.create.mockResolvedValue({
        id: 'session-new-6',
        userId: 'user-uuid-1',
      });

      await serviceWithRedis.createSession(
        'user-uuid-1',
        '+201012345678',
        'USER',
        'Mozilla/5.0',
        '127.0.0.1',
      );

      expect(mockPrisma.userSession.updateMany).toHaveBeenCalledWith({
        where: { id: { in: ['oldest-session-1'] } },
        data: { isRevoked: true },
      });
      expect(mockRedis.set).toHaveBeenCalledWith(
        'auth:revoked:sid:oldest-session-1',
        '1',
        900,
      );
    });
  });

  describe('rotateRefreshToken & Reuse Detection', () => {
    it('should rotate valid refresh token, revoke old session, and mint new session in same family', async () => {
      const rawToken = 'my_raw_refresh_token_12345';
      const hash = service.hashRefreshToken(rawToken);

      mockPrisma.userSession.findFirst.mockResolvedValue({
        id: 'old-session-id',
        familyId: 'family-100',
        userId: 'user-uuid-1',
        refreshTokenHash: hash,
        isRevoked: false,
        expiresAt: new Date(Date.now() + 1000000),
        userAgent: 'MobileApp',
        ipAddress: '10.0.0.1',
        user: {
          id: 'user-uuid-1',
          phone: '+201012345678',
          isActive: true,
          deletedAt: null,
        },
      });

      // Atomic revocation of old session
      mockPrisma.userSession.updateMany.mockResolvedValue({ count: 1 });
      mockPrisma.userSession.create.mockResolvedValue({
        id: 'new-session-id',
        userId: 'user-uuid-1',
      });

      const rotated = await service.rotateRefreshToken(rawToken);

      expect(rotated.sessionId).toBe('new-session-id');
      expect(mockPrisma.userSession.updateMany).toHaveBeenCalledWith({
        where: { id: 'old-session-id', isRevoked: false },
        data: expect.objectContaining({ isRevoked: true }),
      });
      // Ensure family lineage was preserved
      expect(mockPrisma.userSession.create).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({
            familyId: 'family-100',
          }),
        }),
      );
    });

    it('should DETECT REUSE and revoke all sessions in family when already-revoked token is submitted', async () => {
      const stolenToken = 'stolen_and_already_rotated_token';
      const hash = service.hashRefreshToken(stolenToken);

      mockPrisma.userSession.findFirst.mockResolvedValue({
        id: 'revoked-session-id',
        familyId: 'compromised-family-999',
        userId: 'user-uuid-victim',
        refreshTokenHash: hash,
        isRevoked: true, // ALREADY REVOKED!
        expiresAt: new Date(Date.now() + 1000000),
        user: { id: 'user-uuid-victim', isActive: true },
      });

      mockPrisma.userSession.updateMany.mockResolvedValue({ count: 3 });

      await expect(service.rotateRefreshToken(stolenToken)).rejects.toThrow(
        UnauthorizedException,
      );

      // Verify all sessions in that family were revoked
      expect(mockPrisma.userSession.updateMany).toHaveBeenCalledWith({
        where: {
          userId: 'user-uuid-victim',
          isRevoked: false,
          familyId: 'compromised-family-999',
        },
        data: { isRevoked: true },
      });

      // Verify security alert was logged
      expect(mockSecurityAudit.logEvent).toHaveBeenCalledWith(
        expect.objectContaining({
          action: 'REFRESH_TOKEN_REUSE_DETECTED',
          metadata: expect.objectContaining({
            severity: 'HIGH_SECURITY_ALERT',
            compromisedFamilyId: 'compromised-family-999',
          }),
        }),
      );
    });

    it('should reject when concurrent race occurs (updateMany returns count 0)', async () => {
      const rawToken = 'concurrent_refresh_token';
      const hash = service.hashRefreshToken(rawToken);

      mockPrisma.userSession.findFirst.mockResolvedValue({
        id: 'session-id',
        familyId: 'family-1',
        userId: 'user-1',
        refreshTokenHash: hash,
        isRevoked: false,
        expiresAt: new Date(Date.now() + 100000),
        user: { id: 'user-1', isActive: true },
      });

      // Another request won the race
      mockPrisma.userSession.updateMany.mockResolvedValue({ count: 0 });

      await expect(service.rotateRefreshToken(rawToken)).rejects.toThrow(
        UnauthorizedException,
      );
    });

    it('should allow only ONE concurrent refresh token rotation under Promise.all race', async () => {
      const rawToken = 'parallel_refresh_token_race';
      const hash = service.hashRefreshToken(rawToken);
      let revoked = false;

      mockPrisma.userSession.findFirst.mockResolvedValue({
        id: 'session-race-1',
        familyId: 'family-race-1',
        userId: 'user-race-1',
        refreshTokenHash: hash,
        isRevoked: false,
        expiresAt: new Date(Date.now() + 100000),
        user: { id: 'user-race-1', phone: '+201012345678', isActive: true },
      });

      mockPrisma.userSession.updateMany.mockImplementation(async () => {
        if (!revoked) {
          revoked = true;
          return { count: 1 };
        }
        return { count: 0 };
      });
      mockPrisma.userSession.create.mockResolvedValue({
        id: 'new-rotated-session',
        userId: 'user-race-1',
      });

      const results = await Promise.allSettled(
        Array.from({ length: 5 }, () => service.rotateRefreshToken(rawToken)),
      );

      const fulfilled = results.filter((r) => r.status === 'fulfilled');
      const rejected = results.filter((r) => r.status === 'rejected');

      expect(fulfilled).toHaveLength(1);
      expect(rejected).toHaveLength(4);
    });

    it('should revoke session, denylist sid in Redis, and throw ForbiddenException (ACCOUNT_BANNED) for banned user', async () => {
      const rawToken = 'banned_user_refresh_token';
      const hash = service.hashRefreshToken(rawToken);
      const mockRedis = {
        get: jest.fn().mockResolvedValue(null),
        set: jest.fn().mockResolvedValue(undefined),
        del: jest.fn().mockResolvedValue(undefined),
      };
      const serviceWithRedis = new SessionService(
        mockPrisma as any,
        mockJwtService as any,
        mockConfigService as any,
        mockSecurityAudit as any,
        mockRedis as any,
      );

      mockPrisma.userSession.findFirst.mockResolvedValue({
        id: 'session-banned-1',
        familyId: 'family-banned-1',
        userId: 'user-banned-1',
        refreshTokenHash: hash,
        isRevoked: false,
        expiresAt: new Date(Date.now() + 100000),
        user: {
          id: 'user-banned-1',
          phone: '+201012345678',
          isActive: false,
          deletedAt: null,
          moderationStatus: 'banned',
          bannedAt: new Date(),
          suspendedUntil: null,
        },
      });
      mockPrisma.userSession.update.mockResolvedValue({});

      await expect(
        serviceWithRedis.rotateRefreshToken(rawToken),
      ).rejects.toThrow(ForbiddenException);

      expect(mockPrisma.userSession.update).toHaveBeenCalledWith({
        where: { id: 'session-banned-1' },
        data: { isRevoked: true },
      });
      expect(mockRedis.set).toHaveBeenCalledWith(
        'auth:revoked:sid:session-banned-1',
        '1',
        900,
      );
      expect(mockSecurityAudit.logEvent).toHaveBeenCalledWith(
        expect.objectContaining({
          action: 'REFRESH_TOKEN_REJECTED_BLOCKED_USER',
          metadata: { reason: 'ACCOUNT_BANNED' },
        }),
      );
      expect(mockPrisma.userSession.create).not.toHaveBeenCalled();
    });

    it('should revoke session, denylist sid in Redis, and throw ForbiddenException (ACCOUNT_SUSPENDED) for suspended user', async () => {
      const rawToken = 'suspended_user_refresh_token';
      const hash = service.hashRefreshToken(rawToken);
      const mockRedis = {
        get: jest.fn().mockResolvedValue(null),
        set: jest.fn().mockResolvedValue(undefined),
        del: jest.fn().mockResolvedValue(undefined),
      };
      const serviceWithRedis = new SessionService(
        mockPrisma as any,
        mockJwtService as any,
        mockConfigService as any,
        mockSecurityAudit as any,
        mockRedis as any,
      );

      mockPrisma.userSession.findFirst.mockResolvedValue({
        id: 'session-suspended-1',
        familyId: 'family-suspended-1',
        userId: 'user-suspended-1',
        refreshTokenHash: hash,
        isRevoked: false,
        expiresAt: new Date(Date.now() + 100000),
        user: {
          id: 'user-suspended-1',
          phone: '+201012345678',
          isActive: true,
          deletedAt: null,
          moderationStatus: 'active',
          bannedAt: null,
          suspendedUntil: new Date(Date.now() + 3600 * 1000),
        },
      });
      mockPrisma.userSession.update.mockResolvedValue({});

      await expect(
        serviceWithRedis.rotateRefreshToken(rawToken),
      ).rejects.toThrow(ForbiddenException);

      expect(mockPrisma.userSession.update).toHaveBeenCalledWith({
        where: { id: 'session-suspended-1' },
        data: { isRevoked: true },
      });
      expect(mockRedis.set).toHaveBeenCalledWith(
        'auth:revoked:sid:session-suspended-1',
        '1',
        900,
      );
      expect(mockSecurityAudit.logEvent).toHaveBeenCalledWith(
        expect.objectContaining({
          action: 'REFRESH_TOKEN_REJECTED_BLOCKED_USER',
          metadata: { reason: 'ACCOUNT_SUSPENDED' },
        }),
      );
      expect(mockPrisma.userSession.create).not.toHaveBeenCalled();
    });

    it('should revoke session, denylist sid in Redis, and throw UnauthorizedException for inactive user', async () => {
      const rawToken = 'inactive_user_refresh_token';
      const hash = service.hashRefreshToken(rawToken);
      const mockRedis = {
        get: jest.fn().mockResolvedValue(null),
        set: jest.fn().mockResolvedValue(undefined),
        del: jest.fn().mockResolvedValue(undefined),
      };
      const serviceWithRedis = new SessionService(
        mockPrisma as any,
        mockJwtService as any,
        mockConfigService as any,
        mockSecurityAudit as any,
        mockRedis as any,
      );

      mockPrisma.userSession.findFirst.mockResolvedValue({
        id: 'session-inactive-1',
        familyId: 'family-inactive-1',
        userId: 'user-inactive-1',
        refreshTokenHash: hash,
        isRevoked: false,
        expiresAt: new Date(Date.now() + 100000),
        user: {
          id: 'user-inactive-1',
          phone: '+201012345678',
          isActive: false,
          deletedAt: null,
          moderationStatus: 'active',
          bannedAt: null,
          suspendedUntil: null,
        },
      });
      mockPrisma.userSession.update.mockResolvedValue({});

      await expect(
        serviceWithRedis.rotateRefreshToken(rawToken),
      ).rejects.toThrow(UnauthorizedException);

      expect(mockPrisma.userSession.update).toHaveBeenCalledWith({
        where: { id: 'session-inactive-1' },
        data: { isRevoked: true },
      });
      expect(mockRedis.set).toHaveBeenCalledWith(
        'auth:revoked:sid:session-inactive-1',
        '1',
        900,
      );
    });
  });

  describe('revokeSessionByToken', () => {
    it('should revoke session when caller is authorized owner', async () => {
      const token = 'token-to-revoke';

      mockPrisma.userSession.findFirst.mockResolvedValue({
        id: 'session-to-revoke',
        userId: 'caller-user-id',
      });
      mockPrisma.userSession.update.mockResolvedValue({});

      const result = await service.revokeSessionByToken(
        token,
        'caller-user-id',
      );
      expect(result.success).toBe(true);
      expect(mockPrisma.userSession.update).toHaveBeenCalledWith({
        where: { id: 'session-to-revoke' },
        data: { isRevoked: true },
      });
    });

    it('should reject revocation when session belongs to a different user', async () => {
      const token = 'token-to-revoke';

      mockPrisma.userSession.findFirst.mockResolvedValue({
        id: 'session-belonging-to-other',
        userId: 'different-user-id',
      });

      await expect(
        service.revokeSessionByToken(token, 'malicious-caller-id'),
      ).rejects.toThrow(UnauthorizedException);
    });
  });

  describe('revokeAllUserSessions', () => {
    it('should revoke all active sessions for user', async () => {
      mockPrisma.userSession.updateMany.mockResolvedValue({ count: 4 });

      const result = await service.revokeAllUserSessions('user-uuid-1');
      expect(result.success).toBe(true);
      expect(result.revokedCount).toBe(4);
      expect(mockPrisma.userSession.updateMany).toHaveBeenCalledWith({
        where: { userId: 'user-uuid-1', isRevoked: false },
        data: { isRevoked: true },
      });
    });
  });

  describe('isAccessTokenRevoked (AUTH-003)', () => {
    const createServiceWithRedis = (redisGetImpl: jest.Mock) =>
      new SessionService(
        mockPrisma as any,
        { sign: jest.fn(), verify: jest.fn() } as any,
        { get: jest.fn() } as any,
        mockSecurityAudit as any,
        { get: redisGetImpl } as any,
      );

    it('should check jti, sid, and user_before in parallel and return false when none are revoked', async () => {
      const redisGet = jest.fn().mockResolvedValue(null);
      const s = createServiceWithRedis(redisGet);

      const revoked = await s.isAccessTokenRevoked({
        sub: 'u1',
        sid: 's1',
        jti: 'j1',
        iat: 1000,
      });

      expect(revoked).toBe(false);
      expect(redisGet).toHaveBeenCalledTimes(3);
      expect(redisGet).toHaveBeenCalledWith('auth:revoked:jti:j1');
      expect(redisGet).toHaveBeenCalledWith('auth:revoked:sid:s1');
      expect(redisGet).toHaveBeenCalledWith('auth:revoked:user_before:u1');
    });

    it('should return true when jti is revoked', async () => {
      const redisGet = jest
        .fn()
        .mockImplementation((key: string) =>
          Promise.resolve(key === 'auth:revoked:jti:j1' ? '1' : null),
        );
      const s = createServiceWithRedis(redisGet);

      await expect(
        s.isAccessTokenRevoked({ sub: 'u1', sid: 's1', jti: 'j1', iat: 1000 }),
      ).resolves.toBe(true);
    });

    it('should return true when sid is revoked', async () => {
      const redisGet = jest
        .fn()
        .mockImplementation((key: string) =>
          Promise.resolve(key === 'auth:revoked:sid:s1' ? '1' : null),
        );
      const s = createServiceWithRedis(redisGet);

      await expect(
        s.isAccessTokenRevoked({ sub: 'u1', sid: 's1', jti: 'j1', iat: 1000 }),
      ).resolves.toBe(true);
    });

    it('should return true when iat < user_before and false when iat >= user_before', async () => {
      const redisGet = jest
        .fn()
        .mockImplementation((key: string) =>
          Promise.resolve(key === 'auth:revoked:user_before:u1' ? 2000 : null),
        );
      const s = createServiceWithRedis(redisGet);

      await expect(
        s.isAccessTokenRevoked({ sub: 'u1', iat: 1500 }),
      ).resolves.toBe(true);
      await expect(
        s.isAccessTokenRevoked({ sub: 'u1', iat: 2000 }),
      ).resolves.toBe(false);
    });
  });

  describe('Policy-aware revocation denylist TTL (AUTH-003)', () => {
    it('should use accessTokenTtlMinutes from AuthPolicyService for denylistSessionId, denylistJti, and denylistUserTokensBeforeNow', async () => {
      const mockRedis = {
        get: jest.fn().mockResolvedValue(null),
        set: jest.fn().mockResolvedValue(undefined),
        del: jest.fn().mockResolvedValue(undefined),
      };
      const mockAuthPolicy = {
        getPolicy: jest.fn().mockResolvedValue({
          accessTokenTtlMinutes: 60,
        }),
      };

      const policySessionService = new SessionService(
        mockPrisma as any,
        mockJwtService as any,
        mockConfigService as any,
        mockSecurityAudit as any,
        mockRedis as any,
        mockAuthPolicy as any,
      );

      await policySessionService.denylistSessionId('sid-policy-1');
      await policySessionService.denylistJti('jti-policy-1');
      await policySessionService.denylistUserTokensBeforeNow('user-policy-1');

      expect(mockRedis.set).toHaveBeenCalledWith(
        'auth:revoked:sid:sid-policy-1',
        '1',
        3600,
      );
      expect(mockRedis.set).toHaveBeenCalledWith(
        'auth:revoked:jti:jti-policy-1',
        '1',
        3600,
      );
      expect(mockRedis.set).toHaveBeenCalledWith(
        'auth:revoked:user_before:user-policy-1',
        expect.any(Number),
        3600,
      );
    });

    it('should apply policy accessTokenTtlMinutes across revokeAllUserSessions', async () => {
      const mockRedis = {
        get: jest.fn().mockResolvedValue(null),
        set: jest.fn().mockResolvedValue(undefined),
        del: jest.fn().mockResolvedValue(undefined),
      };
      const mockAuthPolicy = {
        getPolicy: jest.fn().mockResolvedValue({
          accessTokenTtlMinutes: 60,
        }),
      };

      const policySessionService = new SessionService(
        mockPrisma as any,
        mockJwtService as any,
        mockConfigService as any,
        mockSecurityAudit as any,
        mockRedis as any,
        mockAuthPolicy as any,
      );

      mockPrisma.userSession.findMany.mockResolvedValue([{ id: 'sid-a' }]);
      mockPrisma.userSession.updateMany.mockResolvedValue({ count: 1 });

      await policySessionService.revokeAllUserSessions('user-policy-2');

      expect(mockRedis.set).toHaveBeenCalledWith(
        'auth:revoked:sid:sid-a',
        '1',
        3600,
      );
      expect(mockRedis.set).toHaveBeenCalledWith(
        'auth:revoked:user_before:user-policy-2',
        expect.any(Number),
        3600,
      );
    });
  });
});
