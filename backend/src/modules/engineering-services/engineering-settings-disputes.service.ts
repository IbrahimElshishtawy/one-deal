import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';
import { UpdateEngineeringPreferencesDto } from './dto/engineering-preferences.dto';
import { ENGINEERING_SECTION_SLUG } from './engineering-locations.service';

const ENGINEERING_SLUGS = [
  ENGINEERING_SECTION_SLUG,
  'home-services',
  'engineering-services',
  'services-engineering',
];

@Injectable()
export class EngineeringSettingsDisputesService {
  constructor(private readonly prisma: PrismaService) {}

  async getMyPreferences(userId: string) {
    const existing = await this.prisma.engineeringBuyerPreference.findUnique({
      where: { userId },
    });

    if (existing) return existing;

    return {
      userId,
      sectionSlug: ENGINEERING_SECTION_SLUG,
      preferredSpecialties: [],
      preferredServiceTypes: [],
      searchRadiusKm: 25,
      providerVisibility: { engineers: true, offices: true },
      contactPrefs: { inApp: true, phone: false, whatsapp: false },
      privacyPrefs: { shareLocationOnRequest: true, projectFilesPrivateByDefault: true },
      notificationPrefs: {
        quotes: true,
        negotiations: true,
        appointments: true,
        projectUpdates: true,
        payments: true,
        disputes: true,
      },
    };
  }

  async updateMyPreferences(
    userId: string,
    dto: UpdateEngineeringPreferencesDto,
  ) {
    return this.prisma.engineeringBuyerPreference.upsert({
      where: { userId },
      create: {
        userId,
        sectionSlug: ENGINEERING_SECTION_SLUG,
        preferredSpecialties: dto.preferredSpecialties ?? [],
        preferredServiceTypes: dto.preferredServiceTypes ?? [],
        searchRadiusKm: dto.searchRadiusKm ?? 25,
        providerVisibility: dto.providerVisibility ?? {},
        contactPrefs: dto.contactPrefs ?? {},
        privacyPrefs: dto.privacyPrefs ?? {},
        notificationPrefs: dto.notificationPrefs ?? {},
      },
      update: {
        ...(dto.preferredSpecialties !== undefined
          ? { preferredSpecialties: dto.preferredSpecialties }
          : {}),
        ...(dto.preferredServiceTypes !== undefined
          ? { preferredServiceTypes: dto.preferredServiceTypes }
          : {}),
        ...(dto.searchRadiusKm !== undefined
          ? { searchRadiusKm: dto.searchRadiusKm }
          : {}),
        ...(dto.providerVisibility !== undefined
          ? { providerVisibility: dto.providerVisibility }
          : {}),
        ...(dto.contactPrefs !== undefined
          ? { contactPrefs: dto.contactPrefs }
          : {}),
        ...(dto.privacyPrefs !== undefined
          ? { privacyPrefs: dto.privacyPrefs }
          : {}),
        ...(dto.notificationPrefs !== undefined
          ? { notificationPrefs: dto.notificationPrefs }
          : {}),
      },
    });
  }

  /**
   * Lists disputes strictly owned by the buyer and tied to Engineering Services
   * transactions (reuses existing `TransactionDispute` — zero duplicate dispute system).
   */
  async listBuyerDisputes(userId: string) {
    const disputes = await this.prisma.transactionDispute.findMany({
      where: {
        transaction: {
          buyerUserId: userId,
          sectionSlug: { in: ENGINEERING_SLUGS },
        },
      },
      orderBy: { updatedAt: 'desc' },
      take: 50,
      select: {
        id: true,
        reference: true,
        transactionId: true,
        status: true,
        category: true,
        reason: true,
        resolutionDecision: true,
        resolutionNotes: true,
        createdAt: true,
        updatedAt: true,
      },
    });

    return {
      sectionSlug: ENGINEERING_SECTION_SLUG,
      items: disputes,
    };
  }
}
