import { MarketPricesService } from './market-prices.service';

describe('MarketPricesService', () => {
  const createMocks = () => {
    const store = new Map<string, unknown>();
    const prisma = {
      platformSetting: {
        findUnique: jest.fn(async ({ where }: { where: { key: string } }) => {
          const value = store.get(where.key);
          return value !== undefined ? { key: where.key, value } : null;
        }),
        upsert: jest.fn(
          async ({
            where,
            create,
            update,
          }: {
            where: { key: string };
            create: { value: unknown };
            update: { value: unknown };
          }) => {
            const val = store.has(where.key) ? update.value : create.value;
            store.set(where.key, val);
            return { key: where.key, value: val };
          },
        ),
      },
      listing: {
        findMany: jest.fn(async () => []),
        update: jest.fn(),
      },
      auditLog: {
        create: jest.fn(async () => ({})),
      },
    };
    const redis = {
      getOrSet: jest.fn(async (_key: string, _ttl: number, fn: () => unknown) =>
        fn(),
      ),
      del: jest.fn(async () => 1),
    };
    const service = new MarketPricesService(prisma as never, redis as never);
    return { service, prisma, redis, store };
  };

  it('records a price history snapshot ONLY when prices actually change', async () => {
    const { service } = createMocks();

    const baseItems = [
      {
        key: 'rebar_steel',
        nameAr: 'حديد تسليح',
        nameEn: 'Rebar Steel',
        price: 38500,
        unitAr: 'ج/طن',
        unitEn: 'EGP/Ton',
        changePercent: 0,
      },
    ];

    // 1st update: initial write -> records 1st snapshot
    await service.updateBuildingMaterialsPrices(baseItems, 'admin-1');
    const hist1 = await service.getBuildingMaterialsPriceHistory('rebar_steel');
    expect(hist1).toHaveLength(1);
    expect(hist1[0].items[0].price).toBe(38500);

    // 2nd update with SAME price -> must NOT append duplicate snapshot
    await service.updateBuildingMaterialsPrices(baseItems, 'admin-1');
    const hist2 = await service.getBuildingMaterialsPriceHistory('rebar_steel');
    expect(hist2).toHaveLength(1);

    // 3rd update with NEW price -> must append 2nd snapshot
    await service.updateBuildingMaterialsPrices(
      [{ ...baseItems[0], price: 39200, changePercent: 1.8 }],
      'admin-1',
    );
    const hist3 = await service.getBuildingMaterialsPriceHistory('rebar_steel');
    expect(hist3).toHaveLength(2);
    expect(hist3[0].items[0].price).toBe(39200);
    expect(hist3[1].items[0].price).toBe(38500);
  });
});
