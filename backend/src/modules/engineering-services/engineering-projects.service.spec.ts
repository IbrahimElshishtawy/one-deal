import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import {
  EngineeringMemberStatus,
  EngineeringMilestoneStatus,
} from '@prisma/client';
import { EngineeringProjectsService } from './engineering-projects.service';

describe('EngineeringProjectsService (Phase 4 — Security & Lifecycle)', () => {
  const ownerId = '11111111-1111-4111-8111-111111111111';
  const strangerId = '22222222-2222-4222-8222-222222222222';
  const memberId = '33333333-3333-4333-8333-333333333333';
  const projectId = '44444444-4444-4444-8444-444444444444';
  const milestoneId = '55555555-5555-4555-8555-555555555555';
  const txId = '66666666-6666-4666-8666-666666666666';

  let prisma: any;
  let service: EngineeringProjectsService;

  beforeEach(() => {
    prisma = {
      engineeringProject: {
        findFirst: jest.fn(),
        findUnique: jest.fn(),
        findMany: jest.fn(),
        count: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
      },
      commerceTransaction: { findFirst: jest.fn() },
      engineeringProjectTransaction: { upsert: jest.fn() },
      engineeringProjectMember: {
        create: jest.fn(),
        findFirst: jest.fn(),
        update: jest.fn(),
      },
      engineeringProjectMilestone: {
        create: jest.fn(),
        findFirst: jest.fn(),
        update: jest.fn(),
      },
      engineeringProjectMilestoneUpdate: { create: jest.fn() },
      $transaction: jest.fn((cb: (tx: any) => Promise<any>) => cb(prisma)),
    };
    service = new EngineeringProjectsService(prisma);
  });

  it('blocks non-owner / unaccepted user from opening a project (IDOR)', async () => {
    prisma.engineeringProject.findFirst.mockResolvedValue({
      id: projectId,
      ownerUserId: ownerId,
      members: [],
    });

    await expect(
      service.getProjectDetail(strangerId, projectId),
    ).rejects.toThrow(ForbiddenException);
  });

  it('rejects linking a non-engineering transaction (e.g. real-estate) to a project', async () => {
    prisma.engineeringProject.findFirst.mockResolvedValue({
      id: projectId,
      ownerUserId: ownerId,
      members: [],
    });
    prisma.commerceTransaction.findFirst.mockResolvedValue({
      id: txId,
      buyerUserId: ownerId,
      sectionSlug: 'real-estate',
    });

    await expect(
      service.linkTransaction(ownerId, projectId, { transactionId: txId }),
    ).rejects.toThrow(BadRequestException);
  });

  it('blocks project owner from directly mutating provider milestone progress', async () => {
    prisma.engineeringProject.findFirst.mockResolvedValue({
      id: projectId,
      ownerUserId: ownerId,
      members: [],
    });

    await expect(
      service.updateMilestoneProgress(ownerId, projectId, milestoneId, {
        status: EngineeringMilestoneStatus.IN_PROGRESS,
        progressPercent: 80,
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('blocks modifying an already APPROVED milestone and enforces optimistic concurrency', async () => {
    prisma.engineeringProject.findFirst.mockResolvedValue({
      id: projectId,
      ownerUserId: ownerId,
      members: [{ id: 'm1', userId: memberId, status: EngineeringMemberStatus.ACCEPTED }],
    });
    prisma.engineeringProjectMilestone.findFirst.mockResolvedValue({
      id: milestoneId,
      projectId,
      status: EngineeringMilestoneStatus.APPROVED,
      version: 3,
    });

    await expect(
      service.updateMilestoneProgress(memberId, projectId, milestoneId, {
        status: EngineeringMilestoneStatus.IN_PROGRESS,
        progressPercent: 50,
      }),
    ).rejects.toThrow(BadRequestException);

    // Concurrent version mismatch check
    prisma.engineeringProjectMilestone.findFirst.mockResolvedValue({
      id: milestoneId,
      projectId,
      status: EngineeringMilestoneStatus.IN_PROGRESS,
      version: 4,
    });

    await expect(
      service.updateMilestoneProgress(memberId, projectId, milestoneId, {
        status: EngineeringMilestoneStatus.SUBMITTED,
        progressPercent: 100,
        expectedVersion: 3,
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('requires a reason when buyer rejects a submitted milestone and records audit update on approve', async () => {
    prisma.engineeringProject.findFirst.mockResolvedValue({
      id: projectId,
      ownerUserId: ownerId,
      members: [],
    });

    await expect(
      service.reviewMilestone(ownerId, projectId, milestoneId, {
        decision: 'REJECT',
      }),
    ).rejects.toThrow(BadRequestException);

    prisma.engineeringProjectMilestone.findFirst.mockResolvedValue({
      id: milestoneId,
      projectId,
      status: EngineeringMilestoneStatus.SUBMITTED,
      version: 2,
    });
    prisma.engineeringProjectMilestone.update.mockResolvedValue({
      id: milestoneId,
      status: EngineeringMilestoneStatus.APPROVED,
      progressPercent: 100,
    });

    const approved = await service.reviewMilestone(ownerId, projectId, milestoneId, {
      decision: 'APPROVE',
      expectedVersion: 2,
    });

    expect(approved.status).toBe(EngineeringMilestoneStatus.APPROVED);
    expect(prisma.engineeringProjectMilestoneUpdate.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ action: 'BUYER_APPROVED' }),
      }),
    );
  });
});
