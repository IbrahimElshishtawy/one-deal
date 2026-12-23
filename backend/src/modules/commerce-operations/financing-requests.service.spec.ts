import { BadRequestException, ForbiddenException } from '@nestjs/common';
import { FinancingRequestsService } from './financing-requests.service';

describe('FinancingRequestsService — Phase 5 Security & State Machine', () => {
  let service: FinancingRequestsService;
  let prisma: any;

  beforeEach(() => {
    prisma = {
      financingRequest: {
        create: jest.fn(),
        findMany: jest.fn(),
        findUnique: jest.fn(),
        update: jest.fn(),
      },
      financingStatusHistory: { create: jest.fn() },
      auditLog: { create: jest.fn() },
      $transaction: jest.fn((fn) => fn(prisma)),
    };
    service = new FinancingRequestsService(prisma);
  });

  it('rejects submission without explicit user consent', async () => {
    await expect(
      service.createRequest('buyer-1', {
        contextType: 'PRODUCT',
        contextId: 'listing-1',
        requestedAmount: 25000,
        tenorMonths: 12,
        consentAccepted: false,
        submitImmediately: true,
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('creates an honest INTERNAL_WORKFLOW financing request with consent and history', async () => {
    prisma.financingRequest.create.mockResolvedValue({
      id: 'fin-1',
      userId: 'buyer-1',
      integrationMode: 'INTERNAL_WORKFLOW',
      status: 'SUBMITTED',
      consentAccepted: true,
    });

    const created = await service.createRequest('buyer-1', {
      contextType: 'PACKAGE',
      contextId: 'bundle-1',
      requestedAmount: 45000,
      tenorMonths: 18,
      consentAccepted: true,
      submitImmediately: true,
    });

    expect(created.integrationMode).toBe('INTERNAL_WORKFLOW');
    expect(created.status).toBe('SUBMITTED');
    expect(prisma.financingStatusHistory.create).toHaveBeenCalledTimes(1);
  });

  it('blocks IDOR when another user tries to read a financing request', async () => {
    prisma.financingRequest.findUnique.mockResolvedValue({
      id: 'fin-1',
      userId: 'owner-1',
      status: 'SUBMITTED',
    });

    await expect(
      service.getMyRequestById('intruder-2', 'fin-1'),
    ).rejects.toThrow(ForbiddenException);
  });

  it('rejects invalid state machine transitions (e.g., SUBMITTED -> APPROVED directly)', async () => {
    prisma.financingRequest.findUnique.mockResolvedValue({
      id: 'fin-1',
      status: 'SUBMITTED',
      integrationMode: 'INTERNAL_WORKFLOW',
    });

    await expect(
      service.adminTransitionStatus('staff-1', 'fin-1', {
        newStatus: 'APPROVED',
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('allows valid transition SUBMITTED -> UNDER_REVIEW and writes history + AuditLog', async () => {
    prisma.financingRequest.findUnique.mockResolvedValue({
      id: 'fin-1',
      status: 'SUBMITTED',
      integrationMode: 'INTERNAL_WORKFLOW',
    });
    prisma.financingRequest.update.mockResolvedValue({
      id: 'fin-1',
      status: 'UNDER_REVIEW',
    });

    const updated = await service.adminTransitionStatus(
      'staff-1',
      'fin-1',
      { newStatus: 'UNDER_REVIEW', reason: 'Assigned to finance team' },
      'req-789',
    );

    expect(updated.status).toBe('UNDER_REVIEW');
    expect(prisma.financingStatusHistory.create).toHaveBeenCalledTimes(1);
    expect(prisma.auditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          action: 'HOME_LIVING_FINANCING_STATUS_UPDATED',
          targetId: 'fin-1',
        }),
      }),
    );
  });
});
