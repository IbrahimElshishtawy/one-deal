import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  MaintenanceRequestStatus,
  MaintenanceServiceMode,
  MaintenanceWorkflowStage,
  Prisma,
  RepairWorkOrderStatus,
  SparePartMovementType,
} from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { AutomotiveOpsService } from './automotive-ops.service';
import {
  AdjustStockDto,
  AssignWorkOrderTechnicianDto,
  CreateExtendedMaintenanceRequestDto,
  CreateSparePartDto,
  PauseWorkOrderDto,
  ReservePartDto,
  TransitionWorkflowStageDto,
  UpdateMaintenanceSettingsDto,
  UpsertMaintenanceCategoryDto,
  UpsertTechnicianDto,
} from './dto/maintenance-center.dto';

export type WorkflowActorRole =
  | 'BUYER'
  | 'PROVIDER'
  | 'TECHNICIAN'
  | 'SUPERVISOR'
  | 'ADMIN';

export const DEFAULT_MAINTENANCE_SETTINGS = {
  maintenanceHotline: '01223070571',
  centerNameAr: 'مركز صيانة ديل ون المعتمد',
  centerNameEn: 'Deal One Certified Maintenance Center',
  workingHoursText: 'السبت - الخميس: 9:00 صباحاً - 9:00 مساءً',
  bookingPolicy: 'يمكن تعديل الموعد قبل الموعد المحدد بـ 4 ساعات على الأقل.',
  cancellationPolicy: 'إلغاء مجاني قبل بدء الفحص أو تنفيذ أمر العمل.',
  warrantyPolicy: 'ضمان 6 أشهر أو 10,000 كم على أعمال الصيانة وقطع الغيار المعتمدة.',
  taxRatePercent: 14,
  maxDailyBookingsPerCenter: 30,
  notificationsEnabled: true,
};

export const DEFAULT_MAINTENANCE_CATEGORIES: Array<{
  slug: string;
  nameAr: string;
  nameEn: string;
  iconKey: string;
  group: string;
  sortOrder: number;
}> = [
  { slug: 'mechanics', nameAr: 'ميكانيكا', nameEn: 'Mechanics', iconKey: 'build', group: 'CORE', sortOrder: 1 },
  { slug: 'auto-electrical', nameAr: 'كهرباء سيارات', nameEn: 'Auto Electrical', iconKey: 'electrical_services', group: 'CORE', sortOrder: 2 },
  { slug: 'diagnostics', nameAr: 'فحص وتشخيص', nameEn: 'Inspection & Diagnostics', iconKey: 'fact_check', group: 'CORE', sortOrder: 3 },
  { slug: 'engine', nameAr: 'صيانة المحرك', nameEn: 'Engine Maintenance', iconKey: 'engineering', group: 'CORE', sortOrder: 4 },
  { slug: 'transmission', nameAr: 'صيانة الفتيس', nameEn: 'Transmission', iconKey: 'settings', group: 'CORE', sortOrder: 5 },
  { slug: 'brakes-suspension', nameAr: 'فرامل وعفشة', nameEn: 'Brakes & Suspension', iconKey: 'tire_repair', group: 'CORE', sortOrder: 6 },
  { slug: 'ac-cooling', nameAr: 'تكييف وتبريد', nameEn: 'AC & Cooling', iconKey: 'ac_unit', group: 'CORE', sortOrder: 7 },
  { slug: 'tires-alignment', nameAr: 'إطارات وزوايا', nameEn: 'Tires & Alignment', iconKey: 'album', group: 'CORE', sortOrder: 8 },
  { slug: 'oil-filters', nameAr: 'تغيير زيوت وفلاتر', nameEn: 'Oil & Filters', iconKey: 'oil_barrel', group: 'CORE', sortOrder: 9 },
  { slug: 'batteries', nameAr: 'بطاريات', nameEn: 'Batteries', iconKey: 'battery_charging_full', group: 'CORE', sortOrder: 10 },
  { slug: 'body-paint', nameAr: 'سمكرة ودهان', nameEn: 'Body & Paint', iconKey: 'format_paint', group: 'CARE', sortOrder: 11 },
  { slug: 'auto-glass', nameAr: 'زجاج السيارات', nameEn: 'Auto Glass', iconKey: 'window', group: 'CARE', sortOrder: 12 },
  { slug: 'car-wash', nameAr: 'غسيل وتنظيف', nameEn: 'Car Wash & Detailing', iconKey: 'local_car_wash', group: 'CARE', sortOrder: 13 },
  { slug: 'polishing-protection', nameAr: 'تلميع وحماية', nameEn: 'Polishing & Protection', iconKey: 'auto_awesome', group: 'CARE', sortOrder: 14 },
  { slug: 'spare-parts', nameAr: 'قطع غيار', nameEn: 'Spare Parts', iconKey: 'inventory_2', group: 'PARTS', sortOrder: 15 },
  { slug: 'mobile-service', nameAr: 'خدمات متنقلة', nameEn: 'Mobile Services', iconKey: 'local_shipping', group: 'MOBILE', sortOrder: 16 },
  { slug: 'roadside-winch', nameAr: 'إنقاذ وونش', nameEn: 'Roadside & Winch', iconKey: 'sos', group: 'EMERGENCY', sortOrder: 17 },
];

export const ALLOWED_WORKFLOW_TRANSITIONS: Record<
  MaintenanceWorkflowStage,
  { next: MaintenanceWorkflowStage[]; roles: WorkflowActorRole[] }
> = {
  DRAFT: {
    next: [MaintenanceWorkflowStage.SUBMITTED, MaintenanceWorkflowStage.CANCELLED],
    roles: ['BUYER', 'ADMIN'],
  },
  SUBMITTED: {
    next: [
      MaintenanceWorkflowStage.RECEIVED,
      MaintenanceWorkflowStage.CANCELLED,
      MaintenanceWorkflowStage.REJECTED,
    ],
    roles: ['BUYER', 'PROVIDER', 'SUPERVISOR', 'ADMIN'],
  },
  RECEIVED: {
    next: [
      MaintenanceWorkflowStage.UNDER_REVIEW,
      MaintenanceWorkflowStage.INSPECTION_REQUIRED,
      MaintenanceWorkflowStage.CANCELLED,
      MaintenanceWorkflowStage.REJECTED,
    ],
    roles: ['PROVIDER', 'SUPERVISOR', 'ADMIN'],
  },
  UNDER_REVIEW: {
    next: [
      MaintenanceWorkflowStage.INSPECTION_REQUIRED,
      MaintenanceWorkflowStage.ESTIMATE_PREPARED,
      MaintenanceWorkflowStage.REJECTED,
      MaintenanceWorkflowStage.CANCELLED,
    ],
    roles: ['PROVIDER', 'SUPERVISOR', 'ADMIN'],
  },
  INSPECTION_REQUIRED: {
    next: [
      MaintenanceWorkflowStage.INSPECTION_SCHEDULED,
      MaintenanceWorkflowStage.CANCELLED,
    ],
    roles: ['PROVIDER', 'SUPERVISOR', 'ADMIN', 'BUYER'],
  },
  INSPECTION_SCHEDULED: {
    next: [
      MaintenanceWorkflowStage.INSPECTION_IN_PROGRESS,
      MaintenanceWorkflowStage.CANCELLED,
    ],
    roles: ['PROVIDER', 'TECHNICIAN', 'SUPERVISOR', 'ADMIN', 'BUYER'],
  },
  INSPECTION_IN_PROGRESS: {
    next: [
      MaintenanceWorkflowStage.ESTIMATE_PREPARED,
      MaintenanceWorkflowStage.DISPUTED,
    ],
    roles: ['PROVIDER', 'TECHNICIAN', 'SUPERVISOR', 'ADMIN'],
  },
  ESTIMATE_PREPARED: {
    next: [
      MaintenanceWorkflowStage.AWAITING_CUSTOMER_APPROVAL,
      MaintenanceWorkflowStage.CANCELLED,
    ],
    roles: ['PROVIDER', 'SUPERVISOR', 'ADMIN'],
  },
  AWAITING_CUSTOMER_APPROVAL: {
    next: [
      MaintenanceWorkflowStage.APPROVED,
      MaintenanceWorkflowStage.REJECTED,
      MaintenanceWorkflowStage.CANCELLED,
      MaintenanceWorkflowStage.ESTIMATE_PREPARED,
    ],
    roles: ['BUYER', 'PROVIDER', 'ADMIN'],
  },
  APPROVED: {
    next: [
      MaintenanceWorkflowStage.APPOINTMENT_CONFIRMED,
      MaintenanceWorkflowStage.VEHICLE_RECEIVED,
      MaintenanceWorkflowStage.CANCELLED,
    ],
    roles: ['BUYER', 'PROVIDER', 'SUPERVISOR', 'ADMIN'],
  },
  APPOINTMENT_CONFIRMED: {
    next: [
      MaintenanceWorkflowStage.VEHICLE_RECEIVED,
      MaintenanceWorkflowStage.CANCELLED,
    ],
    roles: ['PROVIDER', 'SUPERVISOR', 'ADMIN', 'BUYER'],
  },
  VEHICLE_RECEIVED: {
    next: [
      MaintenanceWorkflowStage.IN_SERVICE,
      MaintenanceWorkflowStage.WAITING_FOR_PARTS,
      MaintenanceWorkflowStage.DISPUTED,
    ],
    roles: ['PROVIDER', 'TECHNICIAN', 'SUPERVISOR', 'ADMIN'],
  },
  IN_SERVICE: {
    next: [
      MaintenanceWorkflowStage.WAITING_FOR_PARTS,
      MaintenanceWorkflowStage.QUALITY_INSPECTION,
      MaintenanceWorkflowStage.DISPUTED,
    ],
    roles: ['PROVIDER', 'TECHNICIAN', 'SUPERVISOR', 'ADMIN'],
  },
  WAITING_FOR_PARTS: {
    next: [
      MaintenanceWorkflowStage.IN_SERVICE,
      MaintenanceWorkflowStage.CANCELLED,
      MaintenanceWorkflowStage.DISPUTED,
    ],
    roles: ['PROVIDER', 'TECHNICIAN', 'SUPERVISOR', 'ADMIN'],
  },
  QUALITY_INSPECTION: {
    next: [
      MaintenanceWorkflowStage.READY_FOR_DELIVERY,
      MaintenanceWorkflowStage.IN_SERVICE,
      MaintenanceWorkflowStage.DISPUTED,
    ],
    roles: ['PROVIDER', 'SUPERVISOR', 'ADMIN'],
  },
  READY_FOR_DELIVERY: {
    next: [
      MaintenanceWorkflowStage.DELIVERED,
      MaintenanceWorkflowStage.DISPUTED,
    ],
    roles: ['PROVIDER', 'SUPERVISOR', 'ADMIN', 'BUYER'],
  },
  DELIVERED: {
    next: [
      MaintenanceWorkflowStage.COMPLETED,
      MaintenanceWorkflowStage.DISPUTED,
    ],
    roles: ['BUYER', 'PROVIDER', 'SUPERVISOR', 'ADMIN'],
  },
  COMPLETED: {
    next: [MaintenanceWorkflowStage.DISPUTED],
    roles: ['BUYER', 'ADMIN'],
  },
  CANCELLED: { next: [], roles: ['ADMIN'] },
  REJECTED: { next: [], roles: ['ADMIN'] },
  DISPUTED: {
    next: [
      MaintenanceWorkflowStage.IN_SERVICE,
      MaintenanceWorkflowStage.COMPLETED,
      MaintenanceWorkflowStage.CANCELLED,
    ],
    roles: ['ADMIN', 'SUPERVISOR'],
  },
};

function mapStageToLegacyStatus(
  stage: MaintenanceWorkflowStage,
): MaintenanceRequestStatus {
  switch (stage) {
    case MaintenanceWorkflowStage.DRAFT:
    case MaintenanceWorkflowStage.SUBMITTED:
    case MaintenanceWorkflowStage.RECEIVED:
    case MaintenanceWorkflowStage.UNDER_REVIEW:
    case MaintenanceWorkflowStage.INSPECTION_REQUIRED:
    case MaintenanceWorkflowStage.INSPECTION_SCHEDULED:
    case MaintenanceWorkflowStage.INSPECTION_IN_PROGRESS:
      return MaintenanceRequestStatus.OPEN;
    case MaintenanceWorkflowStage.ESTIMATE_PREPARED:
      return MaintenanceRequestStatus.QUOTED;
    case MaintenanceWorkflowStage.AWAITING_CUSTOMER_APPROVAL:
      return MaintenanceRequestStatus.NEGOTIATING;
    case MaintenanceWorkflowStage.APPROVED:
    case MaintenanceWorkflowStage.APPOINTMENT_CONFIRMED:
      return MaintenanceRequestStatus.APPROVED;
    case MaintenanceWorkflowStage.VEHICLE_RECEIVED:
    case MaintenanceWorkflowStage.IN_SERVICE:
    case MaintenanceWorkflowStage.WAITING_FOR_PARTS:
    case MaintenanceWorkflowStage.QUALITY_INSPECTION:
    case MaintenanceWorkflowStage.READY_FOR_DELIVERY:
      return MaintenanceRequestStatus.IN_PROGRESS;
    case MaintenanceWorkflowStage.DELIVERED:
    case MaintenanceWorkflowStage.COMPLETED:
      return MaintenanceRequestStatus.COMPLETED;
    case MaintenanceWorkflowStage.CANCELLED:
    case MaintenanceWorkflowStage.REJECTED:
    case MaintenanceWorkflowStage.DISPUTED:
      return MaintenanceRequestStatus.CANCELLED;
  }
}

@Injectable()
export class AutomotiveMaintenanceCenterService {
  private static readonly SETTINGS_KEY = 'automotive.maintenance.settings';

  constructor(
    private readonly prisma: PrismaService,
    private readonly automotiveOps: AutomotiveOpsService,
  ) {}

  async assertProviderAccountAccess(
    userId: string,
    providerAccountId: string,
  ): Promise<void> {
    const [account, tech] = await Promise.all([
      this.prisma.account.findFirst({
        where: {
          id: providerAccountId,
          OR: [{ ownerUserId: userId }, { members: { some: { userId } } }],
        },
        select: { id: true },
      }),
      this.prisma.maintenanceTechnician.findFirst({
        where: { providerAccountId, userId, isActive: true },
        select: { id: true },
      }),
    ]);
    if (!account && !tech) {
      throw new ForbiddenException(
        'Not authorized to access this maintenance center account',
      );
    }
  }

  async resolveActorRoleForRequest(
    requestId: string,
    userId: string,
  ): Promise<WorkflowActorRole> {
    const req = await this.prisma.maintenanceRequest.findUnique({
      where: { id: requestId },
      include: { workOrders: true },
    });
    if (!req) throw new NotFoundException('Maintenance request not found');

    if (req.buyerUserId === userId) return 'BUYER';

    const providerAccountIds = new Set<string>();
    if (req.assignedCenterId) providerAccountIds.add(req.assignedCenterId);
    for (const wo of req.workOrders) {
      if (wo.providerAccountId) providerAccountIds.add(wo.providerAccountId);
      if (wo.assignedTechnicianUserId === userId) return 'TECHNICIAN';
      if (wo.supervisorUserId === userId) return 'SUPERVISOR';
    }

    if (providerAccountIds.size > 0) {
      const account = await this.prisma.account.findFirst({
        where: {
          id: { in: Array.from(providerAccountIds) },
          OR: [{ ownerUserId: userId }, { members: { some: { userId } } }],
        },
        select: { id: true },
      });
      if (account) return 'PROVIDER';

      const tech = await this.prisma.maintenanceTechnician.findFirst({
        where: {
          providerAccountId: { in: Array.from(providerAccountIds) },
          userId,
          isActive: true,
        },
        select: { role: true },
      });
      if (tech) {
        return tech.role === 'SUPERVISOR' ? 'SUPERVISOR' : 'TECHNICIAN';
      }
    }

    throw new ForbiddenException(
      'You are not authorized to transition this maintenance request',
    );
  }

  async getMaintenanceSettings(): Promise<typeof DEFAULT_MAINTENANCE_SETTINGS> {
    const row = await this.prisma.platformSetting.findFirst({
      where: { key: AutomotiveMaintenanceCenterService.SETTINGS_KEY },
    });
    const val = (row?.value as Record<string, unknown> | null) ?? {};
    return {
      ...DEFAULT_MAINTENANCE_SETTINGS,
      ...val,
      maintenanceHotline:
        typeof val.maintenanceHotline === 'string' && val.maintenanceHotline.trim()
          ? val.maintenanceHotline.trim()
          : DEFAULT_MAINTENANCE_SETTINGS.maintenanceHotline,
    };
  }

  async updateMaintenanceSettings(
    adminId: string,
    dto: UpdateMaintenanceSettingsDto,
  ) {
    if (dto.maintenanceHotline !== undefined) {
      const cleaned = dto.maintenanceHotline.trim();
      if (!/^01[0-2,5]{1}[0-9]{8}$|^\+?[0-9]{8,15}$/.test(cleaned)) {
        throw new BadRequestException('Invalid maintenance hotline phone number');
      }
      dto.maintenanceHotline = cleaned;
    }

    const current = await this.getMaintenanceSettings();
    const merged = { ...current, ...dto };

    const existing = await this.prisma.platformSetting.findFirst({
      where: { key: AutomotiveMaintenanceCenterService.SETTINGS_KEY },
    });
    if (existing) {
      await this.prisma.platformSetting.update({
        where: { key: AutomotiveMaintenanceCenterService.SETTINGS_KEY },
        data: { value: merged as unknown as Prisma.InputJsonValue },
      });
    } else {
      await this.prisma.platformSetting.create({
        data: {
          key: AutomotiveMaintenanceCenterService.SETTINGS_KEY,
          value: merged as unknown as Prisma.InputJsonValue,
          description: 'Automotive Maintenance Center global settings & hotline',
        } as Prisma.PlatformSettingCreateInput,
      });
    }

    await this.prisma.auditLog.create({
      data: {
        actorId: adminId,
        actorType: 'staff',
        action: 'MAINTENANCE_SETTINGS_UPDATED',
        targetEntity: 'PlatformSetting',
        diffPayload: { keys: Object.keys(dto) } as Prisma.InputJsonValue,
      },
    });

    return merged;
  }

  async ensureSeededCategories() {
    const count = await this.prisma.maintenanceServiceCategory.count();
    if (count === 0) {
      await this.prisma.maintenanceServiceCategory.createMany({
        data: DEFAULT_MAINTENANCE_CATEGORIES,
        skipDuplicates: true,
      });
    }
  }

  async listCategories(includeInactive = false) {
    await this.ensureSeededCategories();
    return this.prisma.maintenanceServiceCategory.findMany({
      where: includeInactive ? undefined : { isActive: true },
      orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }],
    });
  }

  async upsertCategory(adminId: string, dto: UpsertMaintenanceCategoryDto) {
    const slug = dto.slug.trim().toLowerCase();
    const result = await this.prisma.maintenanceServiceCategory.upsert({
      where: { slug },
      create: {
        slug,
        nameAr: dto.nameAr.trim(),
        nameEn: dto.nameEn.trim(),
        iconKey: dto.iconKey ?? 'build',
        group: dto.group ?? 'CORE',
        sortOrder: dto.sortOrder ?? 0,
        isActive: dto.isActive ?? true,
      },
      update: {
        nameAr: dto.nameAr.trim(),
        nameEn: dto.nameEn.trim(),
        ...(dto.iconKey ? { iconKey: dto.iconKey } : {}),
        ...(dto.group ? { group: dto.group } : {}),
        ...(dto.sortOrder !== undefined ? { sortOrder: dto.sortOrder } : {}),
        ...(dto.isActive !== undefined ? { isActive: dto.isActive } : {}),
      },
    });

    await this.prisma.auditLog.create({
      data: {
        actorId: adminId,
        actorType: 'staff',
        action: 'MAINTENANCE_CATEGORY_UPSERTED',
        targetEntity: 'MaintenanceServiceCategory',
        targetId: result.id,
        diffPayload: { slug } as Prisma.InputJsonValue,
      },
    });

    return result;
  }

  async getMaintenanceHome(params: {
    userId?: string;
    search?: string;
    city?: string;
  }) {
    const [
      settings,
      categories,
      emergencyServices,
      centersResult,
      featuredResult,
      spareParts,
      recentUserRequests,
    ] = await Promise.all([
      this.getMaintenanceSettings(),
      this.listCategories(false),
      this.automotiveOps.listEmergencyTypes(true),
      this.automotiveOps.listMaintenanceCenters({
        search: params.search,
        limit: 12,
      }),
      this.automotiveOps.listMaintenanceCenters({
        search: params.search,
        featuredOnly: true,
        limit: 8,
      }),
      this.prisma.sparePartItem.findMany({
        where: { isActive: true, quantityAvailable: { gt: 0 } },
        take: 10,
        orderBy: { createdAt: 'desc' },
        select: {
          id: true,
          sku: true,
          nameAr: true,
          nameEn: true,
          manufacturer: true,
          salePrice: true,
          quantityAvailable: true,
        },
      }),
      params.userId
        ? this.prisma.maintenanceRequest.findMany({
            where: { buyerUserId: params.userId },
            orderBy: { createdAt: 'desc' },
            take: 5,
            include: {
              vehicle: {
                select: { id: true, make: true, model: true, year: true },
              },
            },
          })
        : Promise.resolve([]),
    ]);

    const centers = centersResult.items ?? [];
    const recommendedCenters = featuredResult.items ?? [];
    const mobileServices = categories.filter(
      (c) => c.group === 'MOBILE' || c.slug === 'mobile-service' || c.slug === 'roadside-winch',
    );
    const carCare = categories.filter((c) => c.group === 'CARE');

    return {
      settings,
      categories,
      emergencyServices,
      nearbyCenters: centers,
      offers: [],
      mobileServices,
      spareParts: spareParts.map((p) => ({
        ...p,
        salePrice: Number(p.salePrice),
      })),
      carCare,
      recommendedCenters,
      recentUserRequests,
    };
  }

  async createExtendedMaintenanceRequest(
    buyerUserId: string,
    dto: CreateExtendedMaintenanceRequestDto,
  ) {
    if (!dto.vehicleId && !dto.inlineVehicleData) {
      throw new BadRequestException(
        'Either vehicleId or inlineVehicleData (make, model, year) is required',
      );
    }

    if (dto.idempotencyKey?.trim()) {
      const existing = await this.prisma.maintenanceRequest.findUnique({
        where: { idempotencyKey: dto.idempotencyKey.trim() },
      });
      if (existing) {
        if (existing.buyerUserId !== buyerUserId) {
          throw new ForbiddenException('Idempotency key belongs to another user');
        }
        return existing;
      }
    }

    const initialStage = dto.isDraft
      ? MaintenanceWorkflowStage.DRAFT
      : MaintenanceWorkflowStage.SUBMITTED;
    const refCode = `MNT-${Date.now().toString().slice(-6)}-${Math.random()
      .toString(36)
      .slice(2, 6)
      .toUpperCase()}`;

    return this.prisma.$transaction(async (tx) => {
      if (dto.assignedCenterId && dto.preferredDate) {
        const settings = await this.getMaintenanceSettings();
        const maxDaily = settings.maxDailyBookingsPerCenter ?? 30;
        const target = new Date(dto.preferredDate);
        const dayStart = new Date(
          Date.UTC(target.getUTCFullYear(), target.getUTCMonth(), target.getUTCDate(), 0, 0, 0),
        );
        const dayEnd = new Date(
          Date.UTC(target.getUTCFullYear(), target.getUTCMonth(), target.getUTCDate(), 23, 59, 59, 999),
        );
        const existingCount = await tx.maintenanceRequest.count({
          where: {
            assignedCenterId: dto.assignedCenterId,
            preferredDate: { gte: dayStart, lte: dayEnd },
            workflowStage: {
              notIn: [
                MaintenanceWorkflowStage.CANCELLED,
                MaintenanceWorkflowStage.REJECTED,
              ],
            },
          },
        });
        if (existingCount >= maxDaily) {
          throw new ConflictException(
            'Center daily booking capacity has been reached for this date',
          );
        }
      }

      let resolvedVehicleId = dto.vehicleId;

      if (resolvedVehicleId) {
        const vehicle = await tx.garageVehicle.findUnique({
          where: { id: resolvedVehicleId },
        });
        if (!vehicle || vehicle.ownerUserId !== buyerUserId) {
          throw new ForbiddenException('Vehicle not found or not owned by user');
        }
      } else if (dto.inlineVehicleData) {
        const createdVehicle = await tx.garageVehicle.create({
          data: {
            ownerUserId: buyerUserId,
            make: dto.inlineVehicleData.make.trim(),
            model: dto.inlineVehicleData.model.trim(),
            year: dto.inlineVehicleData.year,
            plateNumber: dto.inlineVehicleData.plateNumber?.trim() ?? null,
            vin: dto.inlineVehicleData.vin?.trim() ?? null,
          },
        });
        resolvedVehicleId = createdVehicle.id;
      }

      const created = await tx.maintenanceRequest.create({
        data: {
          reference: refCode,
          idempotencyKey: dto.idempotencyKey?.trim() ?? null,
          buyerUserId,
          vehicleId: resolvedVehicleId!,
          problemType: dto.problemType.trim(),
          specialty: dto.specialty.trim(),
          description: dto.description.trim(),
          attachmentUrls: (dto.attachmentUrls ?? []) as Prisma.InputJsonValue,
          latitude: dto.latitude ?? null,
          longitude: dto.longitude ?? null,
          locationAddress: dto.locationAddress?.trim() ?? null,
          preferredDate: dto.preferredDate ? new Date(dto.preferredDate) : null,
          serviceMode: dto.serviceMode ?? MaintenanceServiceMode.CENTER,
          isVehicleDrivable: dto.isVehicleDrivable ?? true,
          inlineVehicleData: dto.inlineVehicleData
            ? (dto.inlineVehicleData as unknown as Prisma.InputJsonValue)
            : Prisma.JsonNull,
          additionalNotes: dto.additionalNotes?.trim() ?? null,
          assignedCenterId: dto.assignedCenterId ?? null,
          targetProviderIds: (dto.targetProviderIds ?? []) as Prisma.InputJsonValue,
          status: mapStageToLegacyStatus(initialStage),
          workflowStage: initialStage,
        },
        include: {
          vehicle: true,
        },
      });

      await tx.maintenanceWorkflowAuditLog.create({
        data: {
          requestId: created.id,
          fromStage: initialStage,
          toStage: initialStage,
          actorUserId: buyerUserId,
          actorRole: 'BUYER',
          reason: dto.isDraft ? 'Saved as draft' : 'Maintenance request submitted',
        },
      });

      return created;
    });
  }

  async transitionRequestStage(
    requestId: string,
    actorUserId: string,
    actorRole: WorkflowActorRole,
    dto: TransitionWorkflowStageDto,
  ) {
    return this.prisma.$transaction(async (tx) => {
      const request = await tx.maintenanceRequest.findUnique({
        where: { id: requestId },
      });
      if (!request) {
        throw new NotFoundException('Maintenance request not found');
      }

      if (actorRole === 'BUYER' && request.buyerUserId !== actorUserId) {
        throw new ForbiddenException('You do not own this maintenance request');
      }

      const rule = ALLOWED_WORKFLOW_TRANSITIONS[request.workflowStage];
      if (!rule || !rule.next.includes(dto.toStage)) {
        throw new BadRequestException(
          `Invalid workflow transition from ${request.workflowStage} to ${dto.toStage}`,
        );
      }
      const isBuyerCancelling =
        actorRole === 'BUYER' && dto.toStage === MaintenanceWorkflowStage.CANCELLED;
      const isBuyerOnlyProviderStage =
        actorRole === 'BUYER' &&
        (dto.toStage === MaintenanceWorkflowStage.RECEIVED ||
          dto.toStage === MaintenanceWorkflowStage.REJECTED ||
          dto.toStage === MaintenanceWorkflowStage.UNDER_REVIEW ||
          dto.toStage === MaintenanceWorkflowStage.ESTIMATE_PREPARED ||
          dto.toStage === MaintenanceWorkflowStage.VEHICLE_RECEIVED ||
          dto.toStage === MaintenanceWorkflowStage.IN_SERVICE ||
          dto.toStage === MaintenanceWorkflowStage.QUALITY_INSPECTION ||
          dto.toStage === MaintenanceWorkflowStage.READY_FOR_DELIVERY);
      if ((!rule.roles.includes(actorRole) || isBuyerOnlyProviderStage) && !isBuyerCancelling) {
        throw new ForbiddenException(
          `Role ${actorRole} is not allowed to transition from ${request.workflowStage} to ${dto.toStage}`,
        );
      }

      const updated = await tx.maintenanceRequest.update({
        where: { id: requestId },
        data: {
          workflowStage: dto.toStage,
          status: mapStageToLegacyStatus(dto.toStage),
        },
      });

      await tx.maintenanceWorkflowAuditLog.create({
        data: {
          requestId,
          workOrderId: dto.workOrderId ?? null,
          fromStage: request.workflowStage,
          toStage: dto.toStage,
          actorUserId,
          actorRole,
          reason: dto.reason?.trim() ?? null,
          metadata: (dto.metadata ?? {}) as Prisma.InputJsonValue,
        },
      });

      const idempotencyKey = `maint_wf_${requestId}_${request.workflowStage}_${dto.toStage}`;
      try {
        await tx.notification.create({
          data: {
            userId: request.buyerUserId,
            type: 'MAINTENANCE_WORKFLOW_UPDATE',
            category: 'TRANSACTIONAL',
            priority: 'NORMAL',
            sectionSlug: 'cars-maintenance',
            title: 'تحديث حالة طلب الصيانة',
            body: `تم تحديث طلب الصيانة (${request.reference}) إلى مرحلة: ${dto.toStage}`,
            actionUrl: `/cars/maintenance/requests/${requestId}`,
            idempotencyKey,
            payload: {
              requestId,
              fromStage: request.workflowStage,
              toStage: dto.toStage,
            } as Prisma.InputJsonValue,
          },
        });
      } catch (err: any) {
        // Ignore duplicate notification on retry (P2002)
        if (err?.code !== 'P2002') throw err;
      }

      return updated;
    });
  }

  async getRequestTimeline(
    requestId: string,
    actorUserId: string,
    isAdmin = false,
  ) {
    const request = await this.prisma.maintenanceRequest.findUnique({
      where: { id: requestId },
      include: {
        vehicle: true,
        quotations: {
          include: { items: true, revisions: { orderBy: { version: 'desc' } } },
          orderBy: { createdAt: 'desc' },
        },
        workOrders: {
          include: {
            changeOrders: true,
            partAllocations: { include: { part: true } },
          },
          orderBy: { createdAt: 'desc' },
        },
        workflowLogs: { orderBy: { createdAt: 'asc' } },
      },
    });
    if (!request) {
      throw new NotFoundException('Maintenance request not found');
    }
    if (!isAdmin && request.buyerUserId !== actorUserId) {
      // Check if actor is assigned provider or technician
      const isAssignedWo = request.workOrders.some(
        (wo) => wo.assignedTechnicianUserId === actorUserId,
      );
      if (!isAssignedWo) {
        throw new ForbiddenException('Access denied to this maintenance request');
      }
    }

    const [invoices, warranties] = await Promise.all([
      this.prisma.maintenanceInvoice.findMany({
        where: {
          buyerUserId: request.buyerUserId,
          vehicleId: request.vehicleId,
        },
        orderBy: { createdAt: 'desc' },
      }),
      this.prisma.vehicleWarranty.findMany({
        where: { vehicleId: request.vehicleId, isActive: true },
        orderBy: { createdAt: 'desc' },
      }),
    ]);

    return {
      request,
      invoices: invoices.map((i) => ({ ...i, totalAmount: Number(i.totalAmount) })),
      warranties,
    };
  }

  // ---- Technicians & Workshop Operations ----

  async listTechnicians(providerAccountId?: string) {
    return this.prisma.maintenanceTechnician.findMany({
      where: {
        isActive: true,
        ...(providerAccountId ? { providerAccountId } : {}),
      },
      orderBy: { createdAt: 'desc' },
    });
  }

  async upsertTechnician(
    dto: UpsertTechnicianDto,
    technicianId?: string,
    actorUserId?: string,
  ) {
    if (actorUserId) {
      await this.assertProviderAccountAccess(actorUserId, dto.providerAccountId);
    }
    if (technicianId) {
      return this.prisma.maintenanceTechnician.update({
        where: { id: technicianId },
        data: {
          name: dto.name.trim(),
          phone: dto.phone?.trim() ?? null,
          role: dto.role ?? 'TECHNICIAN',
          specialties: (dto.specialties ?? []) as Prisma.InputJsonValue,
          workingHours: (dto.workingHours ?? {}) as Prisma.InputJsonValue,
          isAvailable: dto.isAvailable ?? true,
          isActive: dto.isActive ?? true,
        },
      });
    }
    return this.prisma.maintenanceTechnician.create({
      data: {
        providerAccountId: dto.providerAccountId,
        userId: dto.userId ?? null,
        name: dto.name.trim(),
        phone: dto.phone?.trim() ?? null,
        role: dto.role ?? 'TECHNICIAN',
        specialties: (dto.specialties ?? []) as Prisma.InputJsonValue,
        workingHours: (dto.workingHours ?? {}) as Prisma.InputJsonValue,
        isAvailable: dto.isAvailable ?? true,
        isActive: dto.isActive ?? true,
      },
    });
  }

  async getTechnicianWorkOrders(technicianUserId: string) {
    // Strictly strips financial totals and buyer private contact info
    return this.prisma.repairWorkOrder.findMany({
      where: { assignedTechnicianUserId: technicianUserId },
      orderBy: { createdAt: 'desc' },
      select: {
        id: true,
        workOrderNumber: true,
        requestId: true,
        status: true,
        pausedReason: true,
        expectedDeliveryAt: true,
        diagnosticReport: true,
        technicianNotes: true,
        workStagePhotos: true,
        partsUsed: true,
        odometerAtServiceKm: true,
        createdAt: true,
        vehicle: {
          select: { id: true, make: true, model: true, year: true, plateNumber: true },
        },
      },
    });
  }

  async assignWorkOrderTechnician(
    workOrderId: string,
    dto: AssignWorkOrderTechnicianDto,
    actorUserId?: string,
  ) {
    const wo = await this.prisma.repairWorkOrder.findUnique({
      where: { id: workOrderId },
    });
    if (!wo) throw new NotFoundException('Work order not found');
    if (actorUserId) {
      await this.assertProviderAccountAccess(actorUserId, wo.providerAccountId);
    }
    const tech = await this.prisma.maintenanceTechnician.findUnique({
      where: { id: dto.technicianId },
    });
    if (!tech || !tech.isActive) {
      throw new NotFoundException('Technician not found or inactive');
    }

    return this.prisma.repairWorkOrder.update({
      where: { id: workOrderId },
      data: {
        assignedTechnicianUserId: tech.userId ?? tech.id,
        supervisorUserId: dto.supervisorUserId ?? null,
        expectedDeliveryAt: dto.expectedDeliveryAt
          ? new Date(dto.expectedDeliveryAt)
          : null,
      },
    });
  }

  async pauseWorkOrder(
    workOrderId: string,
    actorUserId: string,
    dto: PauseWorkOrderDto,
  ) {
    return this.prisma.$transaction(async (tx) => {
      const wo = await tx.repairWorkOrder.findUnique({
        where: { id: workOrderId },
      });
      if (!wo) throw new NotFoundException('Work order not found');

      const nextStage = dto.waitingForParts
        ? MaintenanceWorkflowStage.WAITING_FOR_PARTS
        : MaintenanceWorkflowStage.IN_SERVICE;

      const updated = await tx.repairWorkOrder.update({
        where: { id: workOrderId },
        data: {
          pausedReason: dto.reason.trim(),
          status: RepairWorkOrderStatus.CHANGE_ORDER_PENDING,
        },
      });

      const req = await tx.maintenanceRequest.findUnique({
        where: { id: wo.requestId },
      });
      if (req) {
        await tx.maintenanceRequest.update({
          where: { id: req.id },
          data: { workflowStage: nextStage },
        });
        await tx.maintenanceWorkflowAuditLog.create({
          data: {
            requestId: req.id,
            workOrderId: wo.id,
            fromStage: req.workflowStage,
            toStage: nextStage,
            actorUserId,
            actorRole: 'TECHNICIAN',
            reason: dto.reason.trim(),
          },
        });
      }

      return updated;
    });
  }

  // ---- Atomic Spare Parts Inventory ----

  async listSpareParts(providerAccountId?: string) {
    const items = await this.prisma.sparePartItem.findMany({
      where: {
        isActive: true,
        ...(providerAccountId ? { providerAccountId } : {}),
      },
      orderBy: { createdAt: 'desc' },
    });
    return items.map((p) => ({
      ...p,
      purchaseCost: Number(p.purchaseCost),
      salePrice: Number(p.salePrice),
      lowStock: p.quantityAvailable <= p.reorderThreshold,
    }));
  }

  async createSparePart(actorUserId: string, dto: CreateSparePartDto, isAdmin = false) {
    if (!isAdmin) {
      await this.assertProviderAccountAccess(actorUserId, dto.providerAccountId);
    }
    return this.prisma.$transaction(async (tx) => {
      const created = await tx.sparePartItem.create({
        data: {
          providerAccountId: dto.providerAccountId,
          sku: dto.sku.trim().toUpperCase(),
          nameAr: dto.nameAr.trim(),
          nameEn: dto.nameEn?.trim() ?? null,
          description: dto.description?.trim() ?? null,
          manufacturer: dto.manufacturer?.trim() ?? null,
          compatibleVehicles: (dto.compatibleVehicles ?? []) as Prisma.InputJsonValue,
          quantityAvailable: dto.quantityAvailable,
          reorderThreshold: dto.reorderThreshold ?? 5,
          purchaseCost: dto.purchaseCost,
          salePrice: dto.salePrice,
          supplierName: dto.supplierName?.trim() ?? null,
        },
      });

      if (dto.quantityAvailable > 0) {
        await tx.sparePartStockMovement.create({
          data: {
            partId: created.id,
            type: SparePartMovementType.RESTOCK,
            quantity: dto.quantityAvailable,
            previousAvailable: 0,
            newAvailable: dto.quantityAvailable,
            actorUserId,
            notes: 'Initial stock creation',
          },
        });
      }
      return created;
    });
  }

  async reservePartForWorkOrder(
    workOrderId: string,
    actorUserId: string,
    dto: ReservePartDto,
  ) {
    return this.prisma.$transaction(async (tx) => {
      const wo = await tx.repairWorkOrder.findUnique({
        where: { id: workOrderId },
      });
      if (!wo) throw new NotFoundException('Work order not found');
      await this.assertProviderAccountAccess(actorUserId, wo.providerAccountId);

      // Atomic conditional update prevents concurrent double-spend or negative stock
      const updatedCount = await tx.sparePartItem.updateMany({
        where: {
          id: dto.partId,
          isActive: true,
          quantityAvailable: { gte: dto.quantity },
        },
        data: {
          quantityAvailable: { decrement: dto.quantity },
          quantityReserved: { increment: dto.quantity },
        },
      });

      if (updatedCount.count === 0) {
        throw new ConflictException(
          'Insufficient spare part stock available for reservation',
        );
      }

      const part = await tx.sparePartItem.findUniqueOrThrow({
        where: { id: dto.partId },
      });

      const allocation = await tx.workOrderPartAllocation.create({
        data: {
          workOrderId,
          partId: dto.partId,
          quantity: dto.quantity,
          unitPrice: part.salePrice,
          status: 'RESERVED',
        },
      });

      await tx.sparePartStockMovement.create({
        data: {
          partId: dto.partId,
          workOrderId,
          type: SparePartMovementType.RESERVE,
          quantity: dto.quantity,
          previousAvailable: part.quantityAvailable + dto.quantity,
          newAvailable: part.quantityAvailable,
          actorUserId,
          notes: `Reserved for work order ${wo.workOrderNumber}`,
        },
      });

      return allocation;
    });
  }

  async issueReservedPart(allocationId: string, actorUserId: string) {
    return this.prisma.$transaction(async (tx) => {
      const alloc = await tx.workOrderPartAllocation.findUnique({
        where: { id: allocationId },
        include: { workOrder: true, part: true },
      });
      if (!alloc) throw new NotFoundException('Part allocation not found');
      await this.assertProviderAccountAccess(
        actorUserId,
        alloc.workOrder.providerAccountId,
      );
      if (alloc.status !== 'RESERVED') {
        throw new ConflictException(`Allocation is already ${alloc.status}`);
      }

      const updatedPart = await tx.sparePartItem.updateMany({
        where: {
          id: alloc.partId,
          quantityReserved: { gte: alloc.quantity },
        },
        data: { quantityReserved: { decrement: alloc.quantity } },
      });
      if (updatedPart.count === 0) {
        throw new ConflictException('Reserved stock mismatch');
      }

      const updatedAlloc = await tx.workOrderPartAllocation.update({
        where: { id: allocationId },
        data: { status: 'ISSUED' },
      });

      await tx.sparePartStockMovement.create({
        data: {
          partId: alloc.partId,
          workOrderId: alloc.workOrderId,
          type: SparePartMovementType.ISSUE,
          quantity: alloc.quantity,
          previousAvailable: alloc.part.quantityAvailable,
          newAvailable: alloc.part.quantityAvailable,
          actorUserId,
          notes: `Issued for work order ${alloc.workOrder.workOrderNumber}`,
        },
      });

      return updatedAlloc;
    });
  }

  async returnReservedPart(allocationId: string, actorUserId: string) {
    return this.prisma.$transaction(async (tx) => {
      const alloc = await tx.workOrderPartAllocation.findUnique({
        where: { id: allocationId },
        include: { workOrder: true, part: true },
      });
      if (!alloc) throw new NotFoundException('Part allocation not found');
      await this.assertProviderAccountAccess(
        actorUserId,
        alloc.workOrder.providerAccountId,
      );
      if (alloc.status !== 'RESERVED') {
        throw new ConflictException(`Cannot return allocation with status ${alloc.status}`);
      }

      const updatedPart = await tx.sparePartItem.updateMany({
        where: {
          id: alloc.partId,
          quantityReserved: { gte: alloc.quantity },
        },
        data: {
          quantityReserved: { decrement: alloc.quantity },
          quantityAvailable: { increment: alloc.quantity },
        },
      });
      if (updatedPart.count === 0) {
        throw new ConflictException('Reserved stock mismatch');
      }

      const updatedAlloc = await tx.workOrderPartAllocation.update({
        where: { id: allocationId },
        data: { status: 'RETURNED' },
      });

      await tx.sparePartStockMovement.create({
        data: {
          partId: alloc.partId,
          workOrderId: alloc.workOrderId,
          type: SparePartMovementType.RETURN,
          quantity: alloc.quantity,
          previousAvailable: alloc.part.quantityAvailable,
          newAvailable: alloc.part.quantityAvailable + alloc.quantity,
          actorUserId,
          notes: `Returned from work order ${alloc.workOrder.workOrderNumber}`,
        },
      });

      return updatedAlloc;
    });
  }

  async listAdminWorkOrders(page = 1, limit = 20) {
    const take = Math.min(50, Math.max(1, limit));
    const skip = (Math.max(1, page) - 1) * take;
    const [items, total] = await Promise.all([
      this.prisma.repairWorkOrder.findMany({
        include: {
          vehicle: { select: { id: true, make: true, model: true, year: true } },
          request: { select: { id: true, reference: true, workflowStage: true } },
        },
        orderBy: { createdAt: 'desc' },
        skip,
        take,
      }),
      this.prisma.repairWorkOrder.count(),
    ]);
    return {
      items: items.map((w) => ({
        ...w,
        authorizedAmount: Number(w.authorizedAmount),
        finalAmount: w.finalAmount ? Number(w.finalAmount) : null,
      })),
      total,
      page,
      limit: take,
    };
  }

  async adjustPartStock(
    partId: string,
    actorUserId: string,
    dto: AdjustStockDto,
    isAdmin = false,
  ) {
    return this.prisma.$transaction(async (tx) => {
      const part = await tx.sparePartItem.findUnique({ where: { id: partId } });
      if (!part) throw new NotFoundException('Spare part not found');
      if (!isAdmin) {
        await this.assertProviderAccountAccess(actorUserId, part.providerAccountId);
      }

      const isDecrement =
        dto.type === SparePartMovementType.ISSUE ||
        dto.type === SparePartMovementType.DAMAGE;

      if (isDecrement) {
        const res = await tx.sparePartItem.updateMany({
          where: { id: partId, quantityAvailable: { gte: dto.quantity } },
          data: { quantityAvailable: { decrement: dto.quantity } },
        });
        if (res.count === 0) {
          throw new ConflictException('Insufficient stock for adjustment');
        }
      } else {
        await tx.sparePartItem.update({
          where: { id: partId },
          data: { quantityAvailable: { increment: dto.quantity } },
        });
      }

      const updated = await tx.sparePartItem.findUniqueOrThrow({
        where: { id: partId },
      });

      await tx.sparePartStockMovement.create({
        data: {
          partId,
          type: dto.type,
          quantity: dto.quantity,
          previousAvailable: part.quantityAvailable,
          newAvailable: updated.quantityAvailable,
          actorUserId,
          notes: dto.notes?.trim() ?? null,
        },
      });

      return updated;
    });
  }

  async getAdminDashboardOverview() {
    const [
      totalRequests,
      newRequests,
      inProgressRequests,
      vehiclesReceived,
      readyForDelivery,
      completedRequests,
      lowStockParts,
      totalTechnicians,
      revenueAgg,
    ] = await Promise.all([
      this.prisma.maintenanceRequest.count(),
      this.prisma.maintenanceRequest.count({
        where: {
          workflowStage: {
            in: [MaintenanceWorkflowStage.SUBMITTED, MaintenanceWorkflowStage.RECEIVED],
          },
        },
      }),
      this.prisma.maintenanceRequest.count({
        where: {
          workflowStage: {
            in: [
              MaintenanceWorkflowStage.IN_SERVICE,
              MaintenanceWorkflowStage.WAITING_FOR_PARTS,
              MaintenanceWorkflowStage.QUALITY_INSPECTION,
            ],
          },
        },
      }),
      this.prisma.maintenanceRequest.count({
        where: { workflowStage: MaintenanceWorkflowStage.VEHICLE_RECEIVED },
      }),
      this.prisma.maintenanceRequest.count({
        where: { workflowStage: MaintenanceWorkflowStage.READY_FOR_DELIVERY },
      }),
      this.prisma.maintenanceRequest.count({
        where: { workflowStage: MaintenanceWorkflowStage.COMPLETED },
      }),
      this.prisma.sparePartItem.count({
        where: { isActive: true, quantityAvailable: { lte: 5 } },
      }),
      this.prisma.maintenanceTechnician.count({ where: { isActive: true } }),
      this.prisma.maintenanceInvoice.aggregate({
        _sum: { totalAmount: true },
      }),
    ]);

    return {
      totalRequests,
      newRequests,
      inProgressRequests,
      vehiclesReceived,
      readyForDelivery,
      completedRequests,
      lowStockParts,
      totalTechnicians,
      recordedRevenue: Number(revenueAgg._sum.totalAmount ?? 0),
    };
  }
}
