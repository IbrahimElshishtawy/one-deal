import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import {
  Prisma,
  UnifiedTransactionStatus,
  WorkflowVersionStatus,
} from '@prisma/client';
import { WorkflowsService } from './workflows.service';

describe('WorkflowsService', () => {
  let service: WorkflowsService;
  let prisma: any;

  const validSteps = [
    {
      stepKey: 'start',
      nameEn: 'Start',
      nameAr: 'بداية',
      sortOrder: 1,
      mappedMainStatus: UnifiedTransactionStatus.INITIATED,
      isMandatory: true,
      isTerminal: false,
      allowCancellation: true,
      responsibleRoles: ['BUYER'],
    },
    {
      stepKey: 'done',
      nameEn: 'Done',
      nameAr: 'منتهي',
      sortOrder: 2,
      mappedMainStatus: UnifiedTransactionStatus.COMPLETED,
      isMandatory: true,
      isTerminal: true,
      allowCancellation: false,
      responsibleRoles: ['BUYER'],
    },
  ];

  const validTransitions = [
    {
      fromStepKey: 'start',
      toStepKey: 'done',
      actionKey: 'finish',
      labelEn: 'Finish',
      labelAr: 'إنهاء',
      allowedRoles: ['BUYER'],
    },
  ];

  beforeEach(() => {
    prisma = {
      workflowDefinition: {
        findFirst: jest.fn(),
        findUnique: jest.fn(),
        update: jest.fn(),
        updateMany: jest.fn(),
      },
      workflowVersion: {
        findUnique: jest.fn(),
        findFirst: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
      },
      workflowTransition: {
        findUnique: jest.fn(),
        findMany: jest.fn(),
      },
      workflowStep: {
        findUnique: jest.fn(),
      },
      commerceTransaction: {
        count: jest.fn(),
      },
      transactionStatusConfig: {
        findUnique: jest.fn(),
        upsert: jest.fn(),
      },
      auditLog: {
        create: jest.fn(),
      },
      $transaction: jest.fn((cb: any) => cb(prisma)),
    };

    service = new WorkflowsService(prisma);
  });

  it('rejects getActiveWorkflow when sectionSlug is empty', async () => {
    await expect(service.getActiveWorkflow('')).rejects.toThrow(
      BadRequestException,
    );
  });

  it('rejects illegal transition and unauthorized role in evaluateTransition', async () => {
    prisma.workflowTransition.findUnique.mockResolvedValueOnce(null);
    await expect(
      service.evaluateTransition('ver-1', 'start', 'invalid', 'BUYER'),
    ).rejects.toThrow(ConflictException);

    prisma.workflowTransition.findUnique.mockResolvedValueOnce({
      fromStepKey: 'start',
      toStepKey: 'done',
      actionKey: 'finish',
      allowedRoles: ['SELLER'],
    });
    await expect(
      service.evaluateTransition('ver-1', 'start', 'finish', 'BUYER'),
    ).rejects.toThrow(ForbiddenException);
  });

  it('returns 0 impacted transactions in previewVersion when definition has no activeVersionId', async () => {
    prisma.workflowVersion.findUnique.mockResolvedValue({
      id: 'ver-1',
      versionNumber: 1,
      status: WorkflowVersionStatus.DRAFT,
      definition: { id: 'def-1', activeVersionId: null },
      steps: validSteps,
      transitions: validTransitions,
    });

    const preview = await service.previewVersion('ver-1');

    expect(preview.impact.activeTransactionsRetainingPreviousVersion).toBe(0);
    expect(prisma.commerceTransaction.count).not.toHaveBeenCalled();
  });

  it('counts only transactions locked to previous activeVersionId in previewVersion', async () => {
    prisma.workflowVersion.findUnique.mockResolvedValue({
      id: 'ver-2',
      versionNumber: 2,
      status: WorkflowVersionStatus.DRAFT,
      definition: { id: 'def-1', activeVersionId: 'ver-1' },
      steps: validSteps,
      transitions: validTransitions,
    });
    prisma.commerceTransaction.count.mockResolvedValue(7);

    const preview = await service.previewVersion('ver-2');

    expect(preview.impact.activeTransactionsRetainingPreviousVersion).toBe(7);
    expect(prisma.commerceTransaction.count).toHaveBeenCalledWith({
      where: {
        workflowVersionId: 'ver-1',
        mainStatus: { notIn: ['COMPLETED', 'CANCELLED', 'EXPIRED'] },
      },
    });
  });

  it('publishes a DRAFT version atomically, archives previous version, and writes AuditLog', async () => {
    prisma.workflowVersion.findUnique.mockResolvedValue({
      id: 'ver-2',
      workflowDefinitionId: 'def-1',
      versionNumber: 2,
      status: WorkflowVersionStatus.DRAFT,
      definition: { id: 'def-1', activeVersionId: 'ver-1' },
      steps: validSteps,
      transitions: validTransitions,
    });
    prisma.workflowDefinition.updateMany.mockResolvedValue({ count: 1 });
    prisma.workflowVersion.update.mockResolvedValue({
      id: 'ver-2',
      status: WorkflowVersionStatus.PUBLISHED,
    });

    const res = await service.publishVersion('staff-1', 'ver-2', {
      reason: 'Rollout v2 workflow',
    });

    expect(res.status).toBe(WorkflowVersionStatus.PUBLISHED);
    expect(prisma.workflowDefinition.updateMany).toHaveBeenCalledWith({
      where: { id: 'def-1', activeVersionId: 'ver-1' },
      data: { activeVersionId: 'ver-2' },
    });
    expect(prisma.workflowVersion.update).toHaveBeenCalledWith({
      where: { id: 'ver-1' },
      data: { status: WorkflowVersionStatus.ARCHIVED },
    });
    expect(prisma.auditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          actorId: 'staff-1',
          action: 'WORKFLOW_VERSION_PUBLISHED',
          targetId: 'ver-2',
        }),
      }),
    );
  });

  it('rejects concurrent publish when conditional updateMany returns count 0', async () => {
    prisma.workflowVersion.findUnique.mockResolvedValue({
      id: 'ver-2',
      workflowDefinitionId: 'def-1',
      versionNumber: 2,
      status: WorkflowVersionStatus.DRAFT,
      definition: { id: 'def-1', activeVersionId: 'ver-1' },
      steps: validSteps,
      transitions: validTransitions,
    });
    prisma.workflowDefinition.updateMany.mockResolvedValue({ count: 0 });

    await expect(
      service.publishVersion('staff-1', 'ver-2', {
        reason: 'Concurrent publish attempt',
      }),
    ).rejects.toThrow(ConflictException);
    expect(prisma.auditLog.create).not.toHaveBeenCalled();
  });

  it('maps P2002 unique constraint collision on concurrent draft creation to ConflictException', async () => {
    prisma.workflowDefinition.findUnique.mockResolvedValue({ id: 'def-1' });
    prisma.workflowVersion.findFirst.mockResolvedValue({ versionNumber: 1 });
    prisma.workflowVersion.create.mockRejectedValue(
      new Prisma.PrismaClientKnownRequestError('Unique constraint failed', {
        code: 'P2002',
        clientVersion: '5.22.0',
      }),
    );

    await expect(
      service.createDraftVersion('staff-1', 'def-1', {
        steps: validSteps,
        transitions: validTransitions,
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('writes AuditLog with before/after diff on upsertStatusConfig', async () => {
    prisma.transactionStatusConfig.findUnique.mockResolvedValue({
      id: 'st-1',
      statusKey: UnifiedTransactionStatus.INITIATED,
      labelEn: 'Old',
      labelAr: 'قديم',
      isTerminal: false,
      allowedDomains: [],
      allowedRoles: [],
    });
    prisma.transactionStatusConfig.upsert.mockResolvedValue({
      id: 'st-1',
      statusKey: UnifiedTransactionStatus.INITIATED,
      labelEn: 'Initiated',
      labelAr: 'مبتدأ',
      isTerminal: false,
      allowedDomains: ['cars'],
      allowedRoles: ['BUYER'],
    });

    await service.upsertStatusConfig('staff-1', {
      statusKey: UnifiedTransactionStatus.INITIATED,
      labelEn: 'Initiated',
      labelAr: 'مبتدأ',
      isTerminal: false,
      allowedDomains: ['cars'],
      allowedRoles: ['BUYER'],
      reason: 'Update AR/EN display labels',
    });

    expect(prisma.auditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          actorId: 'staff-1',
          action: 'TRANSACTION_STATUS_CONFIG_UPDATED',
          targetEntity: 'TransactionStatusConfig',
        }),
      }),
    );
  });
});
