import {
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  AgreementStatus,
  Prisma,
  UnifiedTransactionStatus,
} from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import {
  AcceptAgreementDto,
  CreateAgreementDto,
  ReviseAgreementDto,
} from './dto/agreement.dto';

@Injectable()
export class AgreementsService {
  constructor(private readonly prisma: PrismaService) {}

  private async verifyParticipant(userId: string, transactionId: string) {
    const tx = await this.prisma.commerceTransaction.findUnique({
      where: { id: transactionId },
    });
    if (!tx) {
      throw new NotFoundException('Transaction not found');
    }

    if (tx.buyerUserId === userId) {
      return { transaction: tx, role: 'BUYER' as const };
    }

    const member = await this.prisma.accountMember.findFirst({
      where: { userId, accountId: tx.sellerAccountId },
      select: { id: true },
    });
    if (member) {
      return { transaction: tx, role: 'SELLER' as const };
    }

    throw new ForbiddenException(
      'You are not an authorized participant in this transaction',
    );
  }

  async createFromTransaction(
    userId: string,
    transactionId: string,
    dto: CreateAgreementDto,
  ) {
    const { transaction, role } = await this.verifyParticipant(
      userId,
      transactionId,
    );

    const existing = await this.prisma.transactionAgreement.findUnique({
      where: { transactionId },
      include: { versions: { orderBy: { versionNumber: 'desc' }, take: 1 } },
    });
    if (existing) {
      throw new ConflictException(
        'An agreement already exists for this transaction',
      );
    }

    // Authoritative server-side commercial terms from accepted offer (never trust client totals)
    const acceptedOffer = transaction.acceptedOfferId
      ? await this.prisma.offer.findUnique({
          where: { id: transaction.acceptedOfferId },
          include: { items: true },
        })
      : null;

    const currency = acceptedOffer?.currency ?? 'EGP';
    const totalAmount = acceptedOffer?.totalAmount ?? new Prisma.Decimal(0);
    const itemsSnapshot = (acceptedOffer?.items ?? []).map((item) => ({
      name: item.name,
      quantity: item.quantity.toString(),
      unit: item.unit,
      unitPrice: item.unitPrice.toString(),
      lineTotal: item.lineTotal.toString(),
    }));

    return this.prisma.$transaction(async (tx) => {
      const agreement = await tx.transactionAgreement.create({
        data: {
          transactionId,
          status: AgreementStatus.PENDING_ACCEPTANCE,
          currentVersionNumber: 1,
          currency,
          totalAmount,
          versions: {
            create: {
              versionNumber: 1,
              createdByRole: role,
              createdByUserId: userId,
              currency,
              totalAmount,
              itemsSnapshot,
              paymentTerms: dto.paymentTerms ?? acceptedOffer?.terms ?? null,
              deliveryTerms: dto.deliveryTerms ?? null,
              cancellationTerms: dto.cancellationTerms ?? null,
              additionalTerms: dto.additionalTerms ?? acceptedOffer?.notes ?? null,
            },
          },
        },
        include: { versions: true, acceptances: true },
      });

      await tx.transactionEvent.create({
        data: {
          transactionId,
          eventType: 'AGREEMENT_CREATED',
          actorType: role,
          actorId: userId,
          toStatus: UnifiedTransactionStatus.AGREEMENT_PENDING,
          summary: 'Transaction agreement v1 generated',
          payload: {
            agreementId: agreement.id,
            versionNumber: 1,
            totalAmount: totalAmount.toString(),
            currency,
          },
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'TransactionAgreement',
          aggregateId: agreement.id,
          eventType: 'agreement.created',
          payload: {
            agreementId: agreement.id,
            transactionId,
            buyerUserId: transaction.buyerUserId,
            sellerAccountId: transaction.sellerAccountId,
          },
        },
      });

      return agreement;
    });
  }

  async getAgreement(userId: string, transactionId: string) {
    await this.verifyParticipant(userId, transactionId);

    const agreement = await this.prisma.transactionAgreement.findUnique({
      where: { transactionId },
      include: {
        versions: { orderBy: { versionNumber: 'desc' }, take: 1 },
        acceptances: { orderBy: { acceptedAt: 'asc' } },
      },
    });
    if (!agreement) {
      throw new NotFoundException('Agreement not found for this transaction');
    }
    return agreement;
  }

  async getHistory(userId: string, transactionId: string) {
    await this.verifyParticipant(userId, transactionId);

    const agreement = await this.prisma.transactionAgreement.findUnique({
      where: { transactionId },
      include: {
        versions: { orderBy: { versionNumber: 'desc' } },
        acceptances: { orderBy: { acceptedAt: 'asc' } },
      },
    });
    if (!agreement) {
      throw new NotFoundException('Agreement not found for this transaction');
    }
    return agreement;
  }

  async reviseAgreement(
    userId: string,
    transactionId: string,
    dto: ReviseAgreementDto,
  ) {
    const { transaction, role } = await this.verifyParticipant(
      userId,
      transactionId,
    );

    const agreement = await this.prisma.transactionAgreement.findUnique({
      where: { transactionId },
      include: {
        versions: { orderBy: { versionNumber: 'desc' }, take: 1 },
      },
    });
    if (!agreement) {
      throw new NotFoundException('Agreement not found');
    }
    if (agreement.status === AgreementStatus.CONFIRMED) {
      throw new ConflictException(
        'Finalized agreement is immutable and cannot be revised directly',
      );
    }
    if (agreement.status === AgreementStatus.VOIDED) {
      throw new ConflictException('Voided agreement cannot be revised');
    }

    const latestVersion = agreement.versions[0];
    const nextVersionNumber = agreement.currentVersionNumber + 1;

    return this.prisma.$transaction(async (tx) => {
      const lock = await tx.transactionAgreement.updateMany({
        where: {
          id: agreement.id,
          version: dto.expectedVersion,
          status: { notIn: [AgreementStatus.CONFIRMED, AgreementStatus.VOIDED] },
        },
        data: {
          currentVersionNumber: nextVersionNumber,
          status: AgreementStatus.REVISED,
          version: { increment: 1 },
        },
      });

      if (lock.count === 0) {
        throw new ConflictException(
          'Agreement revision conflict: version changed or agreement already finalized',
        );
      }

      const newVer = await tx.agreementVersion.create({
        data: {
          agreementId: agreement.id,
          versionNumber: nextVersionNumber,
          createdByRole: role,
          createdByUserId: userId,
          currency: agreement.currency,
          totalAmount: agreement.totalAmount,
          itemsSnapshot: (latestVersion?.itemsSnapshot ??
            []) as Prisma.InputJsonValue,
          paymentTerms:
            dto.paymentTerms !== undefined
              ? dto.paymentTerms
              : latestVersion?.paymentTerms,
          deliveryTerms:
            dto.deliveryTerms !== undefined
              ? dto.deliveryTerms
              : latestVersion?.deliveryTerms,
          cancellationTerms:
            dto.cancellationTerms !== undefined
              ? dto.cancellationTerms
              : latestVersion?.cancellationTerms,
          additionalTerms:
            dto.additionalTerms !== undefined
              ? dto.additionalTerms
              : latestVersion?.additionalTerms,
          revisionReason: dto.revisionReason.trim(),
        },
      });

      await tx.transactionEvent.create({
        data: {
          transactionId,
          eventType: 'AGREEMENT_REVISED',
          actorType: role,
          actorId: userId,
          summary: `Agreement revised to v${nextVersionNumber}`,
          payload: {
            agreementId: agreement.id,
            versionNumber: nextVersionNumber,
            reason: dto.revisionReason.trim(),
          },
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'TransactionAgreement',
          aggregateId: agreement.id,
          eventType: 'agreement.revised',
          payload: {
            agreementId: agreement.id,
            transactionId,
            versionNumber: nextVersionNumber,
            buyerUserId: transaction.buyerUserId,
            sellerAccountId: transaction.sellerAccountId,
          },
        },
      });

      return newVer;
    });
  }

  async acceptAgreement(
    userId: string,
    transactionId: string,
    dto: AcceptAgreementDto,
    ipAddress?: string,
  ) {
    const { transaction, role } = await this.verifyParticipant(
      userId,
      transactionId,
    );

    const agreement = await this.prisma.transactionAgreement.findUnique({
      where: { transactionId },
      include: {
        versions: { orderBy: { versionNumber: 'desc' }, take: 1 },
        acceptances: true,
      },
    });
    if (!agreement) {
      throw new NotFoundException('Agreement not found');
    }
    if (agreement.status === AgreementStatus.CONFIRMED) {
      throw new ConflictException('Agreement is already finalized');
    }
    if (agreement.currentVersionNumber !== dto.versionNumber) {
      throw new ConflictException(
        `Stale agreement version: current version is ${agreement.currentVersionNumber}`,
      );
    }

    const alreadyAccepted = agreement.acceptances.some(
      (a) =>
        a.versionNumber === dto.versionNumber && a.actorRole === role,
    );
    if (alreadyAccepted) {
      throw new ConflictException(
        `${role} has already accepted agreement version ${dto.versionNumber}`,
      );
    }

    return this.prisma.$transaction(async (tx) => {
      try {
        await tx.agreementAcceptance.create({
          data: {
            agreementId: agreement.id,
            versionNumber: dto.versionNumber,
            actorRole: role,
            actorUserId: userId,
            ipAddress: ipAddress ?? null,
          },
        });
      } catch (err) {
        if (
          err instanceof Prisma.PrismaClientKnownRequestError &&
          err.code === 'P2002'
        ) {
          throw new ConflictException(
            `${role} has already accepted agreement version ${dto.versionNumber}`,
          );
        }
        throw err;
      }

      const acceptancesForVersion = await tx.agreementAcceptance.findMany({
        where: {
          agreementId: agreement.id,
          versionNumber: dto.versionNumber,
        },
      });
      const rolesAccepted = new Set(acceptancesForVersion.map((a) => a.actorRole));
      const isBothAccepted =
        rolesAccepted.has('BUYER') && rolesAccepted.has('SELLER');

      let finalStatus = agreement.status;
      if (isBothAccepted) {
        const currentVer = agreement.versions[0];
        const snapshot = {
          agreementId: agreement.id,
          transactionId,
          versionNumber: dto.versionNumber,
          currency: agreement.currency,
          totalAmount: agreement.totalAmount.toString(),
          items: currentVer?.itemsSnapshot ?? [],
          paymentTerms: currentVer?.paymentTerms ?? null,
          deliveryTerms: currentVer?.deliveryTerms ?? null,
          cancellationTerms: currentVer?.cancellationTerms ?? null,
          additionalTerms: currentVer?.additionalTerms ?? null,
          acceptedAt: new Date().toISOString(),
          acceptances: acceptancesForVersion.map((a) => ({
            role: a.actorRole,
            userId: a.actorUserId,
            acceptedAt: a.acceptedAt,
          })),
        };

        await tx.transactionAgreement.update({
          where: { id: agreement.id },
          data: {
            status: AgreementStatus.CONFIRMED,
            confirmedAt: new Date(),
            finalizedSnapshot: snapshot,
            version: { increment: 1 },
          },
        });

        await tx.commerceTransaction.update({
          where: { id: transactionId },
          data: {
            mainStatus: UnifiedTransactionStatus.CONFIRMED,
            currentStatus: UnifiedTransactionStatus.CONFIRMED,
            version: { increment: 1 },
          },
        });

        finalStatus = AgreementStatus.CONFIRMED;
      }

      await tx.transactionEvent.create({
        data: {
          transactionId,
          eventType: isBothAccepted
            ? 'AGREEMENT_CONFIRMED'
            : 'AGREEMENT_ACCEPTED_BY_PARTY',
          actorType: role,
          actorId: userId,
          toStatus: isBothAccepted
            ? UnifiedTransactionStatus.CONFIRMED
            : undefined,
          summary: isBothAccepted
            ? `Agreement v${dto.versionNumber} confirmed by both parties`
            : `Agreement v${dto.versionNumber} accepted by ${role}`,
          payload: {
            agreementId: agreement.id,
            versionNumber: dto.versionNumber,
            role,
          },
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'TransactionAgreement',
          aggregateId: agreement.id,
          eventType: isBothAccepted
            ? 'agreement.confirmed'
            : 'agreement.accepted',
          payload: {
            agreementId: agreement.id,
            transactionId,
            versionNumber: dto.versionNumber,
            actorRole: role,
            buyerUserId: transaction.buyerUserId,
            sellerAccountId: transaction.sellerAccountId,
          },
        },
      });

      return {
        agreementId: agreement.id,
        versionNumber: dto.versionNumber,
        acceptedByRole: role,
        status: finalStatus,
        finalized: isBothAccepted,
      };
    });
  }
}
