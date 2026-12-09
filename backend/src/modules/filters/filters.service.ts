import {
  BadRequestException,
  ConflictException,
  Injectable,
  Logger,
  NotFoundException,
  Optional,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { RedisService } from '../../core/redis/redis.service';
import {
  CreateFilterDefinitionDto,
  CreateFilterGroupDto,
  CreateSavedSearchDto,
  PublishFilterConfigDto,
  ReorderFilterDefinitionsDto,
  UpdateFilterDefinitionDto,
  UpdateFilterGroupDto,
} from './dto/filter-admin.dto';
import {
  FILTER_SECURITY_LIMITS,
  getSortOptionsForRootSlug,
  getUniversalFiltersForCategory,
} from './filters.types';

const FILTER_CONFIG_TTL_SECONDS = 300;
const FILTER_CACHE_VERSION_KEY = 'filters:cache:version';

export interface PublishedFilterConfig {
  categoryId: string | null;
  categorySlug: string | null;
  categoryNameAr: string | null;
  categoryNameEn: string | null;
  rootSlug: string | null;
  versionNumber: number;
  publishedAt: string | null;
  universalFilters: ReturnType<typeof getUniversalFiltersForCategory>;
  sortOptions: ReturnType<typeof getSortOptionsForRootSlug>;
  groups: any[];
  definitions: any[];
}

@Injectable()
export class FiltersService {
  private readonly logger = new Logger(FiltersService.name);

  constructor(
    private readonly prisma: PrismaService,
    @Optional() private readonly redis?: RedisService,
  ) {}

  private async getCacheVersion(): Promise<string> {
    try {
      const v = await this.redis?.get<string>(FILTER_CACHE_VERSION_KEY);
      return v || '1';
    } catch {
      return '1';
    }
  }

  async invalidateFilterCache(): Promise<void> {
    try {
      await this.redis?.set(FILTER_CACHE_VERSION_KEY, String(Date.now()), 86400 * 30);
    } catch (err) {
      this.logger.warn(`Failed to invalidate filter cache: ${String(err)}`);
    }
  }

  private async resolveCategory(idOrSlug?: string | null) {
    if (!idOrSlug || !idOrSlug.trim()) return null;
    const raw = idOrSlug.trim();
    const isUuid =
      /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(raw);
    if (isUuid) {
      return this.prisma.category.findUnique({
        where: { id: raw },
        include: {
          parent: {
            include: { parent: true },
          },
        },
      });
    }
    const hyphen = raw.toLowerCase().replace(/_/g, '-');
    const underscore = raw.toLowerCase().replace(/-/g, '_');
    return this.prisma.category.findFirst({
      where: {
        OR: [{ slug: hyphen }, { slug: underscore }, { slug: raw }],
      },
      include: {
        parent: {
          include: { parent: true },
        },
      },
    });
  }

  private getRootSlug(category: any): string | null {
    if (!category) return null;
    if (category.parent?.parent) return category.parent.parent.slug;
    if (category.parent) return category.parent.slug;
    return category.slug;
  }

  /**
   * Public endpoint payload: returns the latest PUBLISHED filter configuration
   * for a category or subcategory (with parent fallback ONLY when the subcategory
   * itself has no dedicated published definitions — never mixing unrelated branches).
   */
  async getPublishedFilterConfig(params: {
    categoryId?: string;
    categorySlug?: string;
    subcategoryId?: string;
    subcategorySlug?: string;
  }): Promise<PublishedFilterConfig> {
    const targetInput =
      params.subcategoryId ||
      params.subcategorySlug ||
      params.categoryId ||
      params.categorySlug ||
      null;

    // Validate category/subcategory pairing if both are provided
    if (
      (params.categoryId || params.categorySlug) &&
      (params.subcategoryId || params.subcategorySlug)
    ) {
      const parentCat = await this.resolveCategory(
        params.categoryId || params.categorySlug,
      );
      const subCat = await this.resolveCategory(
        params.subcategoryId || params.subcategorySlug,
      );
      if (!parentCat || !subCat) {
        throw new BadRequestException('Invalid category or subcategory');
      }
      const belongsToParent =
        subCat.id === parentCat.id ||
        subCat.parentId === parentCat.id ||
        subCat.parent?.parentId === parentCat.id;
      if (!belongsToParent) {
        throw new BadRequestException(
          'Subcategory does not belong to the specified main category',
        );
      }
    }

    const cacheVersion = await this.getCacheVersion();
    const cacheKey = `filters:published:v${cacheVersion}:${targetInput || 'global'}`;
    try {
      const cached = await this.redis?.get<PublishedFilterConfig>(cacheKey);
      if (cached) return cached;
    } catch {
      // Cache miss fallback
    }

    if (!targetInput) {
      const globalConfig: PublishedFilterConfig = {
        categoryId: null,
        categorySlug: null,
        categoryNameAr: 'جميع الأقسام',
        categoryNameEn: 'All Categories',
        rootSlug: null,
        versionNumber: 1,
        publishedAt: null,
        universalFilters: getUniversalFiltersForCategory(null, null),
        sortOptions: getSortOptionsForRootSlug(null),
        groups: [],
        definitions: [],
      };
      return globalConfig;
    }

    const category = await this.resolveCategory(targetInput);
    if (!category) {
      throw new NotFoundException(`Category "${targetInput}" not found`);
    }

    const rootSlug = this.getRootSlug(category);

    // Prefer published snapshot on the exact category; if none, check immediate parent (for deep level-3 commerce nodes)
    let version = await this.prisma.filterConfigurationVersion.findFirst({
      where: { categoryId: category.id, status: 'published' },
      orderBy: { versionNumber: 'desc' },
    });

    let effectiveCategoryId = category.id;
    if (!version && category.parentId) {
      const directDefsCount = await this.prisma.categoryFilterDefinition.count({
        where: { categoryId: category.id, isActive: true, isVisible: true },
      });
      if (directDefsCount === 0) {
        const parentVersion =
          await this.prisma.filterConfigurationVersion.findFirst({
            where: { categoryId: category.parentId, status: 'published' },
            orderBy: { versionNumber: 'desc' },
          });
        if (parentVersion) {
          version = parentVersion;
          effectiveCategoryId = category.parentId;
        }
      }
    }

    let groups: any[] = [];
    let definitions: any[] = [];

    if (version && version.snapshot && typeof version.snapshot === 'object') {
      const snap = version.snapshot as Record<string, any>;
      groups = Array.isArray(snap.groups) ? snap.groups : [];
      definitions = Array.isArray(snap.definitions)
        ? snap.definitions.filter((d: any) => d.isActive !== false && d.isVisible !== false)
        : [];
    } else {
      // Fallback to live active definitions
      groups = await this.prisma.filterGroup.findMany({
        where: { categoryId: effectiveCategoryId, isActive: true },
        orderBy: { sortOrder: 'asc' },
      });
      definitions = await this.prisma.categoryFilterDefinition.findMany({
        where: {
          categoryId: effectiveCategoryId,
          isActive: true,
          isVisible: true,
        },
        orderBy: { sortOrder: 'asc' },
        include: {
          options: { where: { isActive: true }, orderBy: { sortOrder: 'asc' } },
          conditions: { where: { isActive: true } },
        },
      });
    }

    const result: PublishedFilterConfig = {
      categoryId: category.id,
      categorySlug: category.slug,
      categoryNameAr: category.nameAr,
      categoryNameEn: category.nameEn,
      rootSlug,
      versionNumber: version?.versionNumber ?? 0,
      publishedAt: version?.publishedAt
        ? new Date(version.publishedAt).toISOString()
        : null,
      universalFilters: getUniversalFiltersForCategory(rootSlug, category.slug),
      sortOptions: getSortOptionsForRootSlug(rootSlug),
      groups,
      definitions: definitions.map((d) => ({
        ...d,
        minValue: d.minValue !== null && d.minValue !== undefined ? Number(d.minValue) : null,
        maxValue: d.maxValue !== null && d.maxValue !== undefined ? Number(d.maxValue) : null,
        stepValue: d.stepValue !== null && d.stepValue !== undefined ? Number(d.stepValue) : null,
      })),
    };

    try {
      await this.redis?.set(cacheKey, result, FILTER_CONFIG_TTL_SECONDS);
    } catch {
      // non-fatal
    }

    return result;
  }

  /**
   * Synchronizes a listing's JSONB attributes into the indexed normalized
   * listing_attributes table. Missing or null attributes are NOT faked.
   */
  async syncListingAttributes(
    listingId: string,
    attributes: Record<string, unknown> | null | undefined,
    client: Prisma.TransactionClient | PrismaService = this.prisma,
  ): Promise<void> {
    if (!attributes || typeof attributes !== 'object' || Array.isArray(attributes)) {
      return;
    }

    const validKeys: string[] = [];

    for (const [rawKey, rawVal] of Object.entries(attributes)) {
      const key = rawKey.trim().slice(0, 64);
      if (!/^[a-zA-Z0-9_]+$/.test(key)) continue;

      if (rawVal === null || rawVal === undefined || rawVal === '') {
        continue;
      }

      let valueText: string | null = null;
      let valueNumber: Prisma.Decimal | null = null;
      let valueBoolean: boolean | null = null;
      let valueDate: Date | null = null;
      let valueArray: string[] = [];

      if (typeof rawVal === 'boolean') {
        valueBoolean = rawVal;
        valueText = String(rawVal);
      } else if (typeof rawVal === 'number' && Number.isFinite(rawVal)) {
        valueNumber = new Prisma.Decimal(rawVal);
        valueText = String(rawVal);
      } else if (Array.isArray(rawVal)) {
        valueArray = rawVal
          .map((v) => String(v).trim())
          .filter(Boolean)
          .slice(0, FILTER_SECURITY_LIMITS.MAX_IN_VALUES);
        if (valueArray.length === 0) continue;
        valueText = valueArray.join(',').slice(0, 255);
      } else if (typeof rawVal === 'string') {
        const trimmed = rawVal.trim();
        if (!trimmed) continue;
        valueText = trimmed.slice(0, 255);
        if (/^-?\d+(\.\d+)?$/.test(trimmed)) {
          valueNumber = new Prisma.Decimal(trimmed);
        } else if (/^\d{4}-\d{2}-\d{2}(T.*)?$/.test(trimmed)) {
          const parsedDate = new Date(trimmed);
          if (!Number.isNaN(parsedDate.getTime())) {
            valueDate = parsedDate;
          }
        }
      } else {
        continue;
      }

      validKeys.push(key);
      await client.listingAttribute.upsert({
        where: {
          uq_listing_attr_key: {
            listingId,
            attributeKey: key,
          },
        },
        update: {
          valueText,
          valueNumber,
          valueBoolean,
          valueDate,
          valueArray,
        },
        create: {
          listingId,
          attributeKey: key,
          valueText,
          valueNumber,
          valueBoolean,
          valueDate,
          valueArray,
        },
      });
    }

    // Remove stale attributes that were cleared during listing edit
    await client.listingAttribute.deleteMany({
      where: {
        listingId,
        attributeKey: { notIn: validKeys },
      },
    });
  }

  /**
   * Validates listing attributes against the category's published/active filter definitions.
   */
  async validateListingAttributes(
    categoryId: string,
    attributes: Record<string, unknown>,
    saveAsDraft: boolean,
  ): Promise<void> {
    const definitions = await this.prisma.categoryFilterDefinition.findMany({
      where: { categoryId, isActive: true },
      include: { options: { where: { isActive: true } } },
    });

    if (definitions.length === 0) return;

    const errors: string[] = [];

    for (const def of definitions) {
      const val = attributes[def.key];
      const isMissing = val === undefined || val === null || val === '';

      if (def.isRequired && !saveAsDraft && isMissing) {
        errors.push(`Attribute "${def.key}" (${def.labelEn}) is required`);
        continue;
      }

      if (isMissing) continue;

      if (def.dataType === 'number') {
        const num = Number(val);
        if (!Number.isFinite(num)) {
          errors.push(`Attribute "${def.key}" must be a valid number`);
          continue;
        }
        if (def.minValue !== null && num < Number(def.minValue)) {
          errors.push(`Attribute "${def.key}" must be >= ${Number(def.minValue)}`);
        }
        if (def.maxValue !== null && num > Number(def.maxValue)) {
          errors.push(`Attribute "${def.key}" must be <= ${Number(def.maxValue)}`);
        }
      } else if (def.dataType === 'boolean') {
        if (
          typeof val !== 'boolean' &&
          val !== 'true' &&
          val !== 'false'
        ) {
          errors.push(`Attribute "${def.key}" must be a boolean`);
        }
      }
    }

    if (errors.length > 0) {
      throw new BadRequestException({
        message: 'Listing attribute validation failed',
        errors,
      });
    }
  }

  // =========================================================================
  // ADMIN FILTER BUILDER CRUD, PREVIEW, PUBLISH & ROLLBACK
  // =========================================================================

  async getAdminCategoryFilters(categoryId: string) {
    const category = await this.prisma.category.findUnique({
      where: { id: categoryId },
      include: {
        parent: { select: { id: true, slug: true, nameAr: true, nameEn: true } },
      },
    });
    if (!category) {
      throw new NotFoundException('Category not found');
    }

    const [groups, definitions, versions] = await Promise.all([
      this.prisma.filterGroup.findMany({
        where: { categoryId },
        orderBy: { sortOrder: 'asc' },
      }),
      this.prisma.categoryFilterDefinition.findMany({
        where: { categoryId },
        orderBy: { sortOrder: 'asc' },
        include: {
          options: { orderBy: { sortOrder: 'asc' } },
          conditions: { orderBy: { createdAt: 'asc' } },
        },
      }),
      this.prisma.filterConfigurationVersion.findMany({
        where: { categoryId },
        orderBy: { versionNumber: 'desc' },
        take: 20,
        select: {
          id: true,
          versionNumber: true,
          status: true,
          changeSummary: true,
          publishedByAdminId: true,
          publishedAt: true,
          createdAt: true,
        },
      }),
    ]);

    return {
      category,
      groups,
      definitions: definitions.map((d) => ({
        ...d,
        minValue: d.minValue !== null ? Number(d.minValue) : null,
        maxValue: d.maxValue !== null ? Number(d.maxValue) : null,
        stepValue: d.stepValue !== null ? Number(d.stepValue) : null,
      })),
      versions,
    };
  }

  async createFilterGroup(categoryId: string, dto: CreateFilterGroupDto) {
    const category = await this.prisma.category.findUnique({ where: { id: categoryId } });
    if (!category) throw new NotFoundException('Category not found');

    const exists = await this.prisma.filterGroup.findUnique({
      where: { uq_filter_group_cat_key: { categoryId, key: dto.key } },
    });
    if (exists) {
      throw new ConflictException(`Filter group "${dto.key}" already exists in this category`);
    }

    return this.prisma.filterGroup.create({
      data: {
        categoryId,
        key: dto.key,
        labelAr: dto.labelAr,
        labelEn: dto.labelEn,
        descriptionAr: dto.descriptionAr,
        descriptionEn: dto.descriptionEn,
        icon: dto.icon,
        sortOrder: dto.sortOrder ?? 0,
        isCollapsible: dto.isCollapsible ?? true,
        isExpandedByDefault: dto.isExpandedByDefault ?? true,
        isActive: dto.isActive ?? true,
      },
    });
  }

  async updateFilterGroup(groupId: string, dto: UpdateFilterGroupDto) {
    const existing = await this.prisma.filterGroup.findUnique({ where: { id: groupId } });
    if (!existing) throw new NotFoundException('Filter group not found');

    return this.prisma.filterGroup.update({
      where: { id: groupId },
      data: {
        ...(dto.labelAr !== undefined && { labelAr: dto.labelAr }),
        ...(dto.labelEn !== undefined && { labelEn: dto.labelEn }),
        ...(dto.descriptionAr !== undefined && { descriptionAr: dto.descriptionAr }),
        ...(dto.descriptionEn !== undefined && { descriptionEn: dto.descriptionEn }),
        ...(dto.icon !== undefined && { icon: dto.icon }),
        ...(dto.sortOrder !== undefined && { sortOrder: dto.sortOrder }),
        ...(dto.isCollapsible !== undefined && { isCollapsible: dto.isCollapsible }),
        ...(dto.isExpandedByDefault !== undefined && { isExpandedByDefault: dto.isExpandedByDefault }),
        ...(dto.isActive !== undefined && { isActive: dto.isActive }),
      },
    });
  }

  async deleteFilterGroup(groupId: string) {
    const existing = await this.prisma.filterGroup.findUnique({ where: { id: groupId } });
    if (!existing) throw new NotFoundException('Filter group not found');
    await this.prisma.filterGroup.delete({ where: { id: groupId } });
    return { deleted: true, id: groupId };
  }

  async createFilterDefinition(categoryId: string, dto: CreateFilterDefinitionDto) {
    const category = await this.prisma.category.findUnique({ where: { id: categoryId } });
    if (!category) throw new NotFoundException('Category not found');

    const exists = await this.prisma.categoryFilterDefinition.findUnique({
      where: { uq_cat_filter_def_key: { categoryId, key: dto.key } },
    });
    if (exists) {
      throw new ConflictException(`Filter "${dto.key}" already exists in this category`);
    }

    const maxOrder = await this.prisma.categoryFilterDefinition.aggregate({
      where: { categoryId },
      _max: { sortOrder: true },
    });

    const created = await this.prisma.$transaction(async (tx) => {
      const def = await tx.categoryFilterDefinition.create({
        data: {
          categoryId,
          groupId: dto.groupId ?? null,
          key: dto.key,
          labelAr: dto.labelAr,
          labelEn: dto.labelEn,
          descriptionAr: dto.descriptionAr ?? null,
          descriptionEn: dto.descriptionEn ?? null,
          placeholderAr: dto.placeholderAr ?? null,
          placeholderEn: dto.placeholderEn ?? null,
          unitAr: dto.unitAr ?? null,
          unitEn: dto.unitEn ?? null,
          controlType: dto.controlType,
          dataType: dto.dataType,
          allowedOperators: dto.allowedOperators ?? ['eq'],
          defaultOperator: dto.defaultOperator ?? dto.allowedOperators?.[0] ?? 'eq',
          minValue: dto.minValue !== undefined && dto.minValue !== null ? new Prisma.Decimal(dto.minValue) : null,
          maxValue: dto.maxValue !== undefined && dto.maxValue !== null ? new Prisma.Decimal(dto.maxValue) : null,
          stepValue: dto.stepValue !== undefined && dto.stepValue !== null ? new Prisma.Decimal(dto.stepValue) : null,
          defaultValue: dto.defaultValue !== undefined ? (dto.defaultValue as Prisma.InputJsonValue) : Prisma.JsonNull,
          validationRules: (dto.validationRules ?? {}) as Prisma.InputJsonValue,
          uiConfig: (dto.uiConfig ?? {}) as Prisma.InputJsonValue,
          isRequired: dto.isRequired ?? false,
          isMultiSelect: dto.isMultiSelect ?? false,
          isSearchable: dto.isSearchable ?? false,
          isVisible: dto.isVisible ?? true,
          isFilterable: dto.isFilterable ?? true,
          isSortable: dto.isSortable ?? false,
          isActive: dto.isActive ?? true,
          sortOrder: dto.sortOrder ?? (maxOrder._max.sortOrder ?? 0) + 1,
        },
      });

      if (dto.options && dto.options.length > 0) {
        await tx.filterOption.createMany({
          data: dto.options.map((opt, idx) => ({
            filterDefinitionId: def.id,
            value: opt.value,
            labelAr: opt.labelAr,
            labelEn: opt.labelEn,
            parentOptionValue: opt.parentOptionValue ?? null,
            colorHex: opt.colorHex ?? null,
            sortOrder: opt.sortOrder ?? idx + 1,
            isActive: opt.isActive ?? true,
          })),
        });
      }

      if (dto.conditions && dto.conditions.length > 0) {
        await tx.filterCondition.createMany({
          data: dto.conditions.map((c) => ({
            targetFilterId: def.id,
            dependsOnKey: c.dependsOnKey,
            operator: c.operator,
            expectedValue: c.expectedValue as Prisma.InputJsonValue,
            logicGroup: c.logicGroup ?? 'AND',
            action: c.action ?? 'show',
            isActive: c.isActive ?? true,
          })),
        });
      }

      return tx.categoryFilterDefinition.findUnique({
        where: { id: def.id },
        include: {
          options: { orderBy: { sortOrder: 'asc' } },
          conditions: { orderBy: { createdAt: 'asc' } },
        },
      });
    });

    return created;
  }

  async updateFilterDefinition(id: string, dto: UpdateFilterDefinitionDto) {
    const existing = await this.prisma.categoryFilterDefinition.findUnique({ where: { id } });
    if (!existing) throw new NotFoundException('Filter definition not found');

    return this.prisma.$transaction(async (tx) => {
      await tx.categoryFilterDefinition.update({
        where: { id },
        data: {
          ...(dto.groupId !== undefined && { groupId: dto.groupId }),
          ...(dto.labelAr !== undefined && { labelAr: dto.labelAr }),
          ...(dto.labelEn !== undefined && { labelEn: dto.labelEn }),
          ...(dto.descriptionAr !== undefined && { descriptionAr: dto.descriptionAr }),
          ...(dto.descriptionEn !== undefined && { descriptionEn: dto.descriptionEn }),
          ...(dto.placeholderAr !== undefined && { placeholderAr: dto.placeholderAr }),
          ...(dto.placeholderEn !== undefined && { placeholderEn: dto.placeholderEn }),
          ...(dto.unitAr !== undefined && { unitAr: dto.unitAr }),
          ...(dto.unitEn !== undefined && { unitEn: dto.unitEn }),
          ...(dto.controlType !== undefined && { controlType: dto.controlType }),
          ...(dto.dataType !== undefined && { dataType: dto.dataType }),
          ...(dto.allowedOperators !== undefined && { allowedOperators: dto.allowedOperators }),
          ...(dto.defaultOperator !== undefined && { defaultOperator: dto.defaultOperator }),
          ...(dto.minValue !== undefined && {
            minValue: dto.minValue !== null ? new Prisma.Decimal(dto.minValue) : null,
          }),
          ...(dto.maxValue !== undefined && {
            maxValue: dto.maxValue !== null ? new Prisma.Decimal(dto.maxValue) : null,
          }),
          ...(dto.stepValue !== undefined && {
            stepValue: dto.stepValue !== null ? new Prisma.Decimal(dto.stepValue) : null,
          }),
          ...(dto.defaultValue !== undefined && {
            defaultValue: dto.defaultValue as Prisma.InputJsonValue,
          }),
          ...(dto.validationRules !== undefined && {
            validationRules: dto.validationRules as Prisma.InputJsonValue,
          }),
          ...(dto.uiConfig !== undefined && {
            uiConfig: dto.uiConfig as Prisma.InputJsonValue,
          }),
          ...(dto.isRequired !== undefined && { isRequired: dto.isRequired }),
          ...(dto.isMultiSelect !== undefined && { isMultiSelect: dto.isMultiSelect }),
          ...(dto.isSearchable !== undefined && { isSearchable: dto.isSearchable }),
          ...(dto.isVisible !== undefined && { isVisible: dto.isVisible }),
          ...(dto.isFilterable !== undefined && { isFilterable: dto.isFilterable }),
          ...(dto.isSortable !== undefined && { isSortable: dto.isSortable }),
          ...(dto.isActive !== undefined && { isActive: dto.isActive }),
          ...(dto.sortOrder !== undefined && { sortOrder: dto.sortOrder }),
        },
      });

      if (dto.options !== undefined) {
        await tx.filterOption.deleteMany({ where: { filterDefinitionId: id } });
        if (dto.options.length > 0) {
          await tx.filterOption.createMany({
            data: dto.options.map((opt, idx) => ({
              filterDefinitionId: id,
              value: opt.value,
              labelAr: opt.labelAr,
              labelEn: opt.labelEn,
              parentOptionValue: opt.parentOptionValue ?? null,
              colorHex: opt.colorHex ?? null,
              sortOrder: opt.sortOrder ?? idx + 1,
              isActive: opt.isActive ?? true,
            })),
          });
        }
      }

      if (dto.conditions !== undefined) {
        await tx.filterCondition.deleteMany({ where: { targetFilterId: id } });
        if (dto.conditions.length > 0) {
          await tx.filterCondition.createMany({
            data: dto.conditions.map((c) => ({
              targetFilterId: id,
              dependsOnKey: c.dependsOnKey,
              operator: c.operator,
              expectedValue: c.expectedValue as Prisma.InputJsonValue,
              logicGroup: c.logicGroup ?? 'AND',
              action: c.action ?? 'show',
              isActive: c.isActive ?? true,
            })),
          });
        }
      }

      return tx.categoryFilterDefinition.findUnique({
        where: { id },
        include: {
          options: { orderBy: { sortOrder: 'asc' } },
          conditions: { orderBy: { createdAt: 'asc' } },
        },
      });
    });
  }

  async deleteFilterDefinition(id: string) {
    const existing = await this.prisma.categoryFilterDefinition.findUnique({ where: { id } });
    if (!existing) throw new NotFoundException('Filter definition not found');
    await this.prisma.categoryFilterDefinition.delete({ where: { id } });
    return { deleted: true, id };
  }

  async reorderFilterDefinitions(
    categoryId: string,
    dto: ReorderFilterDefinitionsDto,
  ) {
    await this.prisma.$transaction(
      dto.items.map((item) =>
        this.prisma.categoryFilterDefinition.updateMany({
          where: { id: item.id, categoryId },
          data: {
            sortOrder: item.sortOrder,
            ...(item.groupId !== undefined && { groupId: item.groupId }),
          },
        }),
      ),
    );
    return { reordered: dto.items.length };
  }

  async previewFilterConfig(categoryId: string): Promise<PublishedFilterConfig> {
    const category = await this.resolveCategory(categoryId);
    if (!category) throw new NotFoundException('Category not found');

    const rootSlug = this.getRootSlug(category);
    const [groups, definitions] = await Promise.all([
      this.prisma.filterGroup.findMany({
        where: { categoryId: category.id, isActive: true },
        orderBy: { sortOrder: 'asc' },
      }),
      this.prisma.categoryFilterDefinition.findMany({
        where: { categoryId: category.id, isActive: true, isVisible: true },
        orderBy: { sortOrder: 'asc' },
        include: {
          options: { where: { isActive: true }, orderBy: { sortOrder: 'asc' } },
          conditions: { where: { isActive: true } },
        },
      }),
    ]);

    return {
      categoryId: category.id,
      categorySlug: category.slug,
      categoryNameAr: category.nameAr,
      categoryNameEn: category.nameEn,
      rootSlug,
      versionNumber: 0,
      publishedAt: null,
      universalFilters: getUniversalFiltersForCategory(rootSlug, category.slug),
      sortOptions: getSortOptionsForRootSlug(rootSlug),
      groups,
      definitions: definitions.map((d) => ({
        ...d,
        minValue: d.minValue !== null ? Number(d.minValue) : null,
        maxValue: d.maxValue !== null ? Number(d.maxValue) : null,
        stepValue: d.stepValue !== null ? Number(d.stepValue) : null,
      })),
    };
  }

  async publishFilterConfig(
    categoryId: string,
    adminId: string | undefined,
    dto: PublishFilterConfigDto,
  ) {
    const category = await this.prisma.category.findUnique({ where: { id: categoryId } });
    if (!category) throw new NotFoundException('Category not found');

    const [groups, definitions, latestVersion] = await Promise.all([
      this.prisma.filterGroup.findMany({
        where: { categoryId, isActive: true },
        orderBy: { sortOrder: 'asc' },
      }),
      this.prisma.categoryFilterDefinition.findMany({
        where: { categoryId, isActive: true },
        orderBy: { sortOrder: 'asc' },
        include: {
          options: { where: { isActive: true }, orderBy: { sortOrder: 'asc' } },
          conditions: { where: { isActive: true } },
        },
      }),
      this.prisma.filterConfigurationVersion.findFirst({
        where: { categoryId },
        orderBy: { versionNumber: 'desc' },
      }),
    ]);

    const nextVersion = (latestVersion?.versionNumber ?? 0) + 1;

    const published = await this.prisma.$transaction(async (tx) => {
      await tx.filterConfigurationVersion.updateMany({
        where: { categoryId, status: 'published' },
        data: { status: 'archived' },
      });

      return tx.filterConfigurationVersion.create({
        data: {
          categoryId,
          versionNumber: nextVersion,
          status: 'published',
          changeSummary: dto.changeSummary || `Published version ${nextVersion}`,
          publishedByAdminId: adminId ?? null,
          publishedAt: new Date(),
          snapshot: {
            categoryId: category.id,
            categorySlug: category.slug,
            groups,
            definitions,
          } as unknown as Prisma.InputJsonValue,
        },
      });
    });

    await this.invalidateFilterCache();
    return published;
  }

  async listVersions(categoryId: string) {
    return this.prisma.filterConfigurationVersion.findMany({
      where: { categoryId },
      orderBy: { versionNumber: 'desc' },
      take: 30,
    });
  }

  async rollbackFilterConfig(
    categoryId: string,
    versionNumber: number,
    adminId: string | undefined,
  ) {
    const target = await this.prisma.filterConfigurationVersion.findUnique({
      where: {
        uq_filter_config_cat_ver: { categoryId, versionNumber },
      },
    });
    if (!target) {
      throw new NotFoundException(`Version ${versionNumber} not found for category`);
    }

    const latest = await this.prisma.filterConfigurationVersion.findFirst({
      where: { categoryId },
      orderBy: { versionNumber: 'desc' },
    });
    const nextVersion = (latest?.versionNumber ?? 0) + 1;

    const rolledBack = await this.prisma.$transaction(async (tx) => {
      await tx.filterConfigurationVersion.updateMany({
        where: { categoryId, status: 'published' },
        data: { status: 'archived' },
      });

      return tx.filterConfigurationVersion.create({
        data: {
          categoryId,
          versionNumber: nextVersion,
          status: 'published',
          changeSummary: `Rolled back to version ${versionNumber}`,
          publishedByAdminId: adminId ?? null,
          publishedAt: new Date(),
          snapshot: target.snapshot as Prisma.InputJsonValue,
        },
      });
    });

    await this.invalidateFilterCache();
    return rolledBack;
  }

  // =========================================================================
  // SAVED SEARCHES (Authenticated Users)
  // =========================================================================

  async listSavedSearches(userId: string) {
    return this.prisma.savedSearch.findMany({
      where: { userId },
      orderBy: { updatedAt: 'desc' },
      take: 50,
      include: {
        category: { select: { id: true, slug: true, nameAr: true, nameEn: true } },
        subcategory: { select: { id: true, slug: true, nameAr: true, nameEn: true } },
      },
    });
  }

  async createSavedSearch(userId: string, dto: CreateSavedSearchDto) {
    return this.prisma.savedSearch.create({
      data: {
        userId,
        name: dto.name.trim(),
        categoryId: dto.categoryId ?? null,
        subcategoryId: dto.subcategoryId ?? null,
        queryText: dto.queryText?.trim() || null,
        filters: (dto.filters ?? {}) as Prisma.InputJsonValue,
        sortBy: dto.sortBy ?? 'newest',
        notifyEnabled: dto.notifyEnabled ?? false,
      },
    });
  }

  async deleteSavedSearch(userId: string, id: string) {
    const existing = await this.prisma.savedSearch.findFirst({
      where: { id, userId },
    });
    if (!existing) {
      throw new NotFoundException('Saved search not found');
    }
    await this.prisma.savedSearch.delete({ where: { id } });
    return { deleted: true, id };
  }
}
