import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import * as crypto from 'crypto';
import { Prisma, UleActionType } from '@prisma/client';
import { PrismaService } from '../../../core/database/prisma.service';
import { RedisService } from '../../../core/redis/redis.service';
import { ULE_CACHE_KEYS } from '../constants/ule-sections.constant';
import {
  ExecuteUleActionDto,
  UpsertUleActionPolicyDto,
} from '../dto/ule-action-execution.dto';
import {
  UleActionPolicyEvaluatorService,
  UleViewerContext,
} from './action-policy-evaluator.service';
import { UleSectionRegistryService } from './section-registry.service';

export interface UleActionExecutionResult {
  transactionId: string;
  transactionType: string;
  currentStatus: string;
  sectionSlug: string;
  actionType: UleActionType;
  authoritativeUnitPrice: number;
  quantity: number;
  totalAmount: number;
  currency: string;
  idempotentReplay: boolean;
}

/**
 * Strict compatibility matrix preventing admins from binding an Action
 * to an incompatible Transaction Center Workflow.
 */
export const ALLOWED_WORKFLOWS_BY_ACTION: Record<UleActionType, readonly string[]> = {
  [UleActionType.DIRECT_PURCHASE]: ['ORDER', 'PURCHASE_REQUEST'],
  [UleActionType.REQUEST_QUOTE]: ['RFQ', 'PURCHASE_REQUEST'],
  [UleActionType.RESERVATION]: ['BOOKING', 'REAL_ESTATE_WORKFLOW'],
  [UleActionType.INSTALLMENT_PURCHASE]: ['ORDER', 'PURCHASE_REQUEST'],
  [UleActionType.NEGOTIATION]: ['REAL_ESTATE_WORKFLOW', 'PURCHASE_REQUEST', 'RFQ'],
  [UleActionType.COUNTER_OFFER]: ['REAL_ESTATE_WORKFLOW', 'PURCHASE_REQUEST'],
  [UleActionType.RENTAL_REQUEST]: ['REAL_ESTATE_WORKFLOW', 'BOOKING'],
  [UleActionType.SERVICE_BOOKING]: ['BOOKING', 'RFQ'],
  [UleActionType.INSPECTION_BOOKING]: ['LIVE_VIEWING', 'BOOKING'],
  [UleActionType.CUSTOM_PURCHASE_REQUEST]: ['PURCHASE_REQUEST', 'RFQ'],
};

@Injectable()
export class UleActionExecutionService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
    private readonly sectionRegistry: UleSectionRegistryService,
    private readonly policyEvaluator: UleActionPolicyEvaluatorService,
  ) {}

  /**
   * Deterministic 68-char idempotency key (fits safely in VarChar(120))
   * scoped strictly to (buyerUserId, listingId, actionType, clientKey).
   */
  buildScopedIdempotencyKey(
    buyerUserId: string,
    listingId: string,
    actionType: UleActionType,
    clientKey: string,
  ): string {
    const hash = crypto
      .createHash('sha256')
      .update(`${buyerUserId}:${listingId}:${actionType}:${clientKey}`)
      .digest('hex');
    return `ule:${hash}`;
  }

  async executeAction(
    listingId: string,
    actionType: UleActionType,
    dto: ExecuteUleActionDto,
    viewer: UleViewerContext,
  ): Promise<UleActionExecutionResult> {
    if (!viewer.userId) {
      throw new ForbiddenException('Authentication is required to execute actions.');
    }

    const scopedIdempotencyKey = this.buildScopedIdempotencyKey(
      viewer.userId,
      listingId,
      actionType,
      dto.idempotencyKey,
    );

    // 1. Fast idempotency replay check before acquiring lock
    const existingBeforeLock = await this.findExistingIdempotentTx(
      viewer.userId,
      scopedIdempotencyKey,
      listingId,
      actionType,
      dto.quantity ?? 1,
    );
    if (existingBeforeLock) {
      return existingBeforeLock;
    }

    // 2. Concurrency lock (prevents duplicate parallel submissions)
    const lockKey = `ule:lock:exec:${viewer.userId}:${listingId}:${actionType}`;
    const lockToken = await this.acquireSafeLock(lockKey);
    if (!lockToken) {
      throw new ConflictException(
        'Another request for this action is already in progress. Please retry.',
      );
    }

    try {
      // 3. Load authoritative listing from DB (never trust client price/stock/status)
      const listing = await this.prisma.listing.findUnique({
        where: { id: listingId },
        select: {
          id: true,
          accountId: true,
          price: true,
          currency: true,
          listingKind: true,
          moderationStatus: true,
          publicationStatus: true,
          availabilityStatus: true,
          availableQuantity: true,
          isAdminSuspended: true,
          deletedAt: true,
          attributes: true,
          category: {
            select: { slug: true, parent: { select: { slug: true } } },
          },
        },
      });

      if (!listing || listing.deletedAt || listing.isAdminSuspended) {
        throw new NotFoundException('Listing not found or unavailable.');
      }

      const sectionSlug = this.sectionRegistry.resolveSectionSlug(
        listing.category?.slug,
        listing.category?.parent?.slug,
      );

      // 4. Re-evaluate Action Policy on Backend
      const evaluated = await this.policyEvaluator.evaluateActions(
        {
          id: listing.id,
          accountId: listing.accountId,
          sectionSlug,
          listingKind: listing.listingKind,
          moderationStatus: listing.moderationStatus,
          publicationStatus: listing.publicationStatus,
          availabilityStatus: listing.availabilityStatus,
          availableQuantity: listing.availableQuantity,
          isAdminSuspended: listing.isAdminSuspended,
          deletedAt: listing.deletedAt,
          attributes:
            listing.attributes && typeof listing.attributes === 'object'
              ? (listing.attributes as Record<string, unknown>)
              : {},
        },
        viewer,
      );

      const matched = evaluated.find((a) => a.actionType === actionType);
      if (!matched || !matched.enabled || !matched.allowed) {
        throw new ForbiddenException({
          message: 'Action is not permitted for this listing.',
          reasonCode: matched?.reasonCode ?? 'ACTION_NOT_ALLOWED',
        });
      }

      const requestedQty = dto.quantity ?? 1;
      const section = this.sectionRegistry.getSection(sectionSlug);
      const consumesStock =
        section.supportsQuantity &&
        (actionType === UleActionType.DIRECT_PURCHASE ||
          actionType === UleActionType.RESERVATION);

      if (consumesStock && requestedQty > listing.availableQuantity) {
        throw new BadRequestException(
          `Requested quantity (${requestedQty}) exceeds available stock (${listing.availableQuantity}).`,
        );
      }

      const workflowCode = matched.workflowCode ?? 'PURCHASE_REQUEST';
      const unitPrice = Number(listing.price);
      const totalAmount = unitPrice * requestedQty;

      // 5. Atomic DB Transaction: re-check idempotency, atomically reserve stock if needed,
      // and create canonical CommerceTransaction + TransactionEvent together.
      try {
        const txResult = await this.prisma.$transaction(async (tx) => {
          const dup = await tx.commerceTransaction.findFirst({
            where: {
              buyerUserId: viewer.userId!,
              idempotencyKey: scopedIdempotencyKey,
            },
            select: {
              id: true,
              transactionType: true,
              currentStatus: true,
              sectionSlug: true,
            },
          });
          if (dup) {
            return { tx: dup, replay: true };
          }

          if (consumesStock) {
            const updated = await tx.listing.updateMany({
              where: {
                id: listing.id,
                availableQuantity: { gte: requestedQty },
                availabilityStatus: 'available',
                publicationStatus: 'published',
                moderationStatus: 'approved',
                isAdminSuspended: false,
                deletedAt: null,
              },
              data: {
                availableQuantity: { decrement: requestedQty },
              },
            });
            if (updated.count === 0) {
              throw new ConflictException(
                'Insufficient stock or listing state changed concurrently.',
              );
            }
          }

          const created = await tx.commerceTransaction.create({
            data: {
              transactionType: workflowCode,
              buyerUserId: viewer.userId!,
              sellerAccountId: listing.accountId,
              listingId: listing.id,
              sectionSlug,
              currentStatus: 'INITIATED',
              idempotencyKey: scopedIdempotencyKey,
            },
            select: {
              id: true,
              transactionType: true,
              currentStatus: true,
              sectionSlug: true,
            },
          });

          if ((tx as any).transactionEvent?.create) {
            await (tx as any).transactionEvent.create({
              data: {
                transactionId: created.id,
                actorType: 'buyer',
                actorId: viewer.userId!,
                eventType: 'ULE_ACTION_INITIATED',
                toStatus: 'INITIATED',
                payloadJson: {
                  actionType,
                  workflowCode,
                  authoritativeUnitPrice: unitPrice,
                  quantity: requestedQty,
                  totalAmount,
                  currency: listing.currency,
                  selectedVariant: dto.selectedVariant ?? null,
                },
              },
            });
          }

          return { tx: created, replay: false };
        });

        if (consumesStock && !txResult.replay) {
          await this.redis
            .del(ULE_CACHE_KEYS.listingDetails(listing.id))
            .catch(() => undefined);
        }

        return {
          transactionId: txResult.tx.id,
          transactionType: txResult.tx.transactionType,
          currentStatus: txResult.tx.currentStatus,
          sectionSlug: txResult.tx.sectionSlug ?? sectionSlug,
          actionType,
          authoritativeUnitPrice: unitPrice,
          quantity: requestedQty,
          totalAmount,
          currency: listing.currency,
          idempotentReplay: txResult.replay,
        };
      } catch (err: any) {
        // Recover gracefully from DB unique constraint race (P2002)
        if (err?.code === 'P2002') {
          const recovered = await this.findExistingIdempotentTx(
            viewer.userId,
            scopedIdempotencyKey,
            listingId,
            actionType,
            requestedQty,
          );
          if (recovered) return recovered;
        }
        throw err;
      }
    } finally {
      await this.releaseSafeLock(lockKey, lockToken);
    }
  }

  // ---------------------------------------------------------------------------
  // Admin Action Policy Management with Strict Workflow Compatibility Validation
  // ---------------------------------------------------------------------------

  async listActionPolicies(sectionSlug?: string) {
    return this.prisma.uleActionPolicy.findMany({
      where: sectionSlug ? { sectionSlug } : undefined,
      orderBy: [{ sectionSlug: 'asc' }, { priority: 'asc' }],
    });
  }

  async upsertActionPolicy(dto: UpsertUleActionPolicyDto, adminId: string) {
    if (dto.workflowCode) {
      const allowedWorkflows = ALLOWED_WORKFLOWS_BY_ACTION[dto.actionType] ?? [];
      if (!allowedWorkflows.includes(dto.workflowCode)) {
        throw new BadRequestException(
          `Workflow "${dto.workflowCode}" is not compatible with action "${dto.actionType}". Allowed: ${allowedWorkflows.join(', ')}.`,
        );
      }
    }

    const existing = await this.prisma.uleActionPolicy.findFirst({
      where: {
        sectionSlug: dto.sectionSlug,
        listingTypeId: null,
        actionType: dto.actionType,
      },
    });

    const saved = existing
      ? await this.prisma.uleActionPolicy.update({
          where: { id: existing.id },
          data: {
            isEnabled: dto.isEnabled,
            ...(dto.workflowCode !== undefined
              ? { workflowCode: dto.workflowCode }
              : {}),
            ...(dto.requiresAuth !== undefined
              ? { requiresAuth: dto.requiresAuth }
              : {}),
            ...(dto.requiresVerifiedUser !== undefined
              ? { requiresVerifiedUser: dto.requiresVerifiedUser }
              : {}),
            ...(dto.requiresStock !== undefined
              ? { requiresStock: dto.requiresStock }
              : {}),
            ...(dto.priority !== undefined ? { priority: dto.priority } : {}),
            ...(dto.labelAr !== undefined ? { labelAr: dto.labelAr } : {}),
            ...(dto.labelEn !== undefined ? { labelEn: dto.labelEn } : {}),
            version: { increment: 1 },
            updatedByAdminId: adminId,
          },
        })
      : await this.prisma.uleActionPolicy.create({
          data: {
            sectionSlug: dto.sectionSlug,
            actionType: dto.actionType,
            isEnabled: dto.isEnabled,
            workflowCode:
              dto.workflowCode ??
              ALLOWED_WORKFLOWS_BY_ACTION[dto.actionType][0] ??
              'PURCHASE_REQUEST',
            requiresAuth: dto.requiresAuth ?? true,
            requiresVerifiedUser: dto.requiresVerifiedUser ?? false,
            requiresStock: dto.requiresStock ?? false,
            priority: dto.priority ?? 10,
            labelAr: dto.labelAr,
            labelEn: dto.labelEn,
            updatedByAdminId: adminId,
          },
        });

    await this.prisma.auditLog
      .create({
        data: {
          actorType: 'staff',
          actorId: adminId,
          action: 'ULE_ACTION_POLICY_UPSERT',
          targetEntity: 'ule_action_policy',
          targetId: saved.id,
          diffPayload: dto as unknown as Prisma.InputJsonValue,
        },
      })
      .catch(() => undefined);

    await this.redis
      .del(ULE_CACHE_KEYS.sectionPolicies(dto.sectionSlug))
      .catch(() => undefined);

    return saved;
  }

  private async findExistingIdempotentTx(
    buyerUserId: string,
    scopedIdempotencyKey: string,
    listingId: string,
    actionType: UleActionType,
    quantity: number,
  ): Promise<UleActionExecutionResult | null> {
    const existingTx = await this.prisma.commerceTransaction.findFirst({
      where: {
        buyerUserId,
        idempotencyKey: scopedIdempotencyKey,
      },
      select: {
        id: true,
        transactionType: true,
        currentStatus: true,
        sectionSlug: true,
      },
    });
    if (!existingTx) return null;

    const listing = await this.prisma.listing.findUnique({
      where: { id: listingId },
      select: { price: true, currency: true },
    });
    const unitPrice = Number(listing?.price ?? 0);
    return {
      transactionId: existingTx.id,
      transactionType: existingTx.transactionType,
      currentStatus: existingTx.currentStatus,
      sectionSlug: existingTx.sectionSlug ?? 'home-appliances',
      actionType,
      authoritativeUnitPrice: unitPrice,
      quantity,
      totalAmount: unitPrice * quantity,
      currency: listing?.currency ?? 'EGP',
      idempotentReplay: true,
    };
  }

  private async acquireSafeLock(key: string): Promise<string | null> {
    try {
      if (typeof (this.redis as any).acquireLock === 'function') {
        return await (this.redis as any).acquireLock(key, 10);
      }
      return 'fallback-lock';
    } catch {
      return 'fallback-lock';
    }
  }

  private async releaseSafeLock(key: string, token: string): Promise<void> {
    if (token === 'fallback-lock') return;
    try {
      if (typeof (this.redis as any).releaseLock === 'function') {
        await (this.redis as any).releaseLock(key, token);
      }
    } catch {
      // Ignore lock release errors
    }
  }
}
