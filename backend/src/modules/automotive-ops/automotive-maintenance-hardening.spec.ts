import {
  BadRequestException,
  ForbiddenException,
  UnauthorizedException,
} from '@nestjs/common';
import {
  MaintenanceInvoiceStatus,
  MaintenancePaymentStatus,
} from '@prisma/client';
import { AutomotiveMaintenancePaymentService } from './automotive-maintenance-payment.service';
import { AutomotiveMaintenanceChatService } from './automotive-maintenance-chat.service';

describe('Automotive Maintenance Phase 2 — Payment & Chat Hardening', () => {
  const SECRET = 'dev_local_maintenance_webhook_hmac_secret';

  const makeMockConfig = () =>
    ({
      get: jest.fn((key: string) => {
        if (key === 'NODE_ENV') return 'development';
        if (key === 'PAYMOB_HMAC_SECRET') return SECRET;
        return undefined;
      }),
    }) as any;

  it('rejects missing/invalid HMAC and stale replay timestamps on webhook', async () => {
    const prisma: any = { $transaction: jest.fn() };
    const service = new AutomotiveMaintenancePaymentService(
      prisma,
      makeMockConfig(),
    );

    const payload = {
      eventId: 'evt-1',
      providerReference: 'MNT-PAY-1',
      status: 'SUCCEEDED' as const,
      amount: 500,
      timestamp: Date.now(),
    };

    await expect(
      service.handleMaintenancePaymentWebhook('paymob', payload, undefined),
    ).rejects.toThrow(UnauthorizedException);

    await expect(
      service.handleMaintenancePaymentWebhook('paymob', payload, 'bad-hmac'),
    ).rejects.toThrow(UnauthorizedException);

    // Stale timestamp (>5 mins old) with valid HMAC
    const stalePayload = { ...payload, timestamp: Date.now() - 10 * 60 * 1000 };
    const staleCanonical = JSON.stringify({
      eventId: stalePayload.eventId,
      providerReference: stalePayload.providerReference,
      status: stalePayload.status,
      amount: stalePayload.amount,
      timestamp: stalePayload.timestamp,
    });
    const staleSig = AutomotiveMaintenancePaymentService.computeHmac(
      SECRET,
      staleCanonical,
    );
    await expect(
      service.handleMaintenancePaymentWebhook('paymob', stalePayload, staleSig),
    ).rejects.toThrow(UnauthorizedException);
  });

  it('processes valid webhook atomically, links workOrder, and dedupes duplicate events', async () => {
    let attemptStatus: MaintenancePaymentStatus = MaintenancePaymentStatus.PENDING;
    let processedEventId: string | null = null;
    let invoiceStatus: MaintenanceInvoiceStatus =
      MaintenanceInvoiceStatus.PENDING_PAYMENT;
    let woPaymentId: string | null = null;

    const prisma: any = {
      maintenancePaymentAttempt: {
        findUnique: jest.fn(async ({ where }: any) => {
          if (where.webhookEventId && where.webhookEventId === processedEventId) {
            return { id: 'att-1', status: attemptStatus };
          }
          if (where.providerReference === 'MNT-PAY-1') {
            return {
              id: 'att-1',
              invoiceId: 'inv-1',
              workOrderId: 'wo-1',
              buyerUserId: 'buyer-1',
              amount: 500,
              status: attemptStatus,
            };
          }
          return null;
        }),
        update: jest.fn(async ({ data }: any) => {
          attemptStatus = data.status;
          processedEventId = data.webhookEventId;
          return { id: 'att-1', status: attemptStatus };
        }),
      },
      maintenanceInvoice: {
        update: jest.fn(async ({ data }: any) => {
          invoiceStatus = data.status;
          return { id: 'inv-1', status: invoiceStatus };
        }),
      },
      repairWorkOrder: {
        update: jest.fn(async ({ data }: any) => {
          woPaymentId = data.transactionPaymentId;
          return { id: 'wo-1', transactionPaymentId: woPaymentId };
        }),
      },
      auditLog: { create: jest.fn(async ({ data }: any) => data) },
      $transaction: jest.fn(async (cb: any) => cb(prisma)),
    };

    const service = new AutomotiveMaintenancePaymentService(
      prisma,
      makeMockConfig(),
    );

    const payload = {
      eventId: 'evt-100',
      providerReference: 'MNT-PAY-1',
      status: 'SUCCEEDED' as const,
      amount: 500,
      timestamp: Date.now(),
    };
    const canonical = JSON.stringify({
      eventId: payload.eventId,
      providerReference: payload.providerReference,
      status: payload.status,
      amount: payload.amount,
      timestamp: payload.timestamp,
    });
    const sig = AutomotiveMaintenancePaymentService.computeHmac(
      SECRET,
      canonical,
    );

    const first = await service.handleMaintenancePaymentWebhook(
      'paymob',
      payload,
      sig,
    );
    expect(first.duplicate).toBe(false);
    expect(first.status).toBe(MaintenancePaymentStatus.SUCCEEDED);
    expect(invoiceStatus).toBe(MaintenanceInvoiceStatus.PAID);
    expect(woPaymentId).toBe('att-1');

    // Replay same webhook -> idempotent duplicate
    const second = await service.handleMaintenancePaymentWebhook(
      'paymob',
      payload,
      sig,
    );
    expect(second.duplicate).toBe(true);
    expect(prisma.maintenanceInvoice.update).toHaveBeenCalledTimes(1);
  });

  it('prevents buyer from paying another buyer invoice', async () => {
    const prisma: any = {
      maintenanceInvoice: {
        findUnique: jest.fn(async () => ({
          id: 'inv-1',
          buyerUserId: 'buyer-owner',
          status: MaintenanceInvoiceStatus.ISSUED,
        })),
      },
    };
    const service = new AutomotiveMaintenancePaymentService(
      prisma,
      makeMockConfig(),
    );

    await expect(
      service.initiateInvoicePayment('other-buyer', 'inv-1', {}),
    ).rejects.toThrow(ForbiddenException);
  });

  it('enforces chat RBAC, deduplicates clientMessageId, and isolates technician from financial messages', async () => {
    const messages = [
      { id: 'm1', messageType: 'text', body: 'Hello' },
      { id: 'm2', messageType: 'quotation', body: 'Price 500 EGP' },
    ];
    const prisma: any = {
      maintenanceRequest: {
        findUnique: jest.fn(async () => ({
          id: 'req-1',
          buyerUserId: 'buyer-1',
          assignedCenterId: 'acc-1',
          conversationId: 'conv-1',
          workOrders: [
            {
              providerAccountId: 'acc-1',
              assignedTechnicianUserId: 'tech-1',
              supervisorUserId: null,
            },
          ],
        })),
      },
      account: { findFirst: jest.fn(async () => null) },
      conversation: {
        findUnique: jest.fn(async () => ({ id: 'conv-1' })),
        update: jest.fn(async () => ({})),
      },
      message: {
        findMany: jest.fn(async ({ where }: any) => {
          const excluded = where.messageType?.notIn ?? [];
          return messages.filter((m) => !excluded.includes(m.messageType));
        }),
        findUnique: jest.fn(async ({ where }: any) => {
          if (
            where.uq_messages_sender_conversation_client_id?.clientMessageId ===
            'dup-1'
          ) {
            return { id: 'm-existing', body: 'Hello' };
          }
          return null;
        }),
        create: jest.fn(async ({ data }: any) => ({ id: 'm-new', ...data })),
      },
      $transaction: jest.fn(async (cb: any) => cb(prisma)),
    };

    const chat = new AutomotiveMaintenanceChatService(prisma);

    // Outsider rejected
    await expect(
      chat.listMaintenanceMessages('stranger', 'req-1'),
    ).rejects.toThrow(ForbiddenException);

    // Technician cannot send financial messageType
    await expect(
      chat.sendMaintenanceMessage('tech-1', 'req-1', {
        body: 'Quote 500',
        messageType: 'quotation',
      }),
    ).rejects.toThrow(ForbiddenException);

    // Technician listing filters out quotation messages
    const techList = await chat.listMaintenanceMessages('tech-1', 'req-1');
    expect(techList.role).toBe('TECHNICIAN');
    expect(techList.messages.map((m: any) => m.id)).toEqual(['m1']);

    // Duplicate clientMessageId returns existing message without creating new row
    const deduped = await chat.sendMaintenanceMessage('buyer-1', 'req-1', {
      body: 'Hello',
      clientMessageId: 'dup-1',
    });
    expect(deduped.id).toBe('m-existing');
    expect(prisma.message.create).not.toHaveBeenCalled();
  });

  it('verifies official Paymob 20-field payload.obj HMAC, currency, amount, and replay idempotency', async () => {
    let attemptStatus: MaintenancePaymentStatus = MaintenancePaymentStatus.PENDING;
    let processedEventId: string | null = null;
    let invoiceStatus: MaintenanceInvoiceStatus =
      MaintenanceInvoiceStatus.PENDING_PAYMENT;

    const prisma: any = {
      maintenancePaymentAttempt: {
        findUnique: jest.fn(async ({ where }: any) => {
          if (where.webhookEventId && where.webhookEventId === processedEventId) {
            return { id: 'att-pm-1', status: attemptStatus };
          }
          if (where.providerReference === 'MNT-PAY-PM-1') {
            return {
              id: 'att-pm-1',
              invoiceId: 'inv-pm-1',
              workOrderId: null,
              buyerUserId: 'buyer-1',
              amount: 250,
              currency: 'EGP',
              status: attemptStatus,
            };
          }
          return null;
        }),
        update: jest.fn(async ({ data }: any) => {
          attemptStatus = data.status;
          processedEventId = data.webhookEventId;
          return { id: 'att-pm-1', status: attemptStatus };
        }),
      },
      maintenanceInvoice: {
        update: jest.fn(async ({ data }: any) => {
          invoiceStatus = data.status;
          return { id: 'inv-pm-1', status: invoiceStatus };
        }),
      },
      auditLog: { create: jest.fn(async ({ data }: any) => data) },
      $transaction: jest.fn(async (cb: any) => cb(prisma)),
    };

    const service = new AutomotiveMaintenancePaymentService(
      prisma,
      makeMockConfig(),
    );

    const officialObj = {
      id: 987654321,
      pending: false,
      amount_cents: 25000,
      success: true,
      is_auth: false,
      is_capture: false,
      is_standalone_payment: true,
      is_voided: false,
      is_refunded: false,
      is_3d_secure: true,
      integration_id: 123456,
      has_parent_transaction: false,
      order: { id: 555666, merchant_order_id: 'MNT-PAY-PM-1' },
      created_at: '2026-12-31T00:00:00Z',
      currency: 'EGP',
      owner: 1001,
      error_occured: false,
      source_data: { pan: '2346', sub_type: 'MasterCard', type: 'card' },
    };

    const validHmac = AutomotiveMaintenancePaymentService.computePaymobOfficialHmac(
      SECRET,
      officialObj,
    );

    // Tampered HMAC -> 401
    await expect(
      service.handleMaintenancePaymentWebhook(
        'paymob',
        { obj: officialObj },
        'tampered_hmac',
      ),
    ).rejects.toThrow(UnauthorizedException);

    // Currency mismatch -> 400
    const usdObj = { ...officialObj, currency: 'USD' };
    const usdHmac = AutomotiveMaintenancePaymentService.computePaymobOfficialHmac(
      SECRET,
      usdObj,
    );
    await expect(
      service.handleMaintenancePaymentWebhook('paymob', { obj: usdObj }, usdHmac),
    ).rejects.toThrow(BadRequestException);

    // Valid Paymob official callback -> 200 PAID
    const ok = await service.handleMaintenancePaymentWebhook(
      'paymob',
      { obj: officialObj },
      validHmac,
    );
    expect(ok.duplicate).toBe(false);
    expect(ok.status).toBe(MaintenancePaymentStatus.SUCCEEDED);
    expect(invoiceStatus).toBe(MaintenanceInvoiceStatus.PAID);

    // Replay same Paymob callback -> duplicate: true
    const replay = await service.handleMaintenancePaymentWebhook(
      'paymob',
      { obj: officialObj },
      validHmac,
    );
    expect(replay.duplicate).toBe(true);
    expect(prisma.maintenanceInvoice.update).toHaveBeenCalledTimes(1);
  });
});
