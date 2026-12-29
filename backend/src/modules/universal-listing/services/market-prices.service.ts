import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../../core/database/prisma.service';
import { RedisService } from '../../../core/redis/redis.service';

export interface MarketPriceItem {
  key: string;
  nameAr: string;
  nameEn: string;
  price: number;
  unitAr: string;
  unitEn: string;
  currency: string;
  changePercent: number;
  trend: 'up' | 'down' | 'stable';
  updatedAt: string;
}

const SETTING_KEY = 'building_materials_market_prices';
const CACHE_KEY = 'market_prices:building-materials:v1';

const DEFAULT_MARKET_PRICES: MarketPriceItem[] = [
  {
    key: 'rebar_steel',
    nameAr: 'حديد تسليح',
    nameEn: 'Rebar Steel',
    price: 38500,
    unitAr: 'ج/طن',
    unitEn: 'EGP/Ton',
    currency: 'EGP',
    changePercent: 1.2,
    trend: 'up',
    updatedAt: new Date().toISOString(),
  },
  {
    key: 'portland_cement',
    nameAr: 'أسمنت بورتلاندي',
    nameEn: 'Portland Cement',
    price: 2950,
    unitAr: 'ج/طن',
    unitEn: 'EGP/Ton',
    currency: 'EGP',
    changePercent: -0.5,
    trend: 'down',
    updatedAt: new Date().toISOString(),
  },
  {
    key: 'red_brick',
    nameAr: 'طوب أحمر طفلي',
    nameEn: 'Red Clay Brick',
    price: 1850,
    unitAr: 'ج/ألف طوبة',
    unitEn: 'EGP/1000',
    currency: 'EGP',
    changePercent: 0,
    trend: 'stable',
    updatedAt: new Date().toISOString(),
  },
  {
    key: 'copper_cables',
    nameAr: 'كابلات نحاس معتمدة',
    nameEn: 'Certified Copper Cables',
    price: 4200,
    unitAr: 'ج/لفة',
    unitEn: 'EGP/Roll',
    currency: 'EGP',
    changePercent: 0.8,
    trend: 'up',
    updatedAt: new Date().toISOString(),
  },
];

@Injectable()
export class MarketPricesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
  ) {}

  async getBuildingMaterialsPrices(): Promise<MarketPriceItem[]> {
    return this.redis.getOrSet(CACHE_KEY, 120, async () => {
      const setting = await this.prisma.platformSetting.findUnique({
        where: { key: SETTING_KEY },
      });
      const raw = setting?.value;
      if (Array.isArray(raw) && raw.length > 0) {
        return raw as unknown as MarketPriceItem[];
      }
      return DEFAULT_MARKET_PRICES;
    });
  }

  /**
   * Updates daily market prices in PlatformSetting, logs AuditLog,
   * invalidates Redis cache, and automatically syncs variable-priced
   * building-materials listings whose `attributes.marketPriceKey` matches.
   */
  async updateBuildingMaterialsPrices(
    items: Array<{
      key: string;
      nameAr: string;
      nameEn: string;
      price: number;
      unitAr: string;
      unitEn: string;
      currency?: string;
      changePercent?: number;
    }>,
    adminId: string,
  ) {
    const nowIso = new Date().toISOString();
    const normalized: MarketPriceItem[] = items.map((item) => {
      const change = Number(item.changePercent ?? 0);
      const trend: 'up' | 'down' | 'stable' =
        change > 0 ? 'up' : change < 0 ? 'down' : 'stable';
      return {
        key: item.key.trim(),
        nameAr: item.nameAr.trim(),
        nameEn: item.nameEn.trim(),
        price: Number(item.price),
        unitAr: item.unitAr.trim(),
        unitEn: item.unitEn.trim(),
        currency: item.currency ?? 'EGP',
        changePercent: change,
        trend,
        updatedAt: nowIso,
      };
    });

    await this.prisma.platformSetting.upsert({
      where: { key: SETTING_KEY },
      create: {
        key: SETTING_KEY,
        value: normalized as unknown as Prisma.InputJsonValue,
        description: 'Daily building materials market prices index',
      },
      update: {
        value: normalized as unknown as Prisma.InputJsonValue,
      },
    });

    // Sync variable-priced listings linked via `attributes.marketPriceKey`
    let syncedListingsCount = 0;
    for (const item of normalized) {
      const linked = await this.prisma.listing.findMany({
        where: {
          deletedAt: null,
          attributes: {
            path: ['marketPriceKey'],
            equals: item.key,
          },
        },
        select: { id: true, attributes: true },
      });

      for (const row of linked) {
        const attrs =
          row.attributes && typeof row.attributes === 'object'
            ? (row.attributes as Record<string, unknown>)
            : {};
        const multiplier =
          typeof attrs.marketPriceMultiplier === 'number' &&
          attrs.marketPriceMultiplier > 0
            ? attrs.marketPriceMultiplier
            : 1;
        const nextPrice = Math.round(item.price * multiplier * 100) / 100;

        await this.prisma.listing.update({
          where: { id: row.id },
          data: { price: nextPrice },
        });
        await this.redis
          .del(`ule:listing:details:${row.id}`)
          .catch(() => undefined);
        syncedListingsCount += 1;
      }
    }

    await this.prisma.auditLog
      .create({
        data: {
          actorType: 'staff',
          actorId: adminId,
          action: 'MARKET_PRICES_UPDATE',
          targetEntity: 'platform_setting',
          targetId: SETTING_KEY,
          diffPayload: {
            itemsCount: normalized.length,
            syncedListingsCount,
          },
        },
      })
      .catch(() => undefined);

    await this.redis.del(CACHE_KEY).catch(() => undefined);

    return {
      items: normalized,
      syncedListingsCount,
      updatedAt: nowIso,
    };
  }
}
