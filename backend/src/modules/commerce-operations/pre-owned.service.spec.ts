import { InspectionStatus, VerificationBadgeStatus } from '@prisma/client';
import { PreOwnedService } from './pre-owned.service';

describe('PreOwnedService', () => {
  const mockPrisma: any = {
    listing: {
      count: jest.fn(),
      findMany: jest.fn(),
      findFirst: jest.fn(),
    },
    inspectionRecord: {
      create: jest.fn(),
    },
    warrantyRecord: {
      create: jest.fn(),
    },
  };

  let service: PreOwnedService;

  beforeEach(() => {
    jest.clearAllMocks();
    service = new PreOwnedService(mockPrisma);
  });

  it('never emits inspection or warranty badges without real verified proof', () => {
    const now = new Date('2026-12-22T00:00:00Z');
    const proof = service.computeProofFlags(
      [{ status: InspectionStatus.PENDING, inspectedAt: null }],
      [
        {
          verificationStatus: VerificationBadgeStatus.PENDING,
          expiresAt: new Date('2027-12-22T00:00:00Z'),
          providerName: 'Samsung Egypt',
          warrantyType: 'official',
        },
        {
          verificationStatus: VerificationBadgeStatus.VERIFIED,
          expiresAt: new Date('2025-01-01T00:00:00Z'), // expired!
          providerName: 'Old Warranty',
          warrantyType: 'store',
        },
      ],
      now,
    );

    expect(proof.isInspectionVerified).toBe(false);
    expect(proof.isWarrantyVerified).toBe(false);
    expect(proof.warranty).toBeNull();
  });

  it('emits inspection and warranty badges ONLY when PASSED + active VERIFIED warranty exist', () => {
    const now = new Date('2026-12-22T00:00:00Z');
    const inspectedAt = new Date('2026-12-20T10:00:00Z');
    const expiresAt = new Date('2027-12-20T00:00:00Z');

    const proof = service.computeProofFlags(
      [{ status: InspectionStatus.PASSED, inspectedAt }],
      [
        {
          verificationStatus: VerificationBadgeStatus.VERIFIED,
          expiresAt,
          providerName: 'LG Authorized',
          warrantyType: 'official',
        },
      ],
      now,
    );

    expect(proof.isInspectionVerified).toBe(true);
    expect(proof.inspectedAt).toEqual(inspectedAt);
    expect(proof.isWarrantyVerified).toBe(true);
    expect(proof.warranty?.providerName).toBe('LG Authorized');
  });
});
