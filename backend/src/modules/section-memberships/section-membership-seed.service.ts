import { Injectable, Logger, OnModuleInit } from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';
import {
  SECTION_PERMISSIONS_CATALOG,
  SEED_SECTIONS,
} from './membership-catalog.config';

@Injectable()
export class SectionMembershipSeedService implements OnModuleInit {
  private readonly logger = new Logger(SectionMembershipSeedService.name);

  constructor(private readonly prisma: PrismaService) {}

  async onModuleInit(): Promise<void> {
    if (process.env.NODE_ENV === 'test') {
      return;
    }
    try {
      await this.seedCatalog();
    } catch (err) {
      this.logger.warn(
        `Skipped section membership catalog seed on startup: ${(err as Error).message}`,
      );
    }
  }

  async seedCatalog(): Promise<void> {
    const permissionIdByCode = new Map<string, string>();
    for (const perm of SECTION_PERMISSIONS_CATALOG) {
      const record = await this.prisma.sectionPermission.upsert({
        where: { code: perm.code },
        update: {
          nameEn: perm.nameEn,
          nameAr: perm.nameAr,
          description: perm.description,
        },
        create: {
          code: perm.code,
          nameEn: perm.nameEn,
          nameAr: perm.nameAr,
          description: perm.description,
        },
      });
      permissionIdByCode.set(perm.code, record.id);
    }

    for (const sec of SEED_SECTIONS) {
      const section = await this.prisma.section.upsert({
        where: { slug: sec.slug },
        update: {
          nameAr: sec.nameAr,
          nameEn: sec.nameEn,
          descriptionAr: sec.descriptionAr,
          descriptionEn: sec.descriptionEn,
          joinCtaAr: sec.joinCtaAr,
          joinCtaEn: sec.joinCtaEn,
          sortOrder: sec.sortOrder,
        },
        create: {
          slug: sec.slug,
          nameAr: sec.nameAr,
          nameEn: sec.nameEn,
          descriptionAr: sec.descriptionAr,
          descriptionEn: sec.descriptionEn,
          joinCtaAr: sec.joinCtaAr,
          joinCtaEn: sec.joinCtaEn,
          sortOrder: sec.sortOrder,
          isActive: true,
          onboardingEnabled: true,
          resubmissionCooldownHrs: 24,
          maxResubmissions: 5,
        },
      });

      for (let i = 0; i < sec.activities.length; i++) {
        const act = sec.activities[i];
        const activity = await this.prisma.businessActivityType.upsert({
          where: {
            uq_section_activity_slug: {
              sectionId: section.id,
              slug: act.slug,
            },
          },
          update: {
            nameAr: act.nameAr,
            nameEn: act.nameEn,
            descriptionAr: act.descriptionAr,
            descriptionEn: act.descriptionEn,
            sortOrder: i + 1,
            configuration: act.configuration as any,
          },
          create: {
            sectionId: section.id,
            slug: act.slug,
            nameAr: act.nameAr,
            nameEn: act.nameEn,
            descriptionAr: act.descriptionAr,
            descriptionEn: act.descriptionEn,
            isActive: true,
            sortOrder: i + 1,
            configuration: act.configuration as any,
          },
        });

        for (const permCode of act.permissions) {
          const permId = permissionIdByCode.get(permCode);
          if (!permId) continue;
          await this.prisma.activityPermission.upsert({
            where: {
              uq_activity_permission: {
                activityTypeId: activity.id,
                permissionId: permId,
              },
            },
            update: {},
            create: {
              activityTypeId: activity.id,
              permissionId: permId,
            },
          });
        }
      }
    }

    this.logger.log(
      `Seeded ${SEED_SECTIONS.length} sections, ${SECTION_PERMISSIONS_CATALOG.length} permissions, and all business activity types.`,
    );
  }
}
