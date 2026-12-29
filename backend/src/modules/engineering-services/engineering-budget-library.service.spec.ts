import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import {
  EngineeringChangeOrderStatus,
  EngineeringFileVisibility,
  EngineeringMemberStatus,
} from '@prisma/client';
import { EngineeringBudgetService } from './engineering-budget.service';
import { EngineeringLibraryService } from './engineering-library.service';

describe('EngineeringBudgetService (Phase 5 — Financial Integrity)', () => {
  const ownerId = '11111111-1111-4111-8111-111111111111';
  const memberId = '22222222-2222-4222-8222-222222222222';
  const projectId = '33333333-3333-4333-8333-333333333333';
  const changeOrderId = '44444444-4444-4444-8444-444444444444';

  let prisma: any;
  let service: EngineeringBudgetService;

  beforeEach(() => {
    prisma = {
      engineeringProject: { findFirst: jest.fn() },
      engineeringProjectBudgetItem: { findMany: jest.fn(), create: jest.fn() },
      engineeringProjectChangeOrder: {
        findMany: jest.fn(),
        findFirst: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
      },
      transactionAgreement: { findMany: jest.fn() },
      transactionPaymentIntent: { findMany: jest.fn() },
      auditLog: { create: jest.fn() },
      $transaction: jest.fn((cb: (tx: any) => Promise<any>) => cb(prisma)),
    };
    service = new EngineeringBudgetService(prisma);
  });

  it('separates estimated, agreed, approved additional, paid, pending, and remaining amounts', async () => {
    prisma.engineeringProject.findFirst.mockResolvedValue({
      id: projectId,
      ownerUserId: ownerId,
      currency: 'EGP',
      estimatedBudget: 100000,
      members: [],
      transactions: [{ transactionId: 'tx-1' }],
    });
    prisma.engineeringProjectBudgetItem.findMany.mockResolvedValue([
      { id: 'b1', quotedAmount: 45000 },
    ]);
    prisma.engineeringProjectChangeOrder.findMany.mockResolvedValue([
      { id: 'c1', amount: 10000, status: EngineeringChangeOrderStatus.APPROVED },
      { id: 'c2', amount: 5000, status: EngineeringChangeOrderStatus.PENDING_APPROVAL },
    ]);
    prisma.transactionAgreement.findMany.mockResolvedValue([
      { totalAmount: 80000, status: 'CONFIRMED' },
    ]);
    prisma.transactionPaymentIntent.findMany.mockResolvedValue([
      { amount: 30000, status: 'SUCCEEDED' },
      { amount: 15000, status: 'CREATED' },
    ]);

    const summary = await service.getBudgetSummary(ownerId, projectId);
    expect(summary.originalEstimatedBudget).toBe(100000);
    expect(summary.agreedContractsTotal).toBe(80000);
    expect(summary.approvedAdditionalCosts).toBe(10000);
    expect(summary.totalApprovedCommitment).toBe(90000);
    expect(summary.paidAmount).toBe(30000);
    expect(summary.pendingPaymentAmount).toBe(15000);
    expect(summary.remainingBalance).toBe(60000);
  });

  it('blocks non-owner from deciding a change order and enforces optimistic concurrency', async () => {
    prisma.engineeringProject.findFirst.mockResolvedValue({
      id: projectId,
      ownerUserId: ownerId,
      members: [{ id: 'm1', userId: memberId, status: EngineeringMemberStatus.ACCEPTED }],
      transactions: [],
    });

    await expect(
      service.decideChangeOrder(memberId, projectId, changeOrderId, {
        decision: 'APPROVE',
      }),
    ).rejects.toThrow(ForbiddenException);

    // Owner with stale version -> 409 Conflict
    prisma.engineeringProjectChangeOrder.findFirst.mockResolvedValue({
      id: changeOrderId,
      projectId,
      status: EngineeringChangeOrderStatus.PENDING_APPROVAL,
      version: 3,
      amount: 5000,
    });

    await expect(
      service.decideChangeOrder(ownerId, projectId, changeOrderId, {
        decision: 'APPROVE',
        expectedVersion: 2,
      }),
    ).rejects.toThrow(ConflictException);
  });
});

describe('EngineeringLibraryService (Phase 5 — File Access Control)', () => {
  const ownerId = '11111111-1111-4111-8111-111111111111';
  const memberId = '22222222-2222-4222-8222-222222222222';
  const projectId = '33333333-3333-4333-8333-333333333333';
  const fileId = '55555555-5555-4555-8555-555555555555';

  let prisma: any;
  let service: EngineeringLibraryService;

  beforeEach(() => {
    prisma = {
      engineeringProject: { findFirst: jest.fn() },
      engineeringProjectFile: {
        findFirst: jest.fn(),
        findMany: jest.fn(),
        count: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
      },
      engineeringProjectFileVersion: { create: jest.fn() },
      auditLog: { create: jest.fn() },
      $transaction: jest.fn((cb: (tx: any) => Promise<any>) => cb(prisma)),
    };
    service = new EngineeringLibraryService(prisma);
  });

  it('rejects unsupported dangerous MIME types (e.g. application/x-msdownload)', async () => {
    prisma.engineeringProject.findFirst.mockResolvedValue({
      id: projectId,
      ownerUserId: ownerId,
      members: [],
    });

    await expect(
      service.createProjectFile(ownerId, projectId, {
        title: 'malware.exe',
        category: 'OTHER',
        visibility: EngineeringFileVisibility.OWNER_ONLY,
        storageKey: 'uploads/bad.exe',
        mimeType: 'application/x-msdownload',
        sizeBytes: 1024,
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('blocks an accepted project member from downloading an OWNER_ONLY file', async () => {
    prisma.engineeringProject.findFirst.mockResolvedValue({
      id: projectId,
      ownerUserId: ownerId,
      members: [{ id: 'm1', userId: memberId, status: EngineeringMemberStatus.ACCEPTED, transactionId: null }],
    });
    prisma.engineeringProjectFile.findFirst.mockResolvedValue({
      id: fileId,
      projectId,
      visibility: EngineeringFileVisibility.OWNER_ONLY,
      transactionId: null,
      versions: [{ versionNumber: 1, storageKey: 'uploads/private.pdf', mimeType: 'application/pdf', sizeBytes: 2048 }],
    });

    await expect(
      service.authorizeFileDownload(memberId, projectId, fileId),
    ).rejects.toThrow(ForbiddenException);
  });
});
