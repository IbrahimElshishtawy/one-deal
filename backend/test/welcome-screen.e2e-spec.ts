import { Test, TestingModule } from '@nestjs/testing';
import {
  FastifyAdapter,
  NestFastifyApplication,
} from '@nestjs/platform-fastify';
import { ValidationPipe } from '@nestjs/common';
import * as jwt from 'jsonwebtoken';
import * as crypto from 'crypto';
import { AppModule } from '../src/app.module';
import { PrismaService } from '../src/core/database/prisma.service';
import { HttpExceptionFilter } from '../src/core/filters/http-exception.filter';
import { TransformInterceptor } from '../src/core/interceptors/transform.interceptor';

// Minimal valid 1x1 transparent PNG
const VALID_1X1_PNG = Buffer.from(
  '89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c4890000000a49444154789c63000100000500010d0a2db40000000049454e44ae426082',
  'hex',
);

describe('Welcome Screen Complete E2E Integration', () => {
  let app: NestFastifyApplication;
  let prisma: PrismaService;

  const testSlug = `e2e-welcome-${Date.now()}`;
  let adminRoleId: number;
  let readOnlyRoleId: number;
  const adminStaffId = crypto.randomUUID();
  const readOnlyStaffId = crypto.randomUUID();

  let adminToken: string;
  let readOnlyToken: string;
  let expiredToken: string;

  const signAdminJwt = (
    staffId: string,
    roleId: number,
    roleName: string,
    expiresIn: string | number = '15m',
  ) => {
    const secret =
      process.env.ADMIN_JWT_ACCESS_SECRET ||
      process.env.JWT_ACCESS_SECRET ||
      'dev-secret';
    return jwt.sign(
      {
        sub: staffId,
        actorType: 'staff',
        email: `${roleName}@e2e.dealone.eg`,
        roleId,
        role: roleName,
        mfa: true,
        sid: crypto.randomUUID(),
        jti: crypto.randomUUID(),
      },
      secret,
      {
        issuer: 'deal-one.eg',
        audience: 'deal-one-admin',
        expiresIn: expiresIn as jwt.SignOptions['expiresIn'],
      },
    );
  };

  beforeAll(async () => {
    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();

    const adapter = new FastifyAdapter();
    adapter
      .getInstance()
      .addContentTypeParser(
        ['image/jpeg', 'image/png', 'image/webp'],
        { parseAs: 'buffer', bodyLimit: 6 * 1024 * 1024 },
        (_req, body, done) => done(null, body),
      );

    app = moduleFixture.createNestApplication<NestFastifyApplication>(adapter);
    app.useGlobalPipes(
      new ValidationPipe({
        whitelist: true,
        forbidNonWhitelisted: true,
        transform: true,
        transformOptions: { enableImplicitConversion: true },
      }),
    );
    app.useGlobalFilters(new HttpExceptionFilter());
    app.useGlobalInterceptors(new TransformInterceptor());
    app.setGlobalPrefix('api/v1');

    await app.init();
    await app.getHttpAdapter().getInstance().ready();

    prisma = app.get(PrismaService);

    const adminRole = await prisma.staffRole.create({
      data: {
        name: `e2e_welcome_admin_${Date.now()}`,
        permissions: [
          'mobile_config.read',
          'mobile_config.update',
          'mobile_config.publish',
        ],
      },
    });
    const readOnlyRole = await prisma.staffRole.create({
      data: {
        name: `e2e_welcome_ro_${Date.now()}`,
        permissions: ['mobile_config.read'],
      },
    });
    adminRoleId = adminRole.id;
    readOnlyRoleId = readOnlyRole.id;

    await prisma.staffUser.createMany({
      data: [
        {
          id: adminStaffId,
          email: `admin_${Date.now()}@e2e.dealone.eg`,
          passwordHash: 'not-used-in-jwt-test',
          fullName: 'E2E Admin',
          roleId: adminRoleId,
          status: 'active',
        },
        {
          id: readOnlyStaffId,
          email: `ro_${Date.now()}@e2e.dealone.eg`,
          passwordHash: 'not-used-in-jwt-test',
          fullName: 'E2E Viewer',
          roleId: readOnlyRoleId,
          status: 'active',
        },
      ],
    });

    adminToken = signAdminJwt(adminStaffId, adminRoleId, 'welcome_admin');
    readOnlyToken = signAdminJwt(readOnlyStaffId, readOnlyRoleId, 'welcome_ro');
    expiredToken = signAdminJwt(adminStaffId, adminRoleId, 'welcome_admin', -10);
  }, 30_000);

  afterAll(async () => {
    if (prisma) {
      await prisma.welcomeScreen.deleteMany({ where: { slug: testSlug } });
      await prisma.staffUser.deleteMany({
        where: { id: { in: [adminStaffId, readOnlyStaffId] } },
      });
      await prisma.staffRole.deleteMany({
        where: { id: { in: [adminRoleId, readOnlyRoleId] } },
      });
    }
    if (app) {
      await app.close();
    }
  });

  it('enforces public access without auth and protects admin endpoints against missing/expired/insufficient tokens', async () => {
    // Public access works without Authorization header
    const pubRes = await app.inject({
      method: 'GET',
      url: '/api/v1/welcome-screen',
    });
    expect(pubRes.statusCode).toBe(200);
    expect(pubRes.headers.etag).toBeDefined();

    // Unauthenticated admin request rejected
    const noAuthRes = await app.inject({
      method: 'GET',
      url: `/api/v1/admin/welcome-screen?slug=${testSlug}`,
    });
    expect(noAuthRes.statusCode).toBe(401);

    // Expired token rejected
    const expiredRes = await app.inject({
      method: 'GET',
      url: `/api/v1/admin/welcome-screen?slug=${testSlug}`,
      headers: { authorization: `Bearer ${expiredToken}` },
    });
    expect(expiredRes.statusCode).toBe(401);

    // Read-only admin can read but cannot create or publish
    const roRead = await app.inject({
      method: 'GET',
      url: `/api/v1/admin/welcome-screen?slug=${testSlug}`,
      headers: { authorization: `Bearer ${readOnlyToken}` },
    });
    expect(roRead.statusCode).toBe(200);

    const roWrite = await app.inject({
      method: 'POST',
      url: '/api/v1/admin/welcome-screen/components',
      headers: { authorization: `Bearer ${readOnlyToken}` },
      payload: { slug: testSlug, type: 'HEADER', titleEn: 'Blocked' },
    });
    expect(roWrite.statusCode).toBe(403);
  });

  it('executes the complete Admin -> Upload -> Edit -> Reorder -> Publish -> Public -> Disable -> Republish lifecycle', async () => {
    // 1. Create two components in draft
    const createA = await app.inject({
      method: 'POST',
      url: '/api/v1/admin/welcome-screen/components',
      headers: { authorization: `Bearer ${adminToken}` },
      payload: {
        slug: testSlug,
        stableKey: 'e2e-header',
        type: 'HEADER',
        titleEn: 'Deal One E2E',
        titleAr: 'ديل ون',
      },
    });
    expect(createA.statusCode).toBe(201);
    const compA = createA.json().data;

    const createB = await app.inject({
      method: 'POST',
      url: '/api/v1/admin/welcome-screen/components',
      headers: { authorization: `Bearer ${adminToken}` },
      payload: {
        slug: testSlug,
        stableKey: 'e2e-hero',
        type: 'HERO_BANNER',
        titleEn: 'Initial Hero',
        navigationType: 'route',
        navigationTarget: '/sign-up',
      },
    });
    expect(createB.statusCode).toBe(201);
    const compB = createB.json().data;

    // Draft components must NOT leak to public API before publish
    const prePub = await app.inject({
      method: 'GET',
      url: `/api/v1/welcome-screen?slug=${testSlug}`,
    });
    expect(prePub.statusCode).toBe(200);
    expect(prePub.json().data.components).toHaveLength(0);

    // 2. Upload real PNG image via Admin Media API (folder=welcome)
    const uploadRes = await app.inject({
      method: 'POST',
      url: '/api/v1/admin/media/upload?folder=welcome',
      headers: {
        authorization: `Bearer ${adminToken}`,
        'content-type': 'image/png',
      },
      payload: VALID_1X1_PNG,
    });
    expect(uploadRes.statusCode).toBe(201);
    const uploaded = uploadRes.json().data;
    expect(uploaded.publicUrl).toContain('/uploads/cms/welcome/');

    // 3. Attach uploaded image to component B
    const attachRes = await app.inject({
      method: 'POST',
      url: `/api/v1/admin/welcome-screen/components/${compB.id}/media`,
      headers: { authorization: `Bearer ${adminToken}` },
      payload: {
        slot: 'primary',
        url: uploaded.publicUrl,
        storageKey: uploaded.storageKey,
        altEn: 'E2E Hero Banner',
      },
    });
    expect(attachRes.statusCode).toBe(201);

    // 4. Modify component B content
    const patchRes = await app.inject({
      method: 'PATCH',
      url: `/api/v1/admin/welcome-screen/components/${compB.id}`,
      headers: { authorization: `Bearer ${adminToken}` },
      payload: { titleEn: 'Updated Hero E2E' },
    });
    expect(patchRes.statusCode).toBe(200);
    expect(patchRes.json().data.titleEn).toBe('Updated Hero E2E');

    // 5. Reorder components (B before A)
    const reorderRes = await app.inject({
      method: 'PATCH',
      url: '/api/v1/admin/welcome-screen/components/reorder',
      headers: { authorization: `Bearer ${adminToken}` },
      payload: { slug: testSlug, componentIds: [compB.id, compA.id] },
    });
    expect(reorderRes.statusCode).toBe(200);
    expect(reorderRes.json().data[0].stableKey).toBe('e2e-hero');

    // 6. Preview unpublished draft
    const previewRes = await app.inject({
      method: 'GET',
      url: `/api/v1/admin/welcome-screen/preview?slug=${testSlug}`,
      headers: { authorization: `Bearer ${adminToken}` },
    });
    expect(previewRes.statusCode).toBe(200);
    expect(previewRes.json().data.isPreview).toBe(true);
    expect(previewRes.json().data.components).toHaveLength(2);

    // 7. Publish atomically
    const pubAction = await app.inject({
      method: 'POST',
      url: '/api/v1/admin/welcome-screen/publish',
      headers: { authorization: `Bearer ${adminToken}` },
      payload: { slug: testSlug, changeNote: 'E2E initial publish' },
    });
    expect(pubAction.statusCode).toBe(201);

    // 8. Public client fetches published version + verifies order, content & image
    const publicV1 = await app.inject({
      method: 'GET',
      url: `/api/v1/welcome-screen?slug=${testSlug}`,
    });
    expect(publicV1.statusCode).toBe(200);
    const v1Data = publicV1.json().data;
    expect(v1Data.components).toHaveLength(2);
    expect(v1Data.components[0].stableKey).toBe('e2e-hero');
    expect(v1Data.components[0].titleEn).toBe('Updated Hero E2E');
    expect(v1Data.components[0].media[0].url).toBe(uploaded.publicUrl);

    // ETag 304 Not Modified check
    const etagRes = await app.inject({
      method: 'GET',
      url: `/api/v1/welcome-screen?slug=${testSlug}`,
      headers: { 'if-none-match': publicV1.headers.etag as string },
    });
    expect(etagRes.statusCode).toBe(304);

    // 9. Admin fetches new draft, disables e2e-hero, and republishes
    const newDraft = await app.inject({
      method: 'GET',
      url: `/api/v1/admin/welcome-screen?slug=${testSlug}`,
      headers: { authorization: `Bearer ${adminToken}` },
    });
    expect(newDraft.statusCode).toBe(200);
    const draftHero = newDraft
      .json()
      .data.components.find((c: any) => c.stableKey === 'e2e-hero');

    const disableRes = await app.inject({
      method: 'PATCH',
      url: `/api/v1/admin/welcome-screen/components/${draftHero.id}`,
      headers: { authorization: `Bearer ${adminToken}` },
      payload: { isEnabled: false },
    });
    expect(disableRes.statusCode).toBe(200);

    const republishRes = await app.inject({
      method: 'POST',
      url: '/api/v1/admin/welcome-screen/publish',
      headers: { authorization: `Bearer ${adminToken}` },
      payload: { slug: testSlug, changeNote: 'Disabled hero component' },
    });
    expect(republishRes.statusCode).toBe(201);

    // 10. Public client no longer receives the disabled component
    const publicV2 = await app.inject({
      method: 'GET',
      url: `/api/v1/welcome-screen?slug=${testSlug}`,
    });
    expect(publicV2.statusCode).toBe(200);
    const v2Components = publicV2.json().data.components;
    expect(v2Components).toHaveLength(1);
    expect(v2Components[0].stableKey).toBe('e2e-header');
  }, 30_000);
});
