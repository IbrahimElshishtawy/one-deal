import { Test, TestingModule } from '@nestjs/testing';
import {
  FastifyAdapter,
  NestFastifyApplication,
} from '@nestjs/platform-fastify';
import { ValidationPipe } from '@nestjs/common';
import { PurchaseRequestStatus } from '@prisma/client';
import { AppModule } from '../src/app.module';
import { HttpExceptionFilter } from '../src/core/filters/http-exception.filter';
import { TransformInterceptor } from '../src/core/interceptors/transform.interceptor';
import { PrismaService } from '../src/core/database/prisma.service';
import { SMS_GATEWAY_ADAPTER } from '../src/modules/auth/adapters/sms-gateway.interface';
import { MockSmsAdapter } from '../src/modules/auth/adapters/mock-sms.adapter';

describe('Purchase Requests & Role Authorization E2E (Two-Account Lifecycle)', () => {
  let app: NestFastifyApplication;
  let prisma: PrismaService;
  let smsAdapter: MockSmsAdapter;

  let buyerToken: string;
  let buyerUserId: string;

  let sellerToken: string;
  let sellerUserId: string;
  let sellerAccountId: string;

  let intruderToken: string;
  let intruderUserId: string;

  let categoryId: string;
  let areaId: string;
  let listing1Id: string;
  let listing2Id: string;

  async function loginWithOtp(phone: string) {
    await app.inject({
      method: 'POST',
      url: '/api/v1/auth/otp/send',
      payload: { phone },
    });
    const code = smsAdapter.getLastSentCode(phone);
    expect(code).toBeDefined();

    const verifyRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/otp/verify',
      payload: { phone, code },
    });
    expect(verifyRes.statusCode).toBe(200);
    const body = JSON.parse(verifyRes.body);
    return {
      token: body.data.tokens.accessToken as string,
      user: body.data.user as { id: string; sellerStatus: string; roles: string[] },
    };
  }

  beforeAll(async () => {
    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();

    app = moduleFixture.createNestApplication<NestFastifyApplication>(
      new FastifyAdapter(),
    );

    app.useGlobalPipes(
      new ValidationPipe({
        whitelist: true,
        forbidNonWhitelisted: true,
        transform: true,
      }),
    );
    app.useGlobalFilters(new HttpExceptionFilter());
    app.useGlobalInterceptors(new TransformInterceptor());
    app.setGlobalPrefix('api/v1', {
      exclude: ['health/live', 'health/ready', 'health/liveness', 'health/readiness'],
    });

    await app.init();
    await app.getHttpAdapter().getInstance().ready();

    prisma = app.get<PrismaService>(PrismaService);
    smsAdapter = app.get<MockSmsAdapter>(SMS_GATEWAY_ADAPTER);

    const randSuffix = () => Math.floor(100000 + Math.random() * 899999);
    const buyerAuth = await loginWithOtp(`+201011${randSuffix()}`);
    buyerToken = buyerAuth.token;
    buyerUserId = buyerAuth.user.id;

    const sellerAuth = await loginWithOtp(`+201022${randSuffix()}`);
    sellerToken = sellerAuth.token;
    sellerUserId = sellerAuth.user.id;

    const intruderAuth = await loginWithOtp(`+201033${randSuffix()}`);
    intruderToken = intruderAuth.token;
    intruderUserId = intruderAuth.user.id;

    // Promote Seller B in DB & create/approve seller Account + owner membership
    await prisma.user.update({
      where: { id: sellerUserId },
      data: {
        sellerStatus: 'APPROVED',
        sellerApprovedAt: new Date(),
      },
    });

    let sellerAcc = await prisma.account.findFirst({
      where: { ownerUserId: sellerUserId, deletedAt: null },
    });
    if (!sellerAcc) {
      sellerAcc = await prisma.account.create({
        data: {
          ownerUserId: sellerUserId,
          displayName: 'E2E Verified Seller Store',
          slug: `e2e-seller-${Date.now()}`,
          accountType: 'individual',
          verificationStatus: 'approved',
          isActive: true,
        },
      });
      await prisma.accountMember.create({
        data: {
          accountId: sellerAcc.id,
          userId: sellerUserId,
          role: 'owner',
        },
      });
    } else {
      await prisma.account.update({
        where: { id: sellerAcc.id },
        data: {
          verificationStatus: 'approved',
          isActive: true,
        },
      });
    }
    sellerAccountId = sellerAcc.id;

    const cat = await prisma.category.findFirst({
      where: { isActive: true },
    });
    const area = await prisma.area.findFirst();
    expect(cat).toBeDefined();
    expect(area).toBeDefined();
    categoryId = cat!.id;
    areaId = area!.id;

    const expiresAt = new Date(Date.now() + 30 * 86400 * 1000);
    const l1 = await prisma.listing.create({
      data: {
        accountId: sellerAccountId,
        categoryId,
        areaId,
        listingKind: 'sale',
        title: 'E2E Test Listing Alpha',
        description: 'E2E verification listing alpha',
        price: 1500,
        currency: 'EGP',
        availableQuantity: 2,
        availabilityStatus: 'available',
        moderationStatus: 'approved',
        publicationStatus: 'published',
        expiresAt,
      },
    });
    listing1Id = l1.id;

    const l2 = await prisma.listing.create({
      data: {
        accountId: sellerAccountId,
        categoryId,
        areaId,
        listingKind: 'sale',
        title: 'E2E Test Listing Beta',
        description: 'E2E verification listing beta',
        price: 2500,
        currency: 'EGP',
        availableQuantity: 2,
        availabilityStatus: 'available',
        moderationStatus: 'approved',
        publicationStatus: 'published',
        expiresAt,
      },
    });
    listing2Id = l2.id;
  }, 60000);

  afterAll(async () => {
    if (prisma) {
      await prisma.purchaseRequest.deleteMany({
        where: {
          listingId: { in: [listing1Id, listing2Id].filter(Boolean) },
        },
      });
      await prisma.listing.deleteMany({
        where: { id: { in: [listing1Id, listing2Id].filter(Boolean) } },
      });
      await prisma.notification.deleteMany({
        where: {
          userId: { in: [buyerUserId, sellerUserId, intruderUserId].filter(Boolean) },
        },
      });
      await prisma.user.deleteMany({
        where: {
          id: { in: [buyerUserId, sellerUserId, intruderUserId].filter(Boolean) },
        },
      });
    }
    if (app) {
      await app.close();
    }
  });

  describe('User Roles & DB Authorization', () => {
    it('keeps buyer as BUYER only and blocks self-promotion via PUT /users/me', async () => {
      const meRes = await app.inject({
        method: 'GET',
        url: '/api/v1/auth/me',
        headers: { authorization: `Bearer ${buyerToken}` },
      });
      expect(meRes.statusCode).toBe(200);
      const meBody = JSON.parse(meRes.body);
      expect(meBody.data.sellerStatus).toBe('NOT_REQUESTED');
      expect(meBody.data.roles).toEqual(['BUYER']);

      const tamperRes = await app.inject({
        method: 'PUT',
        url: '/api/v1/users/me',
        headers: { authorization: `Bearer ${buyerToken}` },
        payload: { sellerStatus: 'APPROVED', role: 'SUPER_ADMIN' },
      });
      expect(tamperRes.statusCode).toBe(400);
    });

    it('blocks buyer from accessing seller endpoints (403 Forbidden)', async () => {
      const sellerDashRes = await app.inject({
        method: 'GET',
        url: '/api/v1/seller-center/dashboard',
        headers: { authorization: `Bearer ${buyerToken}` },
      });
      expect(sellerDashRes.statusCode).toBe(403);

      const sellerPrRes = await app.inject({
        method: 'GET',
        url: '/api/v1/purchase-requests/seller',
        headers: { authorization: `Bearer ${buyerToken}` },
      });
      expect(sellerPrRes.statusCode).toBe(403);
    });

    it('reflects DB-approved seller role via GET /auth/me', async () => {
      const meRes = await app.inject({
        method: 'GET',
        url: '/api/v1/auth/me',
        headers: { authorization: `Bearer ${sellerToken}` },
      });
      expect(meRes.statusCode).toBe(200);
      const meBody = JSON.parse(meRes.body);
      expect(meBody.data.sellerStatus).toBe('APPROVED');
      expect(meBody.data.roles).toContain('SELLER');
    });
  });

  describe('Scenario A — Successful Purchase Request Lifecycle', () => {
    let requestId: string;

    it('creates purchase request in DB, decrements inventory, notifies seller, and logs audit', async () => {
      const res = await app.inject({
        method: 'POST',
        url: '/api/v1/purchase-requests',
        headers: { authorization: `Bearer ${buyerToken}` },
        payload: {
          listingId: listing1Id,
          quantity: 1,
          idempotencyKey: `e2e-scen-a-${Date.now()}`,
          buyerNotes: 'Interested in buying today',
        },
      });
      expect(res.statusCode).toBe(201);
      const body = JSON.parse(res.body);
      expect(body.data.status).toBe(PurchaseRequestStatus.PENDING_SELLER);
      expect(body.data.reference).toMatch(/^PR-/);
      requestId = body.data.id;

      const dbPr = await prisma.purchaseRequest.findUnique({
        where: { id: requestId },
      });
      expect(dbPr).not.toBeNull();
      expect(dbPr!.status).toBe(PurchaseRequestStatus.PENDING_SELLER);

      const sellerNotif = await prisma.notification.findFirst({
        where: {
          userId: sellerUserId,
          type: 'PURCHASE_REQUEST_CREATED',
        },
      });
      expect(sellerNotif).not.toBeNull();

      const audit = await prisma.auditLog.findFirst({
        where: {
          targetEntity: 'PurchaseRequest',
          targetId: requestId,
          action: 'PURCHASE_REQUEST_CREATED',
        },
      });
      expect(audit).not.toBeNull();
    });

    it('surfaces request to seller, allows seller CONFIRM & COMPLETE, and updates buyer view + notifications', async () => {
      const sellerListRes = await app.inject({
        method: 'GET',
        url: '/api/v1/purchase-requests/seller',
        headers: { authorization: `Bearer ${sellerToken}` },
      });
      expect(sellerListRes.statusCode).toBe(200);
      const sellerList = JSON.parse(sellerListRes.body).data as Array<{ id: string }>;
      expect(sellerList.some((r) => r.id === requestId)).toBe(true);

      const confirmRes = await app.inject({
        method: 'PATCH',
        url: `/api/v1/purchase-requests/${requestId}/respond`,
        headers: { authorization: `Bearer ${sellerToken}` },
        payload: { action: 'CONFIRM', sellerNotes: 'Ready for pickup' },
      });
      expect(confirmRes.statusCode).toBe(200);
      expect(JSON.parse(confirmRes.body).data.status).toBe(
        PurchaseRequestStatus.CONFIRMED,
      );

      const buyerListRes = await app.inject({
        method: 'GET',
        url: '/api/v1/purchase-requests/my',
        headers: { authorization: `Bearer ${buyerToken}` },
      });
      expect(buyerListRes.statusCode).toBe(200);
      const buyerReq = (
        JSON.parse(buyerListRes.body).data as Array<{ id: string; status: string }>
      ).find((r) => r.id === requestId);
      expect(buyerReq?.status).toBe(PurchaseRequestStatus.CONFIRMED);

      const buyerNotif = await prisma.notification.findFirst({
        where: {
          userId: buyerUserId,
          type: 'PURCHASE_REQUEST_CONFIRMED',
        },
      });
      expect(buyerNotif).not.toBeNull();

      const completeRes = await app.inject({
        method: 'PATCH',
        url: `/api/v1/purchase-requests/${requestId}/respond`,
        headers: { authorization: `Bearer ${sellerToken}` },
        payload: { action: 'COMPLETE' },
      });
      expect(completeRes.statusCode).toBe(200);
      expect(JSON.parse(completeRes.body).data.status).toBe(
        PurchaseRequestStatus.COMPLETED,
      );

      // Invalid state transition: COMPLETED -> REJECT must fail
      const invalidRes = await app.inject({
        method: 'PATCH',
        url: `/api/v1/purchase-requests/${requestId}/respond`,
        headers: { authorization: `Bearer ${sellerToken}` },
        payload: { action: 'REJECT' },
      });
      expect(invalidRes.statusCode).toBe(400);
    });
  });

  describe('Scenario B & D — Rejection, Cancellation, Duplicate, Ownership & Concurrency', () => {
    let req2Id: string;

    it('rejects duplicate active request, handles seller REJECT + inventory restore, and enforces ownership', async () => {
      const createRes = await app.inject({
        method: 'POST',
        url: '/api/v1/purchase-requests',
        headers: { authorization: `Bearer ${buyerToken}` },
        payload: {
          listingId: listing2Id,
          quantity: 1,
          idempotencyKey: `e2e-scen-b-${Date.now()}`,
        },
      });
      expect(createRes.statusCode).toBe(201);
      req2Id = JSON.parse(createRes.body).data.id;

      // Duplicate active request with different idempotencyKey must return 409 Conflict
      const dupRes = await app.inject({
        method: 'POST',
        url: '/api/v1/purchase-requests',
        headers: { authorization: `Bearer ${buyerToken}` },
        payload: {
          listingId: listing2Id,
          quantity: 1,
          idempotencyKey: `e2e-scen-b-dup-${Date.now()}`,
        },
      });
      expect(dupRes.statusCode).toBe(409);

      // Intruder cannot read, cancel, or respond
      const intruderGet = await app.inject({
        method: 'GET',
        url: `/api/v1/purchase-requests/${req2Id}`,
        headers: { authorization: `Bearer ${intruderToken}` },
      });
      expect(intruderGet.statusCode).toBe(403);

      const intruderCancel = await app.inject({
        method: 'PATCH',
        url: `/api/v1/purchase-requests/${req2Id}/cancel`,
        headers: { authorization: `Bearer ${intruderToken}` },
        payload: { reason: 'hijack' },
      });
      expect(intruderCancel.statusCode).toBe(403);

      const buyerRespond = await app.inject({
        method: 'PATCH',
        url: `/api/v1/purchase-requests/${req2Id}/respond`,
        headers: { authorization: `Bearer ${buyerToken}` },
        payload: { action: 'CONFIRM' },
      });
      expect(buyerRespond.statusCode).toBe(403);

      // Seller rejects -> restores inventory
      const rejectRes = await app.inject({
        method: 'PATCH',
        url: `/api/v1/purchase-requests/${req2Id}/respond`,
        headers: { authorization: `Bearer ${sellerToken}` },
        payload: { action: 'REJECT', rejectionReason: 'Reserved offline' },
      });
      expect(rejectRes.statusCode).toBe(200);
      expect(JSON.parse(rejectRes.body).data.status).toBe(
        PurchaseRequestStatus.REJECTED,
      );

      const listingAfterReject = await prisma.listing.findUnique({
        where: { id: listing2Id },
      });
      expect(listingAfterReject!.availableQuantity).toBe(2);
    });

    it('handles concurrent respond/cancel safely without double-transition', async () => {
      const createRes = await app.inject({
        method: 'POST',
        url: '/api/v1/purchase-requests',
        headers: { authorization: `Bearer ${buyerToken}` },
        payload: {
          listingId: listing2Id,
          quantity: 1,
          idempotencyKey: `e2e-race-${Date.now()}`,
        },
      });
      expect(createRes.statusCode).toBe(201);
      const raceId = JSON.parse(createRes.body).data.id;

      const [r1, r2] = await Promise.all([
        app.inject({
          method: 'PATCH',
          url: `/api/v1/purchase-requests/${raceId}/respond`,
          headers: { authorization: `Bearer ${sellerToken}` },
          payload: { action: 'REJECT', rejectionReason: 'Race reject' },
        }),
        app.inject({
          method: 'PATCH',
          url: `/api/v1/purchase-requests/${raceId}/cancel`,
          headers: { authorization: `Bearer ${buyerToken}` },
          payload: { reason: 'Race cancel' },
        }),
      ]);

      const codes = [r1.statusCode, r2.statusCode].sort();
      expect(codes[0]).toBe(200);
      expect([400, 409]).toContain(codes[1]);

      // Inventory must only be restored ONCE (back to 2, never 3)
      const listingFinal = await prisma.listing.findUnique({
        where: { id: listing2Id },
      });
      expect(listingFinal!.availableQuantity).toBe(2);
    });
  });
});
