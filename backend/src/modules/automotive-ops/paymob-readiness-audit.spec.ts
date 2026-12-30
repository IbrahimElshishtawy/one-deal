import {
  BadRequestException,
  UnauthorizedException,
} from '@nestjs/common';
import {
  MaintenanceInvoiceStatus,
  MaintenancePaymentStatus,
} from '@prisma/client';
import { AutomotiveMaintenancePaymentService } from './automotive-maintenance-payment.service';

describe('Paymob Integration Readiness Audit — Negative & Edge Cases', () => {
  const TEST_HMAC = 'audit_local_hmac_secret';

  it('reports sandboxConfigured=false when Integration IDs are missing or placeholder and never marks invoice PAID', async () => {
    let invoiceStatus: MaintenanceInvoiceStatus = MaintenanceInvoiceStatus.ISSUED;

    const prisma: any = {
      maintenanceInvoice: {
        findUnique: jest.fn(async () => ({
          id: 'inv-1',
          workOrderId: null,
          buyerUserId: 'buyer-1',
          providerAccountId: 'acc-1',
          totalAmount: 300,
          currency: 'EGP',
          status: invoiceStatus,
        })),
        update: jest.fn(async ({ data }: any) => {
          invoiceStatus = data.status;
          return { id: 'inv-1', status: invoiceStatus };
        }),
      },
      maintenancePaymentAttempt: {
        findUnique: jest.fn(async () => null),
        create: jest.fn(async ({ data }: any) => ({ id: 'att-1', ...data })),
        update: jest.fn(async ({ data }: any) => ({ id: 'att-1', ...data })),
      },
      auditLog: { create: jest.fn(async ({ data }: any) => data) },
      $transaction: jest.fn(async (cb: any) => cb(prisma)),
    };

    const config: any = {
      get: jest.fn((key: string) => {
        if (key === 'PAYMOB_API_KEY') return 'placeholder';
        if (key === 'PAYMOB_HMAC_SECRET') return TEST_HMAC;
        if (key === 'PAYMOB_SECRET_KEY') return 'egy_sk_test_dummy';
        if (key === 'PAYMOB_PUBLIC_KEY') return 'egy_pk_test_dummy';
        if (key === 'PAYMOB_INTEGRATION_ID_CARD') return 0;
        if (key === 'PAYMOB_INTEGRATION_ID_WALLET') return 0;
        return undefined;
      }),
    };

    const svc = new AutomotiveMaintenancePaymentService(prisma, config);
    await expect(
      svc.initiateInvoicePayment('buyer-1', 'inv-1', {
        provider: 'PAYMOB',
        idempotencyKey: 'idem-audit-1',
      }),
    ).rejects.toThrow('PAYMOB_INTEGRATION_ID_CARD');

    expect(invoiceStatus).toBe(MaintenanceInvoiceStatus.ISSUED);
  });

  it('handles Paymob failed (success=false) and refunded (is_refunded=true) official webhooks safely', async () => {
    let attemptStatus: MaintenancePaymentStatus = MaintenancePaymentStatus.PENDING;
    let invoiceStatus: MaintenanceInvoiceStatus =
      MaintenanceInvoiceStatus.PENDING_PAYMENT;
    let processedEvent: string | null = null;

    const prisma: any = {
      maintenancePaymentAttempt: {
        findUnique: jest.fn(async ({ where }: any) => {
          if (where.webhookEventId && where.webhookEventId === processedEvent) {
            return { id: 'att-2', status: attemptStatus };
          }
          if (where.providerReference === 'MNT-PAY-FAIL-1') {
            return {
              id: 'att-2',
              invoiceId: 'inv-2',
              workOrderId: null,
              buyerUserId: 'buyer-1',
              amount: 100,
              currency: 'EGP',
              status: attemptStatus,
            };
          }
          return null;
        }),
        update: jest.fn(async ({ data }: any) => {
          attemptStatus = data.status;
          processedEvent = data.webhookEventId;
          return { id: 'att-2', status: attemptStatus };
        }),
      },
      maintenanceInvoice: {
        update: jest.fn(async ({ data }: any) => {
          invoiceStatus = data.status;
          return { id: 'inv-2', status: invoiceStatus };
        }),
      },
      auditLog: { create: jest.fn(async ({ data }: any) => data) },
      $transaction: jest.fn(async (cb: any) => cb(prisma)),
    };

    const config: any = {
      get: jest.fn((key: string) => {
        if (key === 'NODE_ENV') return 'development';
        if (key === 'PAYMOB_HMAC_SECRET') return TEST_HMAC;
        return undefined;
      }),
    };

    const svc = new AutomotiveMaintenancePaymentService(prisma, config);

    // Failed transaction -> attempt FAILED, invoice reverted to ISSUED (NOT PAID)
    const failedObj = {
      id: 777111,
      amount_cents: 10000,
      currency: 'EGP',
      success: false,
      is_refunded: false,
      order: { id: 9001, merchant_order_id: 'MNT-PAY-FAIL-1' },
    };
    const failHmac = AutomotiveMaintenancePaymentService.computePaymobOfficialHmac(
      TEST_HMAC,
      failedObj,
    );

    const failRes = await svc.handleMaintenancePaymentWebhook(
      'paymob',
      { obj: failedObj },
      failHmac,
    );
    expect(failRes.status).toBe(MaintenancePaymentStatus.FAILED);
    expect(invoiceStatus).toBe(MaintenanceInvoiceStatus.ISSUED);

    // Refunded transaction -> attempt REFUNDED, invoice REFUNDED
    const refundObj = {
      id: 777222,
      amount_cents: 10000,
      currency: 'EGP',
      success: true,
      is_refunded: true,
      order: { id: 9001, merchant_order_id: 'MNT-PAY-FAIL-1' },
    };
    const refundHmac = AutomotiveMaintenancePaymentService.computePaymobOfficialHmac(
      TEST_HMAC,
      refundObj,
    );

    const refundRes = await svc.handleMaintenancePaymentWebhook(
      'paymob',
      { obj: refundObj },
      refundHmac,
    );
    expect(refundRes.status).toBe(MaintenancePaymentStatus.REFUNDED);
    expect(invoiceStatus).toBe(MaintenanceInvoiceStatus.REFUNDED);
  });

  it('blocks untrusted or amount-tampered callbacks from confirming any payment', async () => {
    const prisma: any = {
      maintenancePaymentAttempt: {
        findUnique: jest.fn(async ({ where }: any) =>
          where.providerReference === 'MNT-PAY-TAMPER'
            ? {
                id: 'att-3',
                invoiceId: 'inv-3',
                amount: 500,
                currency: 'EGP',
                status: MaintenancePaymentStatus.PENDING,
              }
            : null,
        ),
      },
      maintenanceInvoice: { update: jest.fn() },
      $transaction: jest.fn(async (cb: any) => cb(prisma)),
    };

    const config: any = {
      get: jest.fn((key: string) => {
        if (key === 'NODE_ENV') return 'development';
        if (key === 'PAYMOB_HMAC_SECRET') return TEST_HMAC;
        return undefined;
      }),
    };

    const svc = new AutomotiveMaintenancePaymentService(prisma, config);

    await expect(
      svc.handleMaintenancePaymentWebhook('paymob', { obj: { id: 1 } }, undefined),
    ).rejects.toThrow(UnauthorizedException);

    const tamperedObj = {
      id: 888999,
      amount_cents: 100, // 1 EGP instead of 500 EGP
      currency: 'EGP',
      success: true,
      is_refunded: false,
      order: { id: 9002, merchant_order_id: 'MNT-PAY-TAMPER' },
    };
    const tamperedHmac =
      AutomotiveMaintenancePaymentService.computePaymobOfficialHmac(
        TEST_HMAC,
        tamperedObj,
      );

    await expect(
      svc.handleMaintenancePaymentWebhook(
        'paymob',
        { obj: tamperedObj },
        tamperedHmac,
      ),
    ).rejects.toThrow(BadRequestException);
    expect(prisma.maintenanceInvoice.update).not.toHaveBeenCalled();
  });
});
