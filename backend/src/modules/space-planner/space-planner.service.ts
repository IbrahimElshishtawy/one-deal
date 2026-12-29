import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';
import {
  AddProjectShoppingItemDto,
  CreateMultiStoreQuotesDto,
  CreateSpaceProjectDto,
  CustomizeReadyDesignDto,
  SaveRoomLayoutDto,
  UpdateProjectShoppingItemDto,
  UpdateSpaceProjectDto,
} from './dto/space-planner.dto';

@Injectable()
export class SpacePlannerService {
  constructor(private readonly prisma: PrismaService) {}

  // =========================================================================
  // PROJECTS & ROOMS
  // =========================================================================

  async listProjects(userId: string, page = 1, limit = 20, status?: string) {
    const safePage = Math.max(1, page);
    const safeLimit = Math.min(50, Math.max(1, limit));
    const where: any = {
      userId,
      deletedAt: null,
      ...(status ? { status } : { status: { not: 'ARCHIVED' } }),
    };

    const [items, total] = await Promise.all([
      this.prisma.spaceProject.findMany({
        where,
        include: {
          rooms: { include: { layout: { select: { id: true, version: true, lastSavedAt: true } } } },
          _count: { select: { shoppingItems: true, storeRequests: true } },
        },
        orderBy: { updatedAt: 'desc' },
        skip: (safePage - 1) * safeLimit,
        take: safeLimit,
      }),
      this.prisma.spaceProject.count({ where }),
    ]);

    return {
      items,
      pagination: {
        page: safePage,
        limit: safeLimit,
        total,
        totalPages: Math.ceil(total / safeLimit),
      },
    };
  }

  async createProject(userId: string, dto: CreateSpaceProjectDto) {
    if (dto.budgetMin !== undefined && dto.budgetMax !== undefined && dto.budgetMin > dto.budgetMax) {
      throw new BadRequestException('Minimum budget cannot exceed maximum budget');
    }

    if (dto.idempotencyKey) {
      const existing = await this.prisma.spaceProject.findUnique({
        where: {
          uq_space_project_idempotency: {
            userId,
            idempotencyKey: dto.idempotencyKey,
          },
        },
        include: { rooms: { include: { layout: true } } },
      });
      if (existing) {
        return existing;
      }
    }

    return this.prisma.$transaction(async (tx) => {
      const project = await tx.spaceProject.create({
        data: {
          userId,
          name: dto.name.trim(),
          description: dto.description?.trim() ?? null,
          projectType: dto.projectType ?? 'SINGLE_ROOM',
          roomType: dto.roomType ?? 'LIVING_ROOM',
          coverImageUrl: dto.coverImageUrl ?? null,
          designStyle: dto.designStyle ?? null,
          colorPaletteJson: dto.colorPaletteJson ?? {},
          budgetMin: dto.budgetMin ?? null,
          budgetMax: dto.budgetMax ?? null,
          budgetFlexibility: dto.budgetFlexibility ?? null,
          status: 'DESIGNING',
          completionPercent: 15,
          idempotencyKey: dto.idempotencyKey ?? null,
          rooms: {
            create: {
              name: dto.name.trim(),
              roomType: dto.roomType ?? 'LIVING_ROOM',
              shape: dto.roomShape ?? 'RECTANGLE',
              widthCm: dto.widthCm,
              lengthCm: dto.lengthCm,
              heightCm: dto.heightCm ?? 280,
              displayUnit: dto.displayUnit ?? 'M',
              openingsJson: dto.openingsJson ?? [],
              layout: {
                create: {
                  version: 1,
                  gridSizeCm: 10,
                },
              },
            },
          },
          activities: {
            create: {
              actorUserId: userId,
              eventType: 'PROJECT_CREATED',
              summary: `تم إنشاء مشروع "${dto.name.trim()}"`,
            },
          },
        },
        include: {
          rooms: { include: { layout: { include: { elements: true } } } },
        },
      });
      return project;
    });
  }

  async getProjectById(userId: string, projectId: string) {
    const project = await this.prisma.spaceProject.findFirst({
      where: { id: projectId, deletedAt: null },
      include: {
        rooms: {
          include: {
            layout: {
              include: { elements: { orderBy: { layerOrder: 'asc' } } },
            },
          },
        },
        _count: { select: { shoppingItems: true, storeRequests: true } },
      },
    });
    if (!project) {
      throw new NotFoundException('Space project not found');
    }
    if (project.userId !== userId) {
      throw new ForbiddenException('You do not have access to this project');
    }
    return project;
  }

  async updateProject(userId: string, projectId: string, dto: UpdateSpaceProjectDto) {
    await this.assertProjectOwner(userId, projectId);
    return this.prisma.spaceProject.update({
      where: { id: projectId },
      data: {
        ...(dto.name !== undefined ? { name: dto.name.trim() } : {}),
        ...(dto.description !== undefined ? { description: dto.description?.trim() ?? null } : {}),
        ...(dto.designStyle !== undefined ? { designStyle: dto.designStyle } : {}),
        ...(dto.colorPaletteJson !== undefined ? { colorPaletteJson: dto.colorPaletteJson } : {}),
        ...(dto.budgetMin !== undefined ? { budgetMin: dto.budgetMin } : {}),
        ...(dto.budgetMax !== undefined ? { budgetMax: dto.budgetMax } : {}),
        ...(dto.status !== undefined ? { status: dto.status } : {}),
      },
    });
  }

  async archiveProject(userId: string, projectId: string) {
    await this.assertProjectOwner(userId, projectId);
    return this.prisma.spaceProject.update({
      where: { id: projectId },
      data: { status: 'ARCHIVED' },
    });
  }

  async deleteProject(userId: string, projectId: string) {
    await this.assertProjectOwner(userId, projectId);
    await this.prisma.spaceProject.update({
      where: { id: projectId },
      data: { deletedAt: new Date(), status: 'ARCHIVED' },
    });
    return { deleted: true, id: projectId };
  }

  // =========================================================================
  // 2D ROOM PLANNER LAYOUT (OPTIMISTIC CONCURRENCY)
  // =========================================================================

  async saveRoomLayout(userId: string, roomId: string, dto: SaveRoomLayoutDto) {
    const room = await this.prisma.spaceRoom.findUnique({
      where: { id: roomId },
      include: { project: true, layout: true },
    });
    if (!room || room.project.deletedAt) {
      throw new NotFoundException('Room not found');
    }
    if (room.project.userId !== userId) {
      throw new ForbiddenException('You do not own this room');
    }
    if (!room.layout) {
      throw new NotFoundException('Room layout not initialized');
    }

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.roomLayout.updateMany({
        where: { id: room.layout!.id, version: dto.expectedVersion },
        data: {
          version: { increment: 1 },
          ...(dto.gridSizeCm !== undefined ? { gridSizeCm: dto.gridSizeCm } : {}),
          lastSavedAt: new Date(),
        },
      });

      if (updated.count === 0) {
        throw new ConflictException(
          'Layout version conflict detected; reload the latest layout before saving',
        );
      }

      await tx.roomElement.deleteMany({ where: { layoutId: room.layout!.id } });

      if (dto.elements.length > 0) {
        await tx.roomElement.createMany({
          data: dto.elements.map((el, idx) => ({
            layoutId: room.layout!.id,
            listingId: el.listingId ?? null,
            objectType: el.objectType,
            label: el.label,
            assetRef: el.assetRef ?? null,
            posXCm: el.posXCm,
            posYCm: el.posYCm,
            widthCm: el.widthCm,
            depthCm: el.depthCm,
            heightCm: el.heightCm ?? null,
            rotationDeg: el.rotationDeg ?? 0,
            scaleX: el.scaleX ?? 1,
            scaleY: el.scaleY ?? 1,
            layerOrder: el.layerOrder ?? idx,
            isEstimated: el.isEstimated ?? !el.listingId,
          })),
        });
      }

      await tx.projectActivityEvent.create({
        data: {
          projectId: room.projectId,
          actorUserId: userId,
          eventType: 'LAYOUT_SAVED',
          summary: `تم حفظ مخطط الغرفة (${dto.elements.length} عنصر)`,
        },
      });

      return tx.roomLayout.findUnique({
        where: { id: room.layout!.id },
        include: { elements: { orderBy: { layerOrder: 'asc' } } },
      });
    });
  }

  // =========================================================================
  // READY-MADE DESIGNS (COPY-ON-CUSTOMIZE)
  // =========================================================================

  async customizeReadyDesign(userId: string, dto: CustomizeReadyDesignDto) {
    const look = await this.prisma.lookDesign.findFirst({
      where: { id: dto.lookDesignId, deletedAt: null },
      include: { hotspots: true },
    });
    if (!look) {
      throw new NotFoundException('Ready-made design not found');
    }

    const listingIds = look.hotspots
      .map((h) => h.listingId)
      .filter((id): id is string => Boolean(id));
    const listings = listingIds.length
      ? await this.prisma.listing.findMany({
          where: { id: { in: listingIds }, deletedAt: null },
          select: { id: true, title: true, price: true, accountId: true },
        })
      : [];

    const title = dto.projectName?.trim() || `${look.titleAr} (نسختي)`;

    return this.prisma.$transaction(async (tx) => {
      const project = await tx.spaceProject.create({
        data: {
          userId,
          sourceLookId: look.id,
          name: title,
          description: look.descriptionAr ?? look.descriptionEn ?? null,
          roomType: look.roomSlug?.toUpperCase() ?? 'LIVING_ROOM',
          coverImageUrl: look.imageUrl,
          status: 'DESIGNING',
          completionPercent: 30,
          rooms: {
            create: {
              name: title,
              roomType: look.roomSlug?.toUpperCase() ?? 'LIVING_ROOM',
              shape: 'RECTANGLE',
              widthCm: 450,
              lengthCm: 500,
              heightCm: 280,
              layout: { create: { version: 1, gridSizeCm: 10 } },
            },
          },
          shoppingItems: {
            create: listings.map((l) => ({
              listingId: l.id,
              storeAccountId: l.accountId,
              quantity: 1,
              unitPriceSnapshot: l.price ?? null,
              status: 'PLANNED',
            })),
          },
          activities: {
            create: {
              actorUserId: userId,
              eventType: 'DESIGN_CUSTOMIZED',
              summary: `تم نسخ وتخصيص التصميم الجاهز "${look.titleAr}"`,
            },
          },
        },
        include: {
          rooms: { include: { layout: true } },
          shoppingItems: true,
        },
      });
      return project;
    });
  }

  // =========================================================================
  // SHOPPING LIST, BUDGET & MULTI-STORE GROUPING
  // =========================================================================

  async getShoppingListGroupedByStore(userId: string, projectId: string) {
    const project = await this.assertProjectOwner(userId, projectId);
    const items = await this.prisma.projectShoppingListItem.findMany({
      where: { projectId, status: { not: 'REMOVED' } },
      orderBy: { createdAt: 'asc' },
    });

    const listingIds = items.map((i) => i.listingId);
    const listings = listingIds.length
      ? await this.prisma.listing.findMany({
          where: { id: { in: listingIds }, deletedAt: null },
          select: {
            id: true,
            title: true,
            price: true,
            currency: true,
            accountId: true,
            account: { select: { id: true, displayName: true, logoUrl: true } },
            media: { take: 1, orderBy: { sortOrder: 'asc' }, select: { publicUrl: true } },
          },
        })
      : [];
    const listingMap = new Map(listings.map((l) => [l.id, l]));

    const storeGroups = new Map<string, any>();
    let selectedTotal = 0;
    let purchasedTotal = 0;

    for (const item of items) {
      const live = listingMap.get(item.listingId);
      const isAvailable = Boolean(live);
      const unitPrice = Number(live?.price ?? item.unitPriceSnapshot ?? 0);
      const lineTotal = unitPrice * item.quantity;

      if (item.status === 'PURCHASED') {
        purchasedTotal += lineTotal;
      } else if (isAvailable) {
        selectedTotal += lineTotal;
      }

      const storeId = item.storeAccountId;
      if (!storeGroups.has(storeId)) {
        storeGroups.set(storeId, {
          storeAccountId: storeId,
          storeName: live?.account?.displayName ?? 'متجر',
          storeLogoUrl: live?.account?.logoUrl ?? null,
          subtotal: 0,
          items: [],
        });
      }
      const group = storeGroups.get(storeId);
      if (isAvailable) group.subtotal += lineTotal;
      group.items.push({
        ...item,
        isAvailable,
        effectiveStatus: isAvailable ? item.status : 'UNAVAILABLE',
        currentTitle: live?.title ?? 'منتج غير متاح',
        currentPrice: live?.price ?? null,
        imageUrl: live?.media[0]?.publicUrl ?? null,
        lineTotal,
      });
    }

    const budgetMax = project.budgetMax ? Number(project.budgetMax) : null;
    return {
      projectId,
      budget: {
        min: project.budgetMin ? Number(project.budgetMin) : null,
        max: budgetMax,
        currency: project.budgetCurrency,
        selectedTotal,
        purchasedTotal,
        estimatedRemaining: budgetMax !== null ? budgetMax - selectedTotal - purchasedTotal : null,
        isEstimateOnly: true,
      },
      storeGroups: Array.from(storeGroups.values()),
    };
  }

  async addShoppingItem(
    userId: string,
    projectId: string,
    dto: AddProjectShoppingItemDto,
  ) {
    await this.assertProjectOwner(userId, projectId);
    const listing = await this.prisma.listing.findFirst({
      where: { id: dto.listingId, deletedAt: null },
      select: { id: true, title: true, price: true, accountId: true },
    });
    if (!listing) {
      throw new NotFoundException('Product not found or unavailable');
    }

    const variant = dto.selectedVariant ?? 'default';
    const item = await this.prisma.projectShoppingListItem.upsert({
      where: {
        uq_project_shopping_item: {
          projectId,
          listingId: listing.id,
          selectedVariant: variant,
        },
      },
      update: {
        quantity: { increment: dto.quantity ?? 1 },
        unitPriceSnapshot: listing.price ?? null,
        status: 'PLANNED',
      },
      create: {
        projectId,
        listingId: listing.id,
        storeAccountId: listing.accountId,
        quantity: dto.quantity ?? 1,
        selectedVariant: variant,
        unitPriceSnapshot: listing.price ?? null,
        notes: dto.notes?.trim() ?? null,
      },
    });

    await this.prisma.projectActivityEvent.create({
      data: {
        projectId,
        actorUserId: userId,
        eventType: 'PRODUCT_ADDED',
        summary: `تمت إضافة "${listing.title}" إلى قائمة المشتريات`,
      },
    });

    return item;
  }

  async updateShoppingItem(
    userId: string,
    projectId: string,
    itemId: string,
    dto: UpdateProjectShoppingItemDto,
  ) {
    await this.assertProjectOwner(userId, projectId);
    const item = await this.prisma.projectShoppingListItem.findFirst({
      where: { id: itemId, projectId },
    });
    if (!item) {
      throw new NotFoundException('Shopping list item not found');
    }
    return this.prisma.projectShoppingListItem.update({
      where: { id: itemId },
      data: {
        ...(dto.quantity !== undefined ? { quantity: dto.quantity } : {}),
        ...(dto.status !== undefined ? { status: dto.status } : {}),
        ...(dto.notes !== undefined ? { notes: dto.notes?.trim() ?? null } : {}),
      },
    });
  }

  async addProjectItemsToCart(userId: string, projectId: string, itemIds?: string[]) {
    await this.assertProjectOwner(userId, projectId);
    const items = await this.prisma.projectShoppingListItem.findMany({
      where: {
        projectId,
        status: { notIn: ['REMOVED', 'PURCHASED'] },
        ...(itemIds?.length ? { id: { in: itemIds } } : {}),
      },
    });

    const listings = items.length
      ? await this.prisma.listing.findMany({
          where: { id: { in: items.map((i) => i.listingId) }, deletedAt: null },
          select: { id: true, price: true },
        })
      : [];
    const liveMap = new Map(listings.map((l) => [l.id, l]));

    let addedCount = 0;
    for (const item of items) {
      const live = liveMap.get(item.listingId);
      if (!live) continue;

      await this.prisma.cartItem.upsert({
        where: {
          uq_cart_user_listing_variant: {
            userId,
            listingId: item.listingId,
            variantKey: item.selectedVariant ?? 'default',
          },
        },
        update: { quantity: { increment: item.quantity } },
        create: {
          userId,
          listingId: item.listingId,
          variantKey: item.selectedVariant ?? 'default',
          quantity: item.quantity,
          unitPriceSnapshot: live.price ?? 0,
        },
      });
      await this.prisma.projectShoppingListItem.update({
        where: { id: item.id },
        data: { status: 'IN_CART' },
      });
      addedCount++;
    }

    return { addedCount, skippedCount: items.length - addedCount };
  }

  // =========================================================================
  // MULTI-STORE QUOTATIONS (REUSING EXISTING BuyerRequest)
  // =========================================================================

  async createMultiStoreQuotes(
    userId: string,
    projectId: string,
    dto: CreateMultiStoreQuotesDto,
  ) {
    const project = await this.assertProjectOwner(userId, projectId);
    const items = await this.prisma.projectShoppingListItem.findMany({
      where: { projectId, id: { in: dto.itemIds }, status: { not: 'REMOVED' } },
    });
    if (!items.length) {
      throw new BadRequestException('No valid project items selected for quotation');
    }

    // Group items independently by store so Store A never sees Store B's request
    const byStore = new Map<string, typeof items>();
    for (const item of items) {
      const list = byStore.get(item.storeAccountId) ?? [];
      list.push(item);
      byStore.set(item.storeAccountId, list);
    }

    const createdRequests: any[] = [];
    for (const [storeAccountId, storeItems] of byStore.entries()) {
      const existing = await this.prisma.projectStoreRequest.findUnique({
        where: {
          uq_project_store_req_idem: {
            projectId,
            storeAccountId,
            idempotencyKey: dto.idempotencyKey,
          },
        },
      });
      if (existing) {
        createdRequests.push(existing);
        continue;
      }

      const buyerRequest = await this.prisma.buyerRequest.create({
        data: {
          reference: `SPQ-${Date.now().toString(36).toUpperCase()}-${Math.random().toString(36).slice(2, 6).toUpperCase()}`,
          buyerUserId: userId,
          sectionSlug: 'home-appliances',
          title: `طلب عرض سعر لمشروع: ${project.name}`,
          description: dto.notes?.trim() || `طلب عرض سعر لعدد ${storeItems.length} منتج من مشروع ${project.name}`,
          visibility: 'INVITE_ONLY',
          status: 'PUBLISHED',
          publishedAt: new Date(),
        },
      });

      const link = await this.prisma.projectStoreRequest.create({
        data: {
          projectId,
          storeAccountId,
          buyerRequestId: buyerRequest.id,
          itemIdsJson: storeItems.map((i) => i.id),
          idempotencyKey: dto.idempotencyKey,
        },
      });

      await this.prisma.projectShoppingListItem.updateMany({
        where: { id: { in: storeItems.map((i) => i.id) } },
        data: { status: 'NEEDS_QUOTE' },
      });

      createdRequests.push(link);
    }

    await this.prisma.projectActivityEvent.create({
      data: {
        projectId,
        actorUserId: userId,
        eventType: 'QUOTE_SUBMITTED',
        summary: `تم إرسال طلبات عروض أسعار مستقلة إلى ${createdRequests.length} متجر`,
      },
    });

    return {
      projectId,
      storeRequestsCount: createdRequests.length,
      requests: createdRequests,
    };
  }

  async getProjectActivity(userId: string, projectId: string, limit = 50) {
    await this.assertProjectOwner(userId, projectId);
    return this.prisma.projectActivityEvent.findMany({
      where: { projectId },
      orderBy: { createdAt: 'desc' },
      take: Math.min(100, Math.max(1, limit)),
    });
  }

  private async assertProjectOwner(userId: string, projectId: string) {
    const project = await this.prisma.spaceProject.findFirst({
      where: { id: projectId, deletedAt: null },
    });
    if (!project) {
      throw new NotFoundException('Space project not found');
    }
    if (project.userId !== userId) {
      throw new ForbiddenException('You do not own this project');
    }
    return project;
  }
}
