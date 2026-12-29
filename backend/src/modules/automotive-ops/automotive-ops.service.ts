import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { randomBytes } from 'crypto';
import { EmergencyRequestStatus, Prisma } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';

const DEFAULT_EMERGENCY_TYPES = [
  {
    slug: 'winch-rescue',
    nameAr: 'ونش إنقاذ',
    nameEn: 'Winch Rescue',
    descriptionAr: 'سحب وإنقاذ السيارات المعطلة على الطريق',
    descriptionEn: 'Roadside vehicle towing and recovery',
    iconKey: 'tow_truck',
    sortOrder: 1,
  },
  {
    slug: 'fuel-delivery',
    nameAr: 'توصيل بنزين',
    nameEn: 'Fuel Delivery',
    descriptionAr: 'توصيل وقود طارئ إلى موقعك الحالي',
    descriptionEn: 'Emergency fuel delivery to your location',
    iconKey: 'fuel',
    sortOrder: 2,
  },
  {
    slug: 'battery-jumpstart',
    nameAr: 'شحن بطارية',
    nameEn: 'Battery Jumpstart',
    descriptionAr: 'شحن أو استبدال بطارية السيارة في موقعك',
    descriptionEn: 'On-site car battery jumpstart or replacement',
    iconKey: 'battery',
    sortOrder: 3,
  },
];

const DEFAULT_SECTION_DETAIL_CONFIGS: Record<
  string,
  {
    fieldsConfig: Array<{ key: string; labelAr: string; labelEn: string; visible: boolean; required: boolean; order: number }>;
    actionsConfig: Array<{ key: string; labelAr: string; labelEn: string; enabled: boolean; order: number }>;
    locationConfig: { showMapPreview: boolean; allowGoogleMaps: boolean; maskExactLocation: boolean };
  }
> = {
  'real-estate': {
    fieldsConfig: [
      { key: 'propertyType', labelAr: 'نوع العقار', labelEn: 'Property Type', visible: true, required: true, order: 1 },
      { key: 'area', labelAr: 'المساحة', labelEn: 'Area', visible: true, required: true, order: 2 },
      { key: 'bedrooms', labelAr: 'غرف النوم', labelEn: 'Bedrooms', visible: true, required: false, order: 3 },
      { key: 'bathrooms', labelAr: 'الحمامات', labelEn: 'Bathrooms', visible: true, required: false, order: 4 },
      { key: 'finishing', labelAr: 'التشطيب', labelEn: 'Finishing', visible: true, required: false, order: 5 },
      { key: 'listingKind', labelAr: 'نوع العرض', labelEn: 'Rent/Sale', visible: true, required: true, order: 6 },
    ],
    actionsConfig: [
      { key: 'book_viewing', labelAr: 'حجز معاينة', labelEn: 'Book Viewing', enabled: true, order: 1 },
      { key: 'contact', labelAr: 'تواصل', labelEn: 'Contact', enabled: true, order: 2 },
      { key: 'financing', labelAr: 'طلب تمويل', labelEn: 'Financing', enabled: false, order: 3 },
    ],
    locationConfig: { showMapPreview: true, allowGoogleMaps: true, maskExactLocation: false },
  },
  cars: {
    fieldsConfig: [
      { key: 'brand', labelAr: 'الماركة', labelEn: 'Brand', visible: true, required: true, order: 1 },
      { key: 'model', labelAr: 'الموديل', labelEn: 'Model', visible: true, required: true, order: 2 },
      { key: 'year', labelAr: 'سنة الصنع', labelEn: 'Year', visible: true, required: true, order: 3 },
      { key: 'mileage', labelAr: 'الكيلومترات', labelEn: 'Mileage', visible: true, required: false, order: 4 },
      { key: 'transmission', labelAr: 'ناقل الحركة', labelEn: 'Transmission', visible: true, required: false, order: 5 },
      { key: 'fuelType', labelAr: 'نوع الوقود', labelEn: 'Fuel Type', visible: true, required: false, order: 6 },
      { key: 'condition', labelAr: 'الحالة', labelEn: 'Condition', visible: true, required: false, order: 7 },
    ],
    actionsConfig: [
      { key: 'book_inspection', labelAr: 'حجز فحص', labelEn: 'Book Inspection', enabled: true, order: 1 },
      { key: 'book_viewing', labelAr: 'طلب معاينة', labelEn: 'Request Viewing', enabled: true, order: 2 },
      { key: 'contact', labelAr: 'تواصل', labelEn: 'Contact', enabled: true, order: 3 },
      { key: 'financing', labelAr: 'تمويل', labelEn: 'Financing', enabled: false, order: 4 },
    ],
    locationConfig: { showMapPreview: true, allowGoogleMaps: true, maskExactLocation: false },
  },
  'home-appliances': {
    fieldsConfig: [
      { key: 'brand', labelAr: 'الماركة', labelEn: 'Brand', visible: true, required: false, order: 1 },
      { key: 'model', labelAr: 'الموديل', labelEn: 'Model', visible: true, required: false, order: 2 },
      { key: 'condition', labelAr: 'الحالة', labelEn: 'Condition', visible: true, required: true, order: 3 },
      { key: 'warranty', labelAr: 'الضمان', labelEn: 'Warranty', visible: true, required: false, order: 4 },
    ],
    actionsConfig: [
      { key: 'buy_now', labelAr: 'شراء', labelEn: 'Buy Now', enabled: true, order: 1 },
      { key: 'add_to_cart', labelAr: 'إضافة للسلة', labelEn: 'Add to Cart', enabled: true, order: 2 },
      { key: 'compare', labelAr: 'مقارنة', labelEn: 'Compare', enabled: true, order: 3 },
      { key: 'contact', labelAr: 'تواصل', labelEn: 'Contact', enabled: true, order: 4 },
    ],
    locationConfig: { showMapPreview: true, allowGoogleMaps: true, maskExactLocation: false },
  },
  'building-materials': {
    fieldsConfig: [
      { key: 'materialType', labelAr: 'نوع الخامة', labelEn: 'Material Type', visible: true, required: true, order: 1 },
      { key: 'unit', labelAr: 'الوحدة', labelEn: 'Unit', visible: true, required: true, order: 2 },
      { key: 'availableQuantity', labelAr: 'الكمية المتاحة', labelEn: 'Quantity', visible: true, required: false, order: 3 },
      { key: 'deliveryInfo', labelAr: 'معلومات التوصيل', labelEn: 'Delivery Info', visible: true, required: false, order: 4 },
    ],
    actionsConfig: [
      { key: 'request_quote', labelAr: 'طلب عرض سعر', labelEn: 'Request Quote', enabled: true, order: 1 },
      { key: 'request_boq', labelAr: 'طلب مقايسة', labelEn: 'Request BOQ', enabled: true, order: 2 },
      { key: 'request_supply', labelAr: 'طلب توريد', labelEn: 'Request Supply', enabled: true, order: 3 },
    ],
    locationConfig: { showMapPreview: true, allowGoogleMaps: true, maskExactLocation: false },
  },
  services: {
    fieldsConfig: [
      { key: 'serviceArea', labelAr: 'نطاق الخدمة', labelEn: 'Service Area', visible: true, required: false, order: 1 },
      { key: 'pricingModel', labelAr: 'نموذج التسعير', labelEn: 'Pricing Model', visible: true, required: false, order: 2 },
      { key: 'availability', labelAr: 'المواعيد المتاحة', labelEn: 'Availability', visible: true, required: false, order: 3 },
    ],
    actionsConfig: [
      { key: 'book_appointment', labelAr: 'حجز موعد', labelEn: 'Book Appointment', enabled: true, order: 1 },
      { key: 'request_service', labelAr: 'طلب خدمة', labelEn: 'Request Service', enabled: true, order: 2 },
      { key: 'contact', labelAr: 'تواصل', labelEn: 'Contact', enabled: true, order: 3 },
    ],
    locationConfig: { showMapPreview: true, allowGoogleMaps: true, maskExactLocation: false },
  },
  fashion: {
    fieldsConfig: [
      { key: 'brand', labelAr: 'الماركة', labelEn: 'Brand', visible: true, required: false, order: 1 },
      { key: 'size', labelAr: 'المقاس', labelEn: 'Size', visible: true, required: false, order: 2 },
      { key: 'color', labelAr: 'اللون', labelEn: 'Color', visible: true, required: false, order: 3 },
      { key: 'material', labelAr: 'الخامة', labelEn: 'Material', visible: true, required: false, order: 4 },
      { key: 'condition', labelAr: 'الحالة', labelEn: 'Condition', visible: true, required: false, order: 5 },
    ],
    actionsConfig: [
      { key: 'buy_now', labelAr: 'شراء', labelEn: 'Buy Now', enabled: true, order: 1 },
      { key: 'add_to_cart', labelAr: 'إضافة للسلة', labelEn: 'Add to Cart', enabled: true, order: 2 },
    ],
    locationConfig: { showMapPreview: false, allowGoogleMaps: false, maskExactLocation: true },
  },
};

@Injectable()
export class AutomotiveOpsService {
  constructor(private readonly prisma: PrismaService) {}

  // =========================================================================
  // ROADSIDE EMERGENCY SERVICES (Phase 3A)
  // =========================================================================

  private async ensureDefaultEmergencyTypes() {
    const count = await this.prisma.emergencyServiceType.count();
    if (count > 0) return;
    await this.prisma.emergencyServiceType.createMany({
      data: DEFAULT_EMERGENCY_TYPES,
      skipDuplicates: true,
    });
  }

  async listEmergencyTypes(activeOnly = true) {
    await this.ensureDefaultEmergencyTypes();
    return this.prisma.emergencyServiceType.findMany({
      where: activeOnly ? { isActive: true } : undefined,
      orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }],
    });
  }

  async createEmergencyType(
    adminId: string,
    dto: {
      slug: string;
      nameAr: string;
      nameEn: string;
      descriptionAr?: string;
      descriptionEn?: string;
      iconKey?: string;
      sortOrder?: number;
      isActive?: boolean;
      availabilityConfig?: Record<string, unknown>;
    },
  ) {
    if (!dto.slug?.trim() || !dto.nameAr?.trim() || !dto.nameEn?.trim()) {
      throw new BadRequestException('slug, nameAr, and nameEn are required');
    }
    const created = await this.prisma.emergencyServiceType.create({
      data: {
        slug: dto.slug.trim().toLowerCase(),
        nameAr: dto.nameAr.trim(),
        nameEn: dto.nameEn.trim(),
        descriptionAr: dto.descriptionAr?.trim() || null,
        descriptionEn: dto.descriptionEn?.trim() || null,
        iconKey: dto.iconKey?.trim() || null,
        sortOrder: dto.sortOrder ?? 0,
        isActive: dto.isActive ?? true,
        availabilityConfig: (dto.availabilityConfig ?? {}) as Prisma.InputJsonValue,
      },
    });
    await this.writeAuditLog(adminId, 'automotive.emergency_type.create', 'emergency_service_type', created.id, { slug: created.slug });
    return created;
  }

  async updateEmergencyType(
    adminId: string,
    id: string,
    dto: Partial<{
      nameAr: string;
      nameEn: string;
      descriptionAr: string;
      descriptionEn: string;
      iconKey: string;
      sortOrder: number;
      isActive: boolean;
      availabilityConfig: Record<string, unknown>;
    }>,
  ) {
    const existing = await this.prisma.emergencyServiceType.findUnique({ where: { id } });
    if (!existing) throw new NotFoundException('Emergency service type not found');

    const updated = await this.prisma.emergencyServiceType.update({
      where: { id },
      data: {
        ...(dto.nameAr !== undefined ? { nameAr: dto.nameAr.trim() } : {}),
        ...(dto.nameEn !== undefined ? { nameEn: dto.nameEn.trim() } : {}),
        ...(dto.descriptionAr !== undefined ? { descriptionAr: dto.descriptionAr } : {}),
        ...(dto.descriptionEn !== undefined ? { descriptionEn: dto.descriptionEn } : {}),
        ...(dto.iconKey !== undefined ? { iconKey: dto.iconKey } : {}),
        ...(dto.sortOrder !== undefined ? { sortOrder: dto.sortOrder } : {}),
        ...(dto.isActive !== undefined ? { isActive: dto.isActive } : {}),
        ...(dto.availabilityConfig !== undefined
          ? { availabilityConfig: dto.availabilityConfig as Prisma.InputJsonValue }
          : {}),
      },
    });
    await this.writeAuditLog(adminId, 'automotive.emergency_type.update', 'emergency_service_type', id, dto);
    return updated;
  }

  async createEmergencyRequest(
    userId: string,
    dto: {
      serviceTypeSlug?: string;
      serviceTypeId?: string;
      latitude: number;
      longitude: number;
      locationAccuracy?: number;
      locationAddress?: string;
      vehicleInfo?: Record<string, unknown>;
      problemType: string;
      notes?: string;
      contactPhone?: string;
      contactName?: string;
      idempotencyKey?: string;
    },
  ) {
    await this.ensureDefaultEmergencyTypes();

    if (
      typeof dto.latitude !== 'number' ||
      typeof dto.longitude !== 'number' ||
      !Number.isFinite(dto.latitude) ||
      !Number.isFinite(dto.longitude) ||
      dto.latitude < -90 ||
      dto.latitude > 90 ||
      dto.longitude < -180 ||
      dto.longitude > 180
    ) {
      throw new BadRequestException('Valid latitude and longitude are required');
    }
    if (!dto.problemType?.trim()) {
      throw new BadRequestException('problemType is required');
    }

    const idemKey = dto.idempotencyKey?.trim() || null;
    if (idemKey) {
      const existing = await this.prisma.emergencyServiceRequest.findUnique({
        where: { idempotencyKey: idemKey },
        include: { serviceType: true },
      });
      if (existing) {
        if (existing.userId !== userId) {
          throw new ForbiddenException('Idempotency key belongs to another user');
        }
        return { ...existing, idempotentReplay: true };
      }
    }

    const serviceType = dto.serviceTypeId
      ? await this.prisma.emergencyServiceType.findUnique({ where: { id: dto.serviceTypeId } })
      : await this.prisma.emergencyServiceType.findUnique({
          where: { slug: (dto.serviceTypeSlug ?? '').trim().toLowerCase() },
        });

    if (!serviceType || !serviceType.isActive) {
      throw new BadRequestException('Selected emergency service type is unavailable');
    }

    const reference = `SOS-${Date.now().toString(36).toUpperCase()}-${randomBytes(3).toString('hex').toUpperCase()}`;
    const nowIso = new Date().toISOString();

    try {
      return await this.prisma.emergencyServiceRequest.create({
        data: {
          reference,
          idempotencyKey: idemKey,
          userId,
          serviceTypeId: serviceType.id,
          status: EmergencyRequestStatus.PENDING,
          latitude: Number(dto.latitude),
          longitude: Number(dto.longitude),
          locationAccuracy: dto.locationAccuracy ?? null,
          locationAddress: dto.locationAddress?.trim() || null,
          vehicleInfo: (dto.vehicleInfo ?? {}) as Prisma.InputJsonValue,
          problemType: dto.problemType.trim(),
          notes: dto.notes?.trim() || null,
          contactPhone: dto.contactPhone?.trim() || null,
          contactName: dto.contactName?.trim() || null,
          statusHistory: [
            { status: EmergencyRequestStatus.CREATED, at: nowIso, actor: userId },
            { status: EmergencyRequestStatus.PENDING, at: nowIso, actor: 'system' },
          ] as Prisma.InputJsonValue,
        },
        include: { serviceType: true },
      });
    } catch (err: any) {
      if (err?.code === 'P2002' && idemKey) {
        const existing = await this.prisma.emergencyServiceRequest.findUnique({
          where: { idempotencyKey: idemKey },
          include: { serviceType: true },
        });
        if (existing && existing.userId === userId) {
          return { ...existing, idempotentReplay: true };
        }
      }
      throw err;
    }
  }

  async listUserEmergencyRequests(userId: string, page = 1, limit = 20) {
    const safePage = Math.max(1, page);
    const safeLimit = Math.min(50, Math.max(1, limit));
    const [items, total] = await Promise.all([
      this.prisma.emergencyServiceRequest.findMany({
        where: { userId },
        include: { serviceType: true },
        orderBy: { createdAt: 'desc' },
        skip: (safePage - 1) * safeLimit,
        take: safeLimit,
      }),
      this.prisma.emergencyServiceRequest.count({ where: { userId } }),
    ]);
    return {
      items,
      meta: { total, page: safePage, limit: safeLimit, totalPages: Math.max(1, Math.ceil(total / safeLimit)) },
    };
  }

  async getUserEmergencyRequest(userId: string, id: string) {
    const req = await this.prisma.emergencyServiceRequest.findUnique({
      where: { id },
      include: { serviceType: true },
    });
    if (!req) throw new NotFoundException('Emergency request not found');
    if (req.userId !== userId) throw new ForbiddenException('Access denied');
    return req;
  }

  async cancelUserEmergencyRequest(userId: string, id: string) {
    const req = await this.getUserEmergencyRequest(userId, id);
    if (req.status === EmergencyRequestStatus.COMPLETED || req.status === EmergencyRequestStatus.CANCELLED) {
      throw new BadRequestException('Cannot cancel a completed or already cancelled request');
    }
    const history = Array.isArray(req.statusHistory) ? [...(req.statusHistory as unknown[])] : [];
    history.push({ status: EmergencyRequestStatus.CANCELLED, at: new Date().toISOString(), actor: userId });

    return this.prisma.emergencyServiceRequest.update({
      where: { id },
      data: {
        status: EmergencyRequestStatus.CANCELLED,
        statusHistory: history as Prisma.InputJsonValue,
      },
      include: { serviceType: true },
    });
  }

  async adminListEmergencyRequests(query: {
    page?: number;
    limit?: number;
    status?: string;
    serviceTypeId?: string;
    search?: string;
  }) {
    const page = Math.max(1, Number(query.page) || 1);
    const limit = Math.min(100, Math.max(1, Number(query.limit) || 20));
    const where: Prisma.EmergencyServiceRequestWhereInput = {};
    if (query.status && Object.values(EmergencyRequestStatus).includes(query.status as EmergencyRequestStatus)) {
      where.status = query.status as EmergencyRequestStatus;
    }
    if (query.serviceTypeId) where.serviceTypeId = query.serviceTypeId;
    if (query.search?.trim()) {
      const s = query.search.trim();
      where.OR = [
        { reference: { contains: s, mode: 'insensitive' } },
        { problemType: { contains: s, mode: 'insensitive' } },
        { contactPhone: { contains: s, mode: 'insensitive' } },
        { locationAddress: { contains: s, mode: 'insensitive' } },
      ];
    }

    const [items, total] = await Promise.all([
      this.prisma.emergencyServiceRequest.findMany({
        where,
        include: { serviceType: true },
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
      this.prisma.emergencyServiceRequest.count({ where }),
    ]);

    return {
      items,
      meta: { total, page, limit, totalPages: Math.max(1, Math.ceil(total / limit)) },
    };
  }

  async adminUpdateEmergencyRequest(
    adminId: string,
    id: string,
    dto: {
      status?: EmergencyRequestStatus;
      providerAccountId?: string | null;
      notes?: string;
    },
  ) {
    const existing = await this.prisma.emergencyServiceRequest.findUnique({ where: { id } });
    if (!existing) throw new NotFoundException('Emergency request not found');

    const history = Array.isArray(existing.statusHistory) ? [...(existing.statusHistory as unknown[])] : [];
    const nextStatus = dto.status ?? (dto.providerAccountId ? EmergencyRequestStatus.PROVIDER_ASSIGNED : existing.status);
    if (nextStatus !== existing.status) {
      history.push({ status: nextStatus, at: new Date().toISOString(), actor: adminId, notes: dto.notes ?? null });
    }

    const updated = await this.prisma.emergencyServiceRequest.update({
      where: { id },
      data: {
        status: nextStatus,
        ...(dto.providerAccountId !== undefined ? { providerAccountId: dto.providerAccountId } : {}),
        assignedByAdminId: dto.providerAccountId ? adminId : existing.assignedByAdminId,
        statusHistory: history as Prisma.InputJsonValue,
      },
      include: { serviceType: true },
    });

    await this.writeAuditLog(adminId, 'automotive.emergency_request.update', 'emergency_service_request', id, {
      status: nextStatus,
      providerAccountId: dto.providerAccountId,
    });
    return updated;
  }

  // =========================================================================
  // FEATURED SERVICES (Phase 2D — Separate from Organic Most Requested)
  // =========================================================================

  async listActiveFeaturedServices(sectionSlug = 'services') {
    const now = new Date();
    const placements = await this.prisma.featuredServicePlacement.findMany({
      where: {
        sectionSlug,
        isActive: true,
        AND: [
          { OR: [{ startsAt: null }, { startsAt: { lte: now } }] },
          { OR: [{ endsAt: null }, { endsAt: { gte: now } }] },
        ],
      },
      orderBy: [{ sortOrder: 'asc' }, { createdAt: 'desc' }],
    });

    if (placements.length === 0) return [];
    const listingIds = placements.map((p) => p.listingId);
    const listings = await this.prisma.listing.findMany({
      where: { id: { in: listingIds }, deletedAt: null, publicationStatus: 'published' },
      include: {
        account: { select: { id: true, displayName: true, logoUrl: true, verificationTier: true } },
        category: { select: { id: true, slug: true, nameAr: true, nameEn: true } },
        media: { orderBy: { sortOrder: 'asc' }, take: 1, select: { publicUrl: true } },
      },
    });
    const byId = new Map(listings.map((l) => [l.id, l]));
    return placements
      .map((p) => {
        const l = byId.get(p.listingId);
        if (!l) return null;
        return {
          placementId: p.id,
          sortOrder: p.sortOrder,
          badgeTextAr: p.badgeTextAr,
          badgeTextEn: p.badgeTextEn,
          listingId: l.id,
          title: l.title,
          description: l.description,
          price: Number(l.price),
          currency: l.currency,
          coverImageUrl: l.media[0]?.publicUrl ?? null,
          providerId: l.accountId,
          providerName: l.account?.displayName ?? '',
          category: l.category,
          location: [l.cityName, l.districtName].filter(Boolean).join('، '),
        };
      })
      .filter(Boolean);
  }

  async adminListFeaturedServices(query: { page?: number; limit?: number; sectionSlug?: string }) {
    const page = Math.max(1, Number(query.page) || 1);
    const limit = Math.min(100, Math.max(1, Number(query.limit) || 20));
    const where: Prisma.FeaturedServicePlacementWhereInput = query.sectionSlug
      ? { sectionSlug: query.sectionSlug }
      : {};
    const [items, total] = await Promise.all([
      this.prisma.featuredServicePlacement.findMany({
        where,
        orderBy: [{ sortOrder: 'asc' }, { createdAt: 'desc' }],
        skip: (page - 1) * limit,
        take: limit,
      }),
      this.prisma.featuredServicePlacement.count({ where }),
    ]);

    const listingIds = items.map((i) => i.listingId);
    const listings = listingIds.length
      ? await this.prisma.listing.findMany({
          where: { id: { in: listingIds } },
          select: {
            id: true,
            title: true,
            price: true,
            account: { select: { id: true, displayName: true } },
            media: { orderBy: { sortOrder: 'asc' }, take: 1, select: { publicUrl: true } },
          },
        })
      : [];
    const byId = new Map(listings.map((l) => [l.id, l]));

    return {
      items: items.map((item) => ({
        ...item,
        listing: byId.get(item.listingId) ?? null,
      })),
      meta: { total, page, limit, totalPages: Math.max(1, Math.ceil(total / limit)) },
    };
  }

  async adminUpsertFeaturedService(
    adminId: string,
    dto: {
      listingId: string;
      sectionSlug?: string;
      sortOrder?: number;
      isActive?: boolean;
      startsAt?: string | null;
      endsAt?: string | null;
      badgeTextAr?: string | null;
      badgeTextEn?: string | null;
    },
  ) {
    const listing = await this.prisma.listing.findFirst({
      where: { id: dto.listingId, deletedAt: null },
      select: { id: true },
    });
    if (!listing) throw new NotFoundException('Service listing not found');

    const result = await this.prisma.featuredServicePlacement.upsert({
      where: { listingId: dto.listingId },
      create: {
        listingId: dto.listingId,
        sectionSlug: dto.sectionSlug ?? 'services',
        sortOrder: dto.sortOrder ?? 0,
        isActive: dto.isActive ?? true,
        startsAt: dto.startsAt ? new Date(dto.startsAt) : null,
        endsAt: dto.endsAt ? new Date(dto.endsAt) : null,
        badgeTextAr: dto.badgeTextAr ?? null,
        badgeTextEn: dto.badgeTextEn ?? null,
        createdByAdminId: adminId,
      },
      update: {
        ...(dto.sectionSlug !== undefined ? { sectionSlug: dto.sectionSlug } : {}),
        ...(dto.sortOrder !== undefined ? { sortOrder: dto.sortOrder } : {}),
        ...(dto.isActive !== undefined ? { isActive: dto.isActive } : {}),
        ...(dto.startsAt !== undefined ? { startsAt: dto.startsAt ? new Date(dto.startsAt) : null } : {}),
        ...(dto.endsAt !== undefined ? { endsAt: dto.endsAt ? new Date(dto.endsAt) : null } : {}),
        ...(dto.badgeTextAr !== undefined ? { badgeTextAr: dto.badgeTextAr } : {}),
        ...(dto.badgeTextEn !== undefined ? { badgeTextEn: dto.badgeTextEn } : {}),
      },
    });
    await this.writeAuditLog(adminId, 'services.featured.upsert', 'featured_service_placement', result.id, dto);
    return result;
  }

  async adminDeleteFeaturedService(adminId: string, id: string) {
    await this.prisma.featuredServicePlacement.delete({ where: { id } });
    await this.writeAuditLog(adminId, 'services.featured.delete', 'featured_service_placement', id, {});
    return { deleted: true };
  }

  // =========================================================================
  // DYNAMIC AUTOMOTIVE CATEGORIES (Phase 3B — Reuses Category table)
  // =========================================================================

  async listAutomotiveCategories() {
    const carsRoot = await this.prisma.category.findFirst({
      where: { slug: { in: ['cars', 'automotive', 'cars-maintenance'] }, isActive: true },
      select: { id: true, slug: true, nameAr: true, nameEn: true },
    });
    if (!carsRoot) return [];

    return this.prisma.category.findMany({
      where: { parentId: carsRoot.id, isActive: true },
      orderBy: [{ sortOrder: 'asc' }, { nameAr: 'asc' }],
      select: {
        id: true,
        slug: true,
        nameAr: true,
        nameEn: true,
        iconUrl: true,
        imageUrl: true,
        sortOrder: true,
        isActive: true,
        parentId: true,
        fields: {
          orderBy: { sortOrder: 'asc' },
          select: {
            id: true,
            fieldKey: true,
            labelAr: true,
            labelEn: true,
            fieldType: true,
            isRequired: true,
            isFilterable: true,
          },
        },
      },
    });
  }

  // =========================================================================
  // MAINTENANCE DISCOVERY (Phase 3C)
  // =========================================================================

  async listMaintenanceCenters(query: { search?: string; page?: number; limit?: number; featuredOnly?: boolean }) {
    const page = Math.max(1, Number(query.page) || 1);
    const limit = Math.min(50, Math.max(1, Number(query.limit) || 20));

    const memberships = await this.prisma.sectionMembership.findMany({
      where: {
        status: 'ACTIVE',
        activityType: { slug: { in: ['maintenance_center', 'automotive_service_provider'] } },
      },
      select: { userId: true },
    });
    const memberUserIds = Array.from(new Set(memberships.map((m) => m.userId)));

    const where: Prisma.AccountWhereInput = {
      isActive: true,
      OR: [
        ...(memberUserIds.length > 0 ? [{ ownerUserId: { in: memberUserIds } }] : []),
        {
          listings: {
            some: {
              deletedAt: null,
              publicationStatus: 'published',
              category: { slug: { in: ['workshops-maintenance', 'maintenance', 'car-maintenance', 'automotive-services'] } },
            },
          },
        },
      ],
      ...(query.search?.trim()
        ? {
            displayName: { contains: query.search.trim(), mode: 'insensitive' },
          }
        : {}),
    };

    const [accounts, total] = await Promise.all([
      this.prisma.account.findMany({
        where,
        include: {
          businessProfile: true,
          listings: {
            where: { deletedAt: null, publicationStatus: 'published' },
            take: 5,
            select: {
              id: true,
              title: true,
              price: true,
              currency: true,
              media: { orderBy: { sortOrder: 'asc' }, take: 1, select: { publicUrl: true } },
            },
          },
        },
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
      this.prisma.account.count({ where }),
    ]);

    const items = accounts
      .map((acc) => {
        const settings = (acc.businessProfile?.categorySettings as Record<string, unknown> | null) ?? {};
        const maintenanceMeta = (settings.maintenance as Record<string, unknown> | undefined) ?? {};
        return {
          id: acc.id,
          name: acc.businessProfile?.businessName ?? acc.displayName,
          description: acc.businessProfile?.description ?? acc.bio,
          logoUrl: acc.businessProfile?.logoUrl ?? acc.logoUrl,
          coverImageUrl: acc.businessProfile?.coverImageUrl ?? acc.bannerUrl,
          city: acc.businessProfile?.city ?? null,
          district: acc.businessProfile?.district ?? null,
          address: acc.businessProfile?.address ?? null,
          latitude: acc.businessProfile?.latitude ?? null,
          longitude: acc.businessProfile?.longitude ?? null,
          workingHours: acc.businessProfile?.workingHours ?? null,
          contactPhone: acc.businessProfile?.contactPhone ?? null,
          verificationTier: acc.verificationTier,
          isFeatured: Boolean(maintenanceMeta.isFeatured),
          sortOrder: Number(maintenanceMeta.sortOrder ?? 0),
          servicesCount: acc.listings.length,
          services: acc.listings.map((l) => ({
            id: l.id,
            title: l.title,
            price: Number(l.price),
            currency: l.currency,
            imageUrl: l.media[0]?.publicUrl ?? null,
          })),
        };
      })
      .filter((c) => (!query.featuredOnly ? true : c.isFeatured))
      .sort((a, b) => (b.isFeatured ? 1 : 0) - (a.isFeatured ? 1 : 0) || a.sortOrder - b.sortOrder);

    return {
      items,
      meta: { total, page, limit, totalPages: Math.max(1, Math.ceil(total / limit)) },
    };
  }

  async getMaintenanceCenterDetail(accountId: string) {
    const acc = await this.prisma.account.findUnique({
      where: { id: accountId },
      include: {
        businessProfile: true,
        listings: {
          where: { deletedAt: null, publicationStatus: 'published' },
          include: {
            category: { select: { id: true, slug: true, nameAr: true, nameEn: true } },
            media: { orderBy: { sortOrder: 'asc' }, take: 1, select: { publicUrl: true } },
          },
          orderBy: { createdAt: 'desc' },
        },
      },
    });
    if (!acc) throw new NotFoundException('Maintenance center not found');

    return {
      id: acc.id,
      name: acc.businessProfile?.businessName ?? acc.displayName,
      description: acc.businessProfile?.description ?? acc.bio,
      logoUrl: acc.businessProfile?.logoUrl ?? acc.logoUrl,
      coverImageUrl: acc.businessProfile?.coverImageUrl ?? acc.bannerUrl,
      city: acc.businessProfile?.city ?? null,
      district: acc.businessProfile?.district ?? null,
      address: acc.businessProfile?.address ?? null,
      latitude: acc.businessProfile?.latitude ?? null,
      longitude: acc.businessProfile?.longitude ?? null,
      workingHours: acc.businessProfile?.workingHours ?? null,
      contactPhone: acc.businessProfile?.contactPhone ?? null,
      verificationTier: acc.verificationTier,
      services: acc.listings.map((l) => ({
        id: l.id,
        title: l.title,
        description: l.description,
        price: Number(l.price),
        currency: l.currency,
        category: l.category,
        imageUrl: l.media[0]?.publicUrl ?? null,
      })),
    };
  }

  async adminUpdateMaintenanceCenter(
    adminId: string,
    accountId: string,
    dto: { isFeatured?: boolean; sortOrder?: number; isVisible?: boolean },
  ) {
    const profile = await this.prisma.sellerBusinessProfile.findUnique({ where: { accountId } });
    if (!profile) throw new NotFoundException('Seller business profile not found');

    const currentSettings = (profile.categorySettings as Record<string, unknown> | null) ?? {};
    const currentMaint = (currentSettings.maintenance as Record<string, unknown> | undefined) ?? {};
    const nextSettings = {
      ...currentSettings,
      maintenance: {
        ...currentMaint,
        ...(dto.isFeatured !== undefined ? { isFeatured: dto.isFeatured } : {}),
        ...(dto.sortOrder !== undefined ? { sortOrder: dto.sortOrder } : {}),
        ...(dto.isVisible !== undefined ? { isVisible: dto.isVisible } : {}),
      },
    };

    const updated = await this.prisma.sellerBusinessProfile.update({
      where: { accountId },
      data: { categorySettings: nextSettings as Prisma.InputJsonValue },
    });
    await this.writeAuditLog(adminId, 'automotive.maintenance_center.update', 'seller_business_profile', accountId, dto);
    return updated;
  }

  // =========================================================================
  // SECTION DETAIL CONFIGURATIONS (Phase 4D)
  // =========================================================================

  async getSectionDetailConfig(sectionSlug: string) {
    const slug = sectionSlug.trim().toLowerCase();
    const row = await this.prisma.sectionDetailConfig.findUnique({
      where: { sectionSlug: slug },
    });
    if (row) return row;

    const fallback = DEFAULT_SECTION_DETAIL_CONFIGS[slug] ?? DEFAULT_SECTION_DETAIL_CONFIGS.services;
    return {
      sectionSlug: slug,
      fieldsConfig: fallback.fieldsConfig,
      actionsConfig: fallback.actionsConfig,
      locationConfig: fallback.locationConfig,
      displayConfig: {},
      isActive: true,
    };
  }

  async adminListSectionDetailConfigs() {
    const rows = await this.prisma.sectionDetailConfig.findMany({
      orderBy: { sectionSlug: 'asc' },
    });
    const bySlug = new Map(rows.map((r) => [r.sectionSlug, r]));
    return Object.keys(DEFAULT_SECTION_DETAIL_CONFIGS).map((slug) => {
      const existing = bySlug.get(slug);
      if (existing) return existing;
      const def = DEFAULT_SECTION_DETAIL_CONFIGS[slug];
      return {
        id: null,
        sectionSlug: slug,
        fieldsConfig: def.fieldsConfig,
        actionsConfig: def.actionsConfig,
        locationConfig: def.locationConfig,
        displayConfig: {},
        isActive: true,
      };
    });
  }

  async adminUpsertSectionDetailConfig(
    adminId: string,
    sectionSlug: string,
    dto: {
      fieldsConfig?: unknown[];
      actionsConfig?: unknown[];
      locationConfig?: Record<string, unknown>;
      displayConfig?: Record<string, unknown>;
      isActive?: boolean;
    },
  ) {
    const slug = sectionSlug.trim().toLowerCase();
    const def = DEFAULT_SECTION_DETAIL_CONFIGS[slug] ?? DEFAULT_SECTION_DETAIL_CONFIGS.services;
    const saved = await this.prisma.sectionDetailConfig.upsert({
      where: { sectionSlug: slug },
      create: {
        sectionSlug: slug,
        fieldsConfig: (dto.fieldsConfig ?? def.fieldsConfig) as Prisma.InputJsonValue,
        actionsConfig: (dto.actionsConfig ?? def.actionsConfig) as Prisma.InputJsonValue,
        locationConfig: (dto.locationConfig ?? def.locationConfig) as Prisma.InputJsonValue,
        displayConfig: (dto.displayConfig ?? {}) as Prisma.InputJsonValue,
        isActive: dto.isActive ?? true,
        updatedByAdminId: adminId,
      },
      update: {
        ...(dto.fieldsConfig !== undefined ? { fieldsConfig: dto.fieldsConfig as Prisma.InputJsonValue } : {}),
        ...(dto.actionsConfig !== undefined ? { actionsConfig: dto.actionsConfig as Prisma.InputJsonValue } : {}),
        ...(dto.locationConfig !== undefined ? { locationConfig: dto.locationConfig as Prisma.InputJsonValue } : {}),
        ...(dto.displayConfig !== undefined ? { displayConfig: dto.displayConfig as Prisma.InputJsonValue } : {}),
        ...(dto.isActive !== undefined ? { isActive: dto.isActive } : {}),
        updatedByAdminId: adminId,
      },
    });
    await this.writeAuditLog(adminId, 'listings.details_config.update', 'section_detail_config', slug, dto);
    return saved;
  }

  // =========================================================================
  // SELLER BUSINESS ACTIVITIES (Phase 5 Admin)
  // =========================================================================

  async adminListSellerActivities(query: {
    page?: number;
    limit?: number;
    sectionSlug?: string;
    status?: string;
    search?: string;
  }) {
    const page = Math.max(1, Number(query.page) || 1);
    const limit = Math.min(100, Math.max(1, Number(query.limit) || 20));

    const where: Prisma.SectionMembershipWhereInput = {
      ...(query.sectionSlug ? { section: { slug: query.sectionSlug } } : {}),
      ...(query.status ? { status: query.status as never } : {}),
      ...(query.search?.trim()
        ? {
            user: {
              OR: [
                { fullName: { contains: query.search.trim(), mode: 'insensitive' } },
                { phone: { contains: query.search.trim(), mode: 'insensitive' } },
              ],
            },
          }
        : {}),
    };

    const [items, total] = await Promise.all([
      this.prisma.sectionMembership.findMany({
        where,
        include: {
          user: { select: { id: true, fullName: true, phone: true, email: true } },
          section: { select: { id: true, slug: true, nameAr: true, nameEn: true } },
          activityType: { select: { id: true, slug: true, nameAr: true, nameEn: true } },
        },
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
      this.prisma.sectionMembership.count({ where }),
    ]);

    return {
      items,
      meta: { total, page, limit, totalPages: Math.max(1, Math.ceil(total / limit)) },
    };
  }

  async adminUpdateSellerActivityStatus(
    adminId: string,
    membershipId: string,
    dto: { status: string; notes?: string },
  ) {
    const existing = await this.prisma.sectionMembership.findUnique({
      where: { id: membershipId },
    });
    if (!existing) throw new NotFoundException('Seller section membership not found');

    const updated = await this.prisma.sectionMembership.update({
      where: { id: membershipId },
      data: {
        status: dto.status as never,
      },
      include: {
        section: { select: { slug: true, nameAr: true } },
        activityType: { select: { slug: true, nameAr: true } },
      },
    });
    await this.writeAuditLog(adminId, 'automotive.seller_activity.update', 'section_membership', membershipId, {
      previousStatus: existing.status,
      status: dto.status,
      notes: dto.notes ?? null,
    });
    return updated;
  }

  private async writeAuditLog(
    adminId: string,
    action: string,
    entityType: string,
    entityId: string,
    metadata: unknown,
  ) {
    try {
      await this.prisma.auditLog.create({
        data: {
          actorId: adminId,
          actorType: 'staff',
          action,
          targetEntity: entityType,
          targetId: entityId,
          diffPayload: (metadata ?? {}) as Prisma.InputJsonValue,
        },
      });
    } catch {
      // Non-blocking audit log fallback
    }
  }
}
