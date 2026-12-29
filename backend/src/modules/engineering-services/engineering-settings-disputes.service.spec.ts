import { EngineeringSettingsDisputesService } from './engineering-settings-disputes.service';

describe('EngineeringSettingsDisputesService (Phase 7)', () => {
  const userA = '11111111-1111-4111-8111-111111111111';
  let prisma: any;
  let service: EngineeringSettingsDisputesService;

  beforeEach(() => {
    prisma = {
      engineeringBuyerPreference: {
        findUnique: jest.fn(),
        upsert: jest.fn(),
      },
      transactionDispute: {
        findMany: jest.fn(),
      },
    };
    service = new EngineeringSettingsDisputesService(prisma);
  });

  it('returns default section-isolated preferences when none saved yet', async () => {
    prisma.engineeringBuyerPreference.findUnique.mockResolvedValue(null);
    const prefs = await service.getMyPreferences(userA);
    expect(prefs.sectionSlug).toBe('services');
    expect(prefs.searchRadiusKm).toBe(25);
  });

  it('upserts section preferences strictly for current userId', async () => {
    prisma.engineeringBuyerPreference.upsert.mockResolvedValue({
      userId: userA,
      sectionSlug: 'services',
      searchRadiusKm: 40,
      preferredSpecialties: ['structural', 'mep'],
    });

    const res = await service.updateMyPreferences(userA, {
      searchRadiusKm: 40,
      preferredSpecialties: ['structural', 'mep'],
    });
    expect(res.searchRadiusKm).toBe(40);
    expect(prisma.engineeringBuyerPreference.upsert).toHaveBeenCalledWith(
      expect.objectContaining({ where: { userId: userA } }),
    );
  });

  it('scopes buyer disputes strictly to buyerUserId and engineering sectionSlug', async () => {
    prisma.transactionDispute.findMany.mockResolvedValue([]);
    const res = await service.listBuyerDisputes(userA);
    expect(res.sectionSlug).toBe('services');
    expect(prisma.transactionDispute.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          transaction: expect.objectContaining({
            buyerUserId: userA,
            sectionSlug: expect.objectContaining({ in: expect.arrayContaining(['services']) }),
          }),
        }),
      }),
    );
  });
});
