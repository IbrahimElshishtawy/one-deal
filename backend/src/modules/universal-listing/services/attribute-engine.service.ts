import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, UleAttributeDataType } from '@prisma/client';
import { PrismaService } from '../../../core/database/prisma.service';
import { RedisService } from '../../../core/redis/redis.service';
import {
  ULE_CACHE_KEYS,
  ULE_SHARED_SECTION_SLUG,
} from '../constants/ule-sections.constant';
import {
  CreateUleAttributeDefinitionDto,
  CreateUleAttributeGroupDto,
  CreateUleListingTypeDto,
  QueryUleAttributesDto,
  UpdateUleAttributeDefinitionDto,
  ValidateUleAttributesDto,
} from '../dto/ule-attributes.dto';
import {
  UleAttributeValidatorService,
  UleValidationResult,
} from './attribute-validator.service';

@Injectable()
export class UleAttributeEngineService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
    private readonly validator: UleAttributeValidatorService,
  ) {}

  // ---------------------------------------------------------------------------
  // Listing Types
  // ---------------------------------------------------------------------------

  async createListingType(dto: CreateUleListingTypeDto) {
    const existing = await this.prisma.uleListingType.findUnique({
      where: {
        uq_ule_listing_type_section_code: {
          sectionSlug: dto.sectionSlug,
          code: dto.code,
        },
      },
    });
    if (existing) {
      throw new ConflictException(
        `Listing type "${dto.code}" already exists in section "${dto.sectionSlug}".`,
      );
    }

    const created = await this.prisma.uleListingType.create({
      data: {
        sectionSlug: dto.sectionSlug,
        code: dto.code,
        nameAr: dto.nameAr,
        nameEn: dto.nameEn,
        descriptionAr: dto.descriptionAr,
        descriptionEn: dto.descriptionEn,
        defaultListingKind: dto.defaultListingKind ?? 'product',
        sortOrder: dto.sortOrder ?? 0,
        isActive: dto.isActive ?? true,
      },
    });

    await this.invalidateSectionCache(dto.sectionSlug);
    return created;
  }

  async listListingTypes(sectionSlug?: string, onlyActive = false) {
    return this.prisma.uleListingType.findMany({
      where: {
        ...(sectionSlug ? { sectionSlug } : {}),
        ...(onlyActive ? { isActive: true } : {}),
      },
      orderBy: [{ sectionSlug: 'asc' }, { sortOrder: 'asc' }, { createdAt: 'asc' }],
    });
  }

  // ---------------------------------------------------------------------------
  // Attribute Groups
  // ---------------------------------------------------------------------------

  async createAttributeGroup(dto: CreateUleAttributeGroupDto) {
    const existing = await this.prisma.uleAttributeGroup.findUnique({
      where: {
        uq_ule_attr_group_section_code: {
          sectionSlug: dto.sectionSlug,
          code: dto.code,
        },
      },
    });
    if (existing) {
      throw new ConflictException(
        `Attribute group "${dto.code}" already exists in section "${dto.sectionSlug}".`,
      );
    }

    const created = await this.prisma.uleAttributeGroup.create({
      data: {
        sectionSlug: dto.sectionSlug,
        code: dto.code,
        nameAr: dto.nameAr,
        nameEn: dto.nameEn,
        descriptionAr: dto.descriptionAr,
        descriptionEn: dto.descriptionEn,
        icon: dto.icon,
        sortOrder: dto.sortOrder ?? 0,
        isActive: dto.isActive ?? true,
      },
    });

    await this.invalidateSectionCache(dto.sectionSlug);
    return created;
  }

  async listAttributeGroups(sectionSlug?: string, includeShared = true) {
    const sectionFilter = sectionSlug
      ? includeShared
        ? { in: [sectionSlug, ULE_SHARED_SECTION_SLUG] }
        : sectionSlug
      : undefined;

    return this.prisma.uleAttributeGroup.findMany({
      where: {
        ...(sectionFilter ? { sectionSlug: sectionFilter } : {}),
      },
      orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }],
      include: {
        _count: { select: { attributes: true } },
      },
    });
  }

  // ---------------------------------------------------------------------------
  // Attribute Definitions
  // ---------------------------------------------------------------------------

  async createAttributeDefinition(
    dto: CreateUleAttributeDefinitionDto,
    adminId?: string,
  ) {
    // Prevent section-key collision and enforce group section alignment
    const existing = await this.prisma.uleAttributeDefinition.findUnique({
      where: {
        uq_ule_attr_def_section_key: {
          sectionSlug: dto.sectionSlug,
          key: dto.key,
        },
      },
    });
    if (existing) {
      throw new ConflictException(
        `Attribute "${dto.key}" already exists in section "${dto.sectionSlug}".`,
      );
    }

    if (dto.groupId) {
      const group = await this.prisma.uleAttributeGroup.findUnique({
        where: { id: dto.groupId },
      });
      if (!group) {
        throw new NotFoundException('Attribute group not found.');
      }
      if (
        group.sectionSlug !== dto.sectionSlug &&
        group.sectionSlug !== ULE_SHARED_SECTION_SLUG
      ) {
        throw new BadRequestException(
          `Group belongs to section "${group.sectionSlug}" and cannot be assigned to "${dto.sectionSlug}".`,
        );
      }
    }

    if (dto.listingTypeId) {
      const lt = await this.prisma.uleListingType.findUnique({
        where: { id: dto.listingTypeId },
      });
      if (!lt) {
        throw new NotFoundException('Listing type not found.');
      }
      if (
        dto.sectionSlug !== ULE_SHARED_SECTION_SLUG &&
        lt.sectionSlug !== dto.sectionSlug
      ) {
        throw new BadRequestException(
          `Listing type belongs to section "${lt.sectionSlug}" and cannot be assigned to "${dto.sectionSlug}".`,
        );
      }
    }

    const created = await this.prisma.uleAttributeDefinition.create({
      data: {
        sectionSlug: dto.sectionSlug,
        groupId: dto.groupId ?? null,
        listingTypeId: dto.listingTypeId ?? null,
        categoryId: dto.categoryId ?? null,
        key: dto.key,
        labelAr: dto.labelAr,
        labelEn: dto.labelEn,
        placeholderAr: dto.placeholderAr,
        placeholderEn: dto.placeholderEn,
        helpTextAr: dto.helpTextAr,
        helpTextEn: dto.helpTextEn,
        dataType: dto.dataType,
        unit: dto.unit,
        isShared:
          dto.isShared ?? dto.sectionSlug === ULE_SHARED_SECTION_SLUG,
        isRequired: dto.isRequired ?? false,
        isFilterable: dto.isFilterable ?? false,
        isComparable: dto.isComparable ?? false,
        isSearchable: dto.isSearchable ?? false,
        defaultValueJson: (dto.defaultValueJson ??
          Prisma.JsonNull) as Prisma.InputJsonValue,
        validationRulesJson: (dto.validationRulesJson ??
          {}) as Prisma.InputJsonValue,
        visibilityRulesJson: (dto.visibilityRulesJson ??
          {}) as Prisma.InputJsonValue,
        allowedValuesJson: (dto.allowedValuesJson ??
          []) as Prisma.InputJsonValue,
        sortOrder: dto.sortOrder ?? 0,
        isActive: dto.isActive ?? true,
        createdByAdminId: adminId ?? null,
        updatedByAdminId: adminId ?? null,
      },
      include: { group: true, listingType: true },
    });

    await this.invalidateSectionCache(dto.sectionSlug);
    return created;
  }

  async updateAttributeDefinition(
    id: string,
    dto: UpdateUleAttributeDefinitionDto,
    adminId?: string,
  ) {
    const existing = await this.prisma.uleAttributeDefinition.findUnique({
      where: { id },
    });
    if (!existing) {
      throw new NotFoundException('Attribute definition not found.');
    }

    const updated = await this.prisma.uleAttributeDefinition.update({
      where: { id },
      data: {
        ...(dto.groupId !== undefined ? { groupId: dto.groupId } : {}),
        ...(dto.listingTypeId !== undefined
          ? { listingTypeId: dto.listingTypeId }
          : {}),
        ...(dto.categoryId !== undefined ? { categoryId: dto.categoryId } : {}),
        ...(dto.labelAr !== undefined ? { labelAr: dto.labelAr } : {}),
        ...(dto.labelEn !== undefined ? { labelEn: dto.labelEn } : {}),
        ...(dto.placeholderAr !== undefined
          ? { placeholderAr: dto.placeholderAr }
          : {}),
        ...(dto.placeholderEn !== undefined
          ? { placeholderEn: dto.placeholderEn }
          : {}),
        ...(dto.helpTextAr !== undefined ? { helpTextAr: dto.helpTextAr } : {}),
        ...(dto.helpTextEn !== undefined ? { helpTextEn: dto.helpTextEn } : {}),
        ...(dto.unit !== undefined ? { unit: dto.unit } : {}),
        ...(dto.isRequired !== undefined ? { isRequired: dto.isRequired } : {}),
        ...(dto.isFilterable !== undefined
          ? { isFilterable: dto.isFilterable }
          : {}),
        ...(dto.isComparable !== undefined
          ? { isComparable: dto.isComparable }
          : {}),
        ...(dto.isSearchable !== undefined
          ? { isSearchable: dto.isSearchable }
          : {}),
        ...(dto.defaultValueJson !== undefined
          ? {
              defaultValueJson:
                dto.defaultValueJson === null
                  ? Prisma.JsonNull
                  : (dto.defaultValueJson as Prisma.InputJsonValue),
            }
          : {}),
        ...(dto.validationRulesJson !== undefined
          ? {
              validationRulesJson:
                dto.validationRulesJson as Prisma.InputJsonValue,
            }
          : {}),
        ...(dto.visibilityRulesJson !== undefined
          ? {
              visibilityRulesJson:
                dto.visibilityRulesJson as Prisma.InputJsonValue,
            }
          : {}),
        ...(dto.allowedValuesJson !== undefined
          ? {
              allowedValuesJson: dto.allowedValuesJson as Prisma.InputJsonValue,
            }
          : {}),
        ...(dto.sortOrder !== undefined ? { sortOrder: dto.sortOrder } : {}),
        ...(dto.isActive !== undefined ? { isActive: dto.isActive } : {}),
        version: { increment: 1 },
        updatedByAdminId: adminId ?? existing.updatedByAdminId,
      },
      include: { group: true, listingType: true },
    });

    await this.invalidateSectionCache(existing.sectionSlug);
    return updated;
  }

  async queryAttributeDefinitions(query: QueryUleAttributesDto) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 50;
    const skip = (page - 1) * limit;

    const where: Prisma.UleAttributeDefinitionWhereInput = {};
    if (query.sectionSlug) {
      where.sectionSlug = query.includeShared
        ? { in: [query.sectionSlug, ULE_SHARED_SECTION_SLUG] }
        : query.sectionSlug;
    }
    if (query.groupId) where.groupId = query.groupId;
    if (query.listingTypeId) where.listingTypeId = query.listingTypeId;
    if (query.categoryId) where.categoryId = query.categoryId;
    if (query.dataType) where.dataType = query.dataType;
    if (query.isActive !== undefined) where.isActive = query.isActive;
    if (query.search?.trim()) {
      const term = query.search.trim();
      where.OR = [
        { key: { contains: term, mode: 'insensitive' } },
        { labelAr: { contains: term, mode: 'insensitive' } },
        { labelEn: { contains: term, mode: 'insensitive' } },
      ];
    }

    const [items, total] = await Promise.all([
      this.prisma.uleAttributeDefinition.findMany({
        where,
        include: { group: true, listingType: true },
        orderBy: [{ sortOrder: 'asc' }, { key: 'asc' }],
        skip,
        take: limit,
      }),
      this.prisma.uleAttributeDefinition.count({ where }),
    ]);

    return {
      items,
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    };
  }

  // ---------------------------------------------------------------------------
  // Validation & Persistence (Reuses Listing.attributes + ListingAttribute)
  // ---------------------------------------------------------------------------

  async getEffectiveDefinitionsForSection(
    sectionSlug: string,
    listingTypeId?: string,
    categoryId?: string,
  ) {
    const allForSection = await this.prisma.uleAttributeDefinition.findMany({
      where: {
        isActive: true,
        sectionSlug: { in: [sectionSlug, ULE_SHARED_SECTION_SLUG] },
      },
      include: { group: true },
      orderBy: [{ sortOrder: 'asc' }, { key: 'asc' }],
    });

    // Filter by optional listingTypeId / categoryId scope, and let section-specific override shared
    const byKey = new Map<string, (typeof allForSection)[number]>();
    for (const def of allForSection) {
      if (def.listingTypeId && def.listingTypeId !== listingTypeId) continue;
      if (def.categoryId && def.categoryId !== categoryId) continue;

      const existing = byKey.get(def.key);
      if (!existing || def.sectionSlug === sectionSlug) {
        byKey.set(def.key, def);
      }
    }

    return Array.from(byKey.values());
  }

  async validateListingAttributes(
    dto: ValidateUleAttributesDto,
  ): Promise<UleValidationResult> {
    const definitions = await this.getEffectiveDefinitionsForSection(
      dto.sectionSlug,
      dto.listingTypeId,
      dto.categoryId,
    );
    return this.validator.validateAll(definitions, dto.values);
  }

  async saveListingAttributes(
    listingId: string,
    dto: ValidateUleAttributesDto,
    actorAccountId?: string | null,
    isAdmin = false,
  ) {
    const listing = await this.prisma.listing.findUnique({
      where: { id: listingId },
      select: { id: true, accountId: true, attributes: true, deletedAt: true },
    });
    if (!listing || listing.deletedAt) {
      throw new NotFoundException('Listing not found.');
    }

    // Strict IDOR / Ownership Enforcement: only listing owner or admin may modify attributes
    if (!isAdmin && (!actorAccountId || listing.accountId !== actorAccountId)) {
      throw new BadRequestException(
        'You do not have permission to modify attributes for this listing.',
      );
    }

    const validation = await this.validateListingAttributes(dto);
    if (!validation.valid) {
      throw new BadRequestException({
        message: 'Listing attribute validation failed',
        errors: validation.errors,
      });
    }

    const definitions = await this.getEffectiveDefinitionsForSection(
      dto.sectionSlug,
      dto.listingTypeId,
      dto.categoryId,
    );
    const defByKey = new Map(definitions.map((d) => [d.key, d]));

    const existingAttrs =
      listing.attributes && typeof listing.attributes === 'object'
        ? (listing.attributes as Record<string, unknown>)
        : {};
    const mergedAttributes = {
      ...existingAttrs,
      ...validation.sanitizedValues,
    };

    await this.prisma.$transaction(async (tx) => {
      await tx.listing.update({
        where: { id: listingId },
        data: {
          attributes: mergedAttributes as Prisma.InputJsonValue,
        },
      });

      for (const [key, val] of Object.entries(validation.sanitizedValues)) {
        const def = defByKey.get(key);
        if (!def) continue;

        const mapped = this.mapToListingAttributeColumns(def.dataType, val, def.unit);
        await tx.listingAttribute.upsert({
          where: {
            uq_listing_attr_key: {
              listingId,
              attributeKey: key,
            },
          },
          create: {
            listingId,
            attributeKey: key,
            ...mapped,
          },
          update: mapped,
        });
      }
    });

    await this.redis.del(ULE_CACHE_KEYS.listingDetails(listingId));

    return {
      listingId,
      savedKeys: Object.keys(validation.sanitizedValues),
      attributes: mergedAttributes,
    };
  }

  private mapToListingAttributeColumns(
    dataType: UleAttributeDataType,
    value: unknown,
    defaultUnit?: string | null,
  ) {
    const base = {
      valueText: null as string | null,
      valueNumber: null as number | null,
      valueBoolean: null as boolean | null,
      valueDate: null as Date | null,
      valueArray: [] as string[],
      unit: defaultUnit ?? null,
    };

    switch (dataType) {
      case UleAttributeDataType.NUMBER:
      case UleAttributeDataType.DECIMAL:
        base.valueNumber = typeof value === 'number' ? value : null;
        break;
      case UleAttributeDataType.BOOLEAN:
        base.valueBoolean = typeof value === 'boolean' ? value : null;
        break;
      case UleAttributeDataType.DATE:
        base.valueDate = typeof value === 'string' ? new Date(value) : null;
        break;
      case UleAttributeDataType.MULTI_SELECT:
        base.valueArray = Array.isArray(value) ? value.map(String) : [];
        break;
      case UleAttributeDataType.MEASUREMENT:
        if (value && typeof value === 'object') {
          const m = value as { value?: number; unit?: string };
          base.valueNumber = typeof m.value === 'number' ? m.value : null;
          base.unit = typeof m.unit === 'string' ? m.unit : base.unit;
          base.valueText = `${m.value ?? ''} ${m.unit ?? ''}`.trim();
        }
        break;
      default:
        base.valueText =
          typeof value === 'string' ? value : JSON.stringify(value);
        break;
    }

    return base;
  }

  private async invalidateSectionCache(sectionSlug: string) {
    if (sectionSlug === ULE_SHARED_SECTION_SLUG) {
      await this.redis.delByPattern('ule:attributes:section:*');
      await this.redis.delByPattern('ule:config:section:*');
    } else {
      await this.redis.del(ULE_CACHE_KEYS.sectionAttributes(sectionSlug));
      await this.redis.del(ULE_CACHE_KEYS.sectionConfig(sectionSlug));
    }
  }
}
