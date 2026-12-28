import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  Prisma,
  VehicleDocumentType,
  VehicleHistoryRecordType,
  VehicleRecordTrustStatus,
} from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';

export interface CreateGarageVehicleDto {
  make: string;
  model: string;
  year: number;
  trim?: string;
  fuelType?: string;
  transmission?: string;
  plateNumber?: string;
  color?: string;
  odometerKm?: number;
  imageUrl?: string;
  vin?: string;
  engineCapacity?: string;
  engineDetails?: string;
  vehicleType?: string;
  technicalSpecs?: Record<string, unknown>;
  warrantyStatus?: string;
  warrantyExpiresAt?: string;
  nextServiceDueAt?: string;
  nextServiceDueKm?: number;
}

export interface CreateVehicleDocumentDto {
  documentType: VehicleDocumentType;
  title: string;
  fileUrl: string;
  mimeType?: string;
  fileSizeBytes?: number;
  isSensitive?: boolean;
  issuedAt?: string;
  expiresAt?: string;
  notes?: string;
}

export interface GrantVehicleAccessDto {
  providerAccountId: string;
  maintenanceRequestId?: string;
  allowDocuments?: boolean;
  allowHistory?: boolean;
  allowVin?: boolean;
  expiresAt?: string;
}

export interface CreateVehicleHistoryDto {
  recordType: VehicleHistoryRecordType;
  occurredAt: string;
  odometerKm?: number;
  providerAccountId?: string;
  providerName?: string;
  title: string;
  description?: string;
  partsUsed?: Array<Record<string, unknown>>;
  costAmount?: number;
  currency?: string;
  attachmentUrls?: string[];
  dataSource?: string;
  importSourceName?: string;
  trustStatus?: VehicleRecordTrustStatus;
}

@Injectable()
export class AutomotiveGarageService {
  constructor(private readonly prisma: PrismaService) {}

  async createVehicle(userId: string, dto: CreateGarageVehicleDto) {
    if (!dto.make?.trim() || !dto.model?.trim()) {
      throw new BadRequestException('Make and model are required');
    }
    if (!dto.year || dto.year < 1950 || dto.year > new Date().getFullYear() + 2) {
      throw new BadRequestException('Invalid vehicle year');
    }
    if (dto.odometerKm !== undefined && dto.odometerKm < 0) {
      throw new BadRequestException('Odometer reading cannot be negative');
    }

    return this.prisma.garageVehicle.create({
      data: {
        ownerUserId: userId,
        make: dto.make.trim(),
        model: dto.model.trim(),
        year: dto.year,
        trim: dto.trim?.trim(),
        fuelType: dto.fuelType?.trim(),
        transmission: dto.transmission?.trim(),
        plateNumber: dto.plateNumber?.trim(),
        color: dto.color?.trim(),
        odometerKm: dto.odometerKm ?? 0,
        imageUrl: dto.imageUrl?.trim(),
        vin: dto.vin?.trim()?.toUpperCase(),
        engineCapacity: dto.engineCapacity?.trim(),
        engineDetails: dto.engineDetails?.trim(),
        vehicleType: dto.vehicleType?.trim(),
        technicalSpecs: (dto.technicalSpecs ?? {}) as Prisma.InputJsonValue,
        warrantyStatus: dto.warrantyStatus?.trim(),
        warrantyExpiresAt: dto.warrantyExpiresAt ? new Date(dto.warrantyExpiresAt) : null,
        nextServiceDueAt: dto.nextServiceDueAt ? new Date(dto.nextServiceDueAt) : null,
        nextServiceDueKm: dto.nextServiceDueKm ?? null,
      },
    });
  }

  async listMyVehicles(userId: string, includeArchived = false) {
    const vehicles = await this.prisma.garageVehicle.findMany({
      where: {
        ownerUserId: userId,
        ...(includeArchived ? {} : { isArchived: false }),
      },
      orderBy: { createdAt: 'desc' },
      include: {
        _count: {
          select: {
            documents: true,
            historyRecords: true,
            maintenanceRequests: true,
          },
        },
        historyRecords: {
          orderBy: { occurredAt: 'desc' },
          take: 1,
          select: {
            id: true,
            recordType: true,
            title: true,
            occurredAt: true,
            odometerKm: true,
            trustStatus: true,
          },
        },
      },
    });

    const alerts: Array<{ vehicleId: string; type: string; messageAr: string; messageEn: string }> = [];
    const now = new Date();
    const soonThreshold = new Date(now.getTime() + 30 * 24 * 60 * 60 * 1000);

    for (const v of vehicles) {
      if (v.nextServiceDueAt && v.nextServiceDueAt <= soonThreshold) {
        alerts.push({
          vehicleId: v.id,
          type: 'SERVICE_DUE',
          messageAr: `موعد الصيانة القادمة لسيارة ${v.make} ${v.model} قريب`,
          messageEn: `Upcoming service due soon for ${v.make} ${v.model}`,
        });
      }
      if (v.nextServiceDueKm && v.odometerKm >= v.nextServiceDueKm - 500) {
        alerts.push({
          vehicleId: v.id,
          type: 'ODOMETER_SERVICE_DUE',
          messageAr: `اقتربت قراءة العداد من موعد الصيانة لسيارة ${v.make} ${v.model}`,
          messageEn: `Odometer nearing service threshold for ${v.make} ${v.model}`,
        });
      }
      if (v.warrantyExpiresAt && v.warrantyExpiresAt <= soonThreshold && v.warrantyExpiresAt >= now) {
        alerts.push({
          vehicleId: v.id,
          type: 'WARRANTY_EXPIRING',
          messageAr: `الضمان قارب على الانتهاء لسيارة ${v.make} ${v.model}`,
          messageEn: `Warranty expiring soon for ${v.make} ${v.model}`,
        });
      }
    }

    return {
      totalVehicles: vehicles.length,
      vehicles: vehicles.map((v) => ({
        ...v,
        lastHistoryRecord: v.historyRecords[0] ?? null,
      })),
      alerts,
    };
  }

  async getOwnedVehicle(userId: string, vehicleId: string) {
    const vehicle = await this.prisma.garageVehicle.findUnique({
      where: { id: vehicleId },
      include: {
        documents: { orderBy: { createdAt: 'desc' } },
        accessGrants: {
          where: { revokedAt: null },
          orderBy: { grantedAt: 'desc' },
        },
        historyRecords: {
          orderBy: { occurredAt: 'desc' },
          take: 10,
        },
      },
    });
    if (!vehicle) {
      throw new NotFoundException('Vehicle not found');
    }
    if (vehicle.ownerUserId !== userId) {
      throw new ForbiddenException('You do not own this vehicle');
    }
    return vehicle;
  }

  async updateVehicle(userId: string, vehicleId: string, dto: Partial<CreateGarageVehicleDto>) {
    await this.assertOwnership(userId, vehicleId);
    if (dto.odometerKm !== undefined && dto.odometerKm < 0) {
      throw new BadRequestException('Odometer reading cannot be negative');
    }

    return this.prisma.garageVehicle.update({
      where: { id: vehicleId },
      data: {
        ...(dto.make !== undefined ? { make: dto.make.trim() } : {}),
        ...(dto.model !== undefined ? { model: dto.model.trim() } : {}),
        ...(dto.year !== undefined ? { year: dto.year } : {}),
        ...(dto.trim !== undefined ? { trim: dto.trim?.trim() } : {}),
        ...(dto.fuelType !== undefined ? { fuelType: dto.fuelType?.trim() } : {}),
        ...(dto.transmission !== undefined ? { transmission: dto.transmission?.trim() } : {}),
        ...(dto.plateNumber !== undefined ? { plateNumber: dto.plateNumber?.trim() } : {}),
        ...(dto.color !== undefined ? { color: dto.color?.trim() } : {}),
        ...(dto.odometerKm !== undefined ? { odometerKm: dto.odometerKm } : {}),
        ...(dto.imageUrl !== undefined ? { imageUrl: dto.imageUrl?.trim() } : {}),
        ...(dto.vin !== undefined ? { vin: dto.vin?.trim()?.toUpperCase() } : {}),
        ...(dto.engineCapacity !== undefined ? { engineCapacity: dto.engineCapacity?.trim() } : {}),
        ...(dto.engineDetails !== undefined ? { engineDetails: dto.engineDetails?.trim() } : {}),
        ...(dto.vehicleType !== undefined ? { vehicleType: dto.vehicleType?.trim() } : {}),
        ...(dto.technicalSpecs !== undefined
          ? { technicalSpecs: dto.technicalSpecs as Prisma.InputJsonValue }
          : {}),
        ...(dto.warrantyStatus !== undefined ? { warrantyStatus: dto.warrantyStatus?.trim() } : {}),
        ...(dto.warrantyExpiresAt !== undefined
          ? { warrantyExpiresAt: dto.warrantyExpiresAt ? new Date(dto.warrantyExpiresAt) : null }
          : {}),
        ...(dto.nextServiceDueAt !== undefined
          ? { nextServiceDueAt: dto.nextServiceDueAt ? new Date(dto.nextServiceDueAt) : null }
          : {}),
        ...(dto.nextServiceDueKm !== undefined ? { nextServiceDueKm: dto.nextServiceDueKm } : {}),
      },
    });
  }

  async archiveVehicle(userId: string, vehicleId: string) {
    await this.assertOwnership(userId, vehicleId);
    return this.prisma.garageVehicle.update({
      where: { id: vehicleId },
      data: { isArchived: true, archivedAt: new Date() },
    });
  }

  async addDocument(userId: string, vehicleId: string, dto: CreateVehicleDocumentDto) {
    await this.assertOwnership(userId, vehicleId);
    if (!dto.title?.trim() || !dto.fileUrl?.trim()) {
      throw new BadRequestException('Document title and fileUrl are required');
    }

    return this.prisma.vehicleDocument.create({
      data: {
        vehicleId,
        ownerUserId: userId,
        documentType: dto.documentType,
        title: dto.title.trim(),
        fileUrl: dto.fileUrl.trim(),
        mimeType: dto.mimeType,
        fileSizeBytes: dto.fileSizeBytes,
        isSensitive: dto.isSensitive ?? true,
        issuedAt: dto.issuedAt ? new Date(dto.issuedAt) : null,
        expiresAt: dto.expiresAt ? new Date(dto.expiresAt) : null,
        notes: dto.notes?.trim(),
      },
    });
  }

  async deleteDocument(userId: string, vehicleId: string, documentId: string) {
    await this.assertOwnership(userId, vehicleId);
    const doc = await this.prisma.vehicleDocument.findUnique({ where: { id: documentId } });
    if (!doc || doc.vehicleId !== vehicleId || doc.ownerUserId !== userId) {
      throw new NotFoundException('Vehicle document not found');
    }
    await this.prisma.vehicleDocument.delete({ where: { id: documentId } });
    return { deleted: true, id: documentId };
  }

  async grantProviderAccess(userId: string, vehicleId: string, dto: GrantVehicleAccessDto) {
    await this.assertOwnership(userId, vehicleId);
    return this.prisma.vehicleAccessGrant.upsert({
      where: {
        uq_vehicle_provider_grant: {
          vehicleId,
          providerAccountId: dto.providerAccountId,
        },
      },
      create: {
        vehicleId,
        ownerUserId: userId,
        providerAccountId: dto.providerAccountId,
        maintenanceRequestId: dto.maintenanceRequestId ?? null,
        allowDocuments: dto.allowDocuments ?? false,
        allowHistory: dto.allowHistory ?? true,
        allowVin: dto.allowVin ?? false,
        expiresAt: dto.expiresAt ? new Date(dto.expiresAt) : null,
      },
      update: {
        maintenanceRequestId: dto.maintenanceRequestId ?? null,
        allowDocuments: dto.allowDocuments ?? false,
        allowHistory: dto.allowHistory ?? true,
        allowVin: dto.allowVin ?? false,
        expiresAt: dto.expiresAt ? new Date(dto.expiresAt) : null,
        revokedAt: null,
        grantedAt: new Date(),
      },
    });
  }

  async revokeProviderAccess(userId: string, vehicleId: string, providerAccountId: string) {
    await this.assertOwnership(userId, vehicleId);
    const grant = await this.prisma.vehicleAccessGrant.findUnique({
      where: {
        uq_vehicle_provider_grant: { vehicleId, providerAccountId },
      },
    });
    if (!grant) {
      throw new NotFoundException('Access grant not found');
    }
    return this.prisma.vehicleAccessGrant.update({
      where: { id: grant.id },
      data: { revokedAt: new Date() },
    });
  }

  /**
   * Provider-scoped vehicle read: strictly enforces explicit owner consent.
   * Sensitive documents and VIN are stripped unless explicitly granted.
   */
  async getVehicleForProvider(providerAccountId: string, vehicleId: string) {
    const grant = await this.prisma.vehicleAccessGrant.findUnique({
      where: {
        uq_vehicle_provider_grant: { vehicleId, providerAccountId },
      },
    });

    const now = new Date();
    if (!grant || grant.revokedAt || (grant.expiresAt && grant.expiresAt < now)) {
      throw new ForbiddenException(
        'Access denied: vehicle owner has not granted active access to this provider',
      );
    }

    const vehicle = await this.prisma.garageVehicle.findUnique({
      where: { id: vehicleId },
      include: {
        documents: grant.allowDocuments ? { orderBy: { createdAt: 'desc' } } : false,
        historyRecords: grant.allowHistory ? { orderBy: { occurredAt: 'desc' } } : false,
      },
    });
    if (!vehicle) {
      throw new NotFoundException('Vehicle not found');
    }

    return {
      ...vehicle,
      vin: grant.allowVin ? vehicle.vin : null,
      plateNumber: grant.allowDocuments ? vehicle.plateNumber : null,
      accessScope: {
        allowDocuments: grant.allowDocuments,
        allowHistory: grant.allowHistory,
        allowVin: grant.allowVin,
      },
    };
  }

  // ---------------------------------------------------------------------------
  // VEHICLE HISTORY — UNIFIED TIMELINE + DATA TRUST & AUDIT LOG
  // ---------------------------------------------------------------------------

  async listVehicleHistory(userId: string, vehicleId: string) {
    await this.assertOwnership(userId, vehicleId);
    const records = await this.prisma.vehicleHistoryRecord.findMany({
      where: { vehicleId },
      orderBy: { occurredAt: 'desc' },
    });

    const verifiedCount = records.filter((r) => r.trustStatus === 'VERIFIED').length;
    const providerCount = records.filter((r) => r.trustStatus === 'PROVIDER_RECORDED').length;
    const ownerCount = records.filter((r) => r.trustStatus === 'OWNER_ADDED').length;

    return {
      vehicleId,
      completenessNoticeAr:
        'يعرض هذا السجل البيانات المتاحة والمسجلة فقط، ولا يضمن شمولية تاريخ السيارة بالكامل خارج المنصة.',
      completenessNoticeEn:
        'This timeline reflects available recorded entries only and does not guarantee a complete off-platform history.',
      summary: {
        totalRecords: records.length,
        verifiedCount,
        providerRecordedCount: providerCount,
        ownerAddedCount: ownerCount,
      },
      records,
    };
  }

  async addOwnerHistoryRecord(userId: string, vehicleId: string, dto: CreateVehicleHistoryDto) {
    const vehicle = await this.assertOwnership(userId, vehicleId);

    // Security rule: regular users can NEVER create VERIFIED or PROVIDER_RECORDED entries
    if (
      dto.trustStatus &&
      dto.trustStatus !== VehicleRecordTrustStatus.OWNER_ADDED &&
      dto.trustStatus !== VehicleRecordTrustStatus.IMPORTED
    ) {
      throw new ForbiddenException(
        'Regular vehicle owners cannot mark history records as VERIFIED or PROVIDER_RECORDED',
      );
    }

    const trustStatus =
      dto.trustStatus === VehicleRecordTrustStatus.IMPORTED
        ? VehicleRecordTrustStatus.IMPORTED
        : VehicleRecordTrustStatus.OWNER_ADDED;

    if (trustStatus === VehicleRecordTrustStatus.IMPORTED && !dto.importSourceName?.trim()) {
      throw new BadRequestException('importSourceName is required for IMPORTED history records');
    }

    return this.prisma.$transaction(async (tx) => {
      const record = await tx.vehicleHistoryRecord.create({
        data: {
          vehicleId,
          ownerUserId: userId,
          recordType: dto.recordType,
          occurredAt: new Date(dto.occurredAt),
          odometerKm: dto.odometerKm ?? null,
          providerAccountId: dto.providerAccountId ?? null,
          providerName: dto.providerName?.trim(),
          title: dto.title.trim(),
          description: dto.description?.trim(),
          partsUsed: (dto.partsUsed ?? []) as Prisma.InputJsonValue,
          costAmount: dto.costAmount !== undefined ? new Prisma.Decimal(dto.costAmount) : null,
          currency: dto.currency ?? 'EGP',
          attachmentUrls: (dto.attachmentUrls ?? []) as Prisma.InputJsonValue,
          dataSource:
            trustStatus === VehicleRecordTrustStatus.IMPORTED ? 'EXTERNAL_IMPORT' : 'OWNER_MANUAL',
          importSourceName: dto.importSourceName?.trim() ?? null,
          trustStatus,
          createdByUserId: userId,
        },
      });

      await tx.vehicleHistoryAuditLog.create({
        data: {
          historyRecordId: record.id,
          actorUserId: userId,
          actorRole: 'OWNER',
          action: 'CREATED',
          newData: {
            recordType: record.recordType,
            title: record.title,
            trustStatus: record.trustStatus,
            odometerKm: record.odometerKm,
          } as Prisma.InputJsonValue,
        },
      });

      if (dto.odometerKm && dto.odometerKm > vehicle.odometerKm) {
        await tx.garageVehicle.update({
          where: { id: vehicleId },
          data: { odometerKm: dto.odometerKm },
        });
      }

      return record;
    });
  }

  async updateOwnerHistoryRecord(
    userId: string,
    vehicleId: string,
    recordId: string,
    dto: Partial<CreateVehicleHistoryDto>,
  ) {
    await this.assertOwnership(userId, vehicleId);
    const existing = await this.prisma.vehicleHistoryRecord.findUnique({ where: { id: recordId } });
    if (!existing || existing.vehicleId !== vehicleId || existing.ownerUserId !== userId) {
      throw new NotFoundException('History record not found');
    }
    if (existing.trustStatus === VehicleRecordTrustStatus.VERIFIED) {
      throw new ForbiddenException('Verified history records cannot be modified by vehicle owner');
    }
    if (dto.trustStatus && dto.trustStatus !== existing.trustStatus) {
      throw new ForbiddenException('Trust status cannot be self-elevated');
    }

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.vehicleHistoryRecord.update({
        where: { id: recordId },
        data: {
          ...(dto.title !== undefined ? { title: dto.title.trim() } : {}),
          ...(dto.description !== undefined ? { description: dto.description?.trim() } : {}),
          ...(dto.odometerKm !== undefined ? { odometerKm: dto.odometerKm } : {}),
          ...(dto.costAmount !== undefined
            ? { costAmount: new Prisma.Decimal(dto.costAmount) }
            : {}),
          ...(dto.partsUsed !== undefined
            ? { partsUsed: dto.partsUsed as Prisma.InputJsonValue }
            : {}),
        },
      });

      await tx.vehicleHistoryAuditLog.create({
        data: {
          historyRecordId: recordId,
          actorUserId: userId,
          actorRole: 'OWNER',
          action: 'UPDATED',
          previousData: {
            title: existing.title,
            description: existing.description,
            odometerKm: existing.odometerKm,
          } as Prisma.InputJsonValue,
          newData: {
            title: updated.title,
            description: updated.description,
            odometerKm: updated.odometerKm,
          } as Prisma.InputJsonValue,
        },
      });

      return updated;
    });
  }

  async getHistoryAuditLogs(userId: string, vehicleId: string, recordId: string) {
    await this.assertOwnership(userId, vehicleId);
    const existing = await this.prisma.vehicleHistoryRecord.findUnique({ where: { id: recordId } });
    if (!existing || existing.vehicleId !== vehicleId) {
      throw new NotFoundException('History record not found');
    }
    return this.prisma.vehicleHistoryAuditLog.findMany({
      where: { historyRecordId: recordId },
      orderBy: { createdAt: 'desc' },
    });
  }

  async adminVerifyHistoryRecord(adminId: string, recordId: string) {
    const existing = await this.prisma.vehicleHistoryRecord.findUnique({ where: { id: recordId } });
    if (!existing) {
      throw new NotFoundException('History record not found');
    }

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.vehicleHistoryRecord.update({
        where: { id: recordId },
        data: {
          trustStatus: VehicleRecordTrustStatus.VERIFIED,
          verifiedByAdminId: adminId,
          verifiedAt: new Date(),
        },
      });

      await tx.vehicleHistoryAuditLog.create({
        data: {
          historyRecordId: recordId,
          actorUserId: adminId,
          actorRole: 'ADMIN',
          action: 'VERIFIED',
          previousData: { trustStatus: existing.trustStatus } as Prisma.InputJsonValue,
          newData: { trustStatus: VehicleRecordTrustStatus.VERIFIED } as Prisma.InputJsonValue,
        },
      });

      return updated;
    });
  }

  async assertOwnership(userId: string, vehicleId: string) {
    const vehicle = await this.prisma.garageVehicle.findUnique({ where: { id: vehicleId } });
    if (!vehicle) {
      throw new NotFoundException('Vehicle not found');
    }
    if (vehicle.ownerUserId !== userId) {
      throw new ForbiddenException('You do not own this vehicle');
    }
    return vehicle;
  }
}
