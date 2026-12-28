import { ForbiddenException, Injectable } from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';

export const AUTOMOTIVE_ACTIVITY_SLUGS = {
  CAR_SELLER: 'car_seller',
  CAR_SHOWROOM: 'car_showroom',
  MAINTENANCE_CENTER: 'maintenance_center',
  MOBILE_MAINTENANCE: 'mobile_maintenance',
  INSPECTION_CENTER: 'inspection_center',
  SPARE_PARTS_PROVIDER: 'spare_parts_provider',
} as const;

export type AutomotiveActivitySlug =
  (typeof AUTOMOTIVE_ACTIVITY_SLUGS)[keyof typeof AUTOMOTIVE_ACTIVITY_SLUGS];

export interface DrawerItemDto {
  id: string;
  labelAr: string;
  labelEn: string;
  iconKey: string;
  route: string;
  badgeCount?: number;
  requiredActivities?: string[];
}

export interface DrawerGroupDto {
  id: string;
  titleAr: string;
  titleEn: string;
  items: DrawerItemDto[];
}

@Injectable()
export class AutomotiveWorkspaceService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Resolves all approved Cars & Maintenance business activities for the user
   * from SectionMembership + BusinessActivityType + ActivityPermission.
   */
  async getUserAutomotiveActivities(userId: string) {
    const memberships = await this.prisma.sectionMembership.findMany({
      where: {
        userId,
        status: 'APPROVED',
        section: { slug: { in: ['cars', 'cars_maintenance', 'automotive'] } },
      },
      include: {
        activityType: {
          include: {
            activityPermissions: {
              include: { permission: true },
            },
          },
        },
        account: {
          select: { id: true, displayName: true, accountType: true },
        },
      },
    });

    const activeActivities = memberships.map((m) => ({
      membershipId: m.id,
      slug: m.activityType.slug,
      nameAr: m.activityType.nameAr,
      nameEn: m.activityType.nameEn,
      accountId: m.accountId,
      accountName: m.account?.displayName ?? null,
      verificationLevel: m.verificationLevel,
    }));

    const permissions = Array.from(
      new Set(
        memberships.flatMap((m) =>
          m.activityType.activityPermissions.map((ap) => ap.permission.code),
        ),
      ),
    );

    const activitySlugs = Array.from(new Set(activeActivities.map((a) => a.slug)));

    return {
      isSeller: activeActivities.length > 0,
      activitySlugs,
      activeActivities,
      permissions,
    };
  }

  /**
   * Backend enforcement guard: verifies the user has at least one of the required
   * automotive business activities approved in DB.
   */
  async assertUserHasActivity(userId: string, allowedSlugs: string[]) {
    const ctx = await this.getUserAutomotiveActivities(userId);
    const hasMatch = ctx.activitySlugs.some((slug) => allowedSlugs.includes(slug));
    if (!hasMatch) {
      throw new ForbiddenException(
        `Required automotive business activity (${allowedSlugs.join(' | ')}) is not active for this account`,
      );
    }
    return ctx;
  }

  /**
   * Returns the dynamic Buyer Drawer and Seller Drawer for Cars & Maintenance.
   * Seller Drawer groups and items are strictly filtered by active activities & permissions.
   */
  async getWorkspaceDrawerConfig(userId: string) {
    const [activityCtx, garageCount, pendingQuotesCount, activeWorkOrdersCount] =
      await Promise.all([
        this.getUserAutomotiveActivities(userId).catch(() => ({
          isSeller: false,
          activitySlugs: [] as string[],
          activeActivities: [],
          permissions: [] as string[],
        })),
        this.prisma.garageVehicle
          .count({ where: { ownerUserId: userId, isArchived: false } })
          .catch(() => 0),
        this.prisma.maintenanceQuotation
          .count({
            where: {
              request: { buyerUserId: userId },
              status: { in: ['SENT', 'COUNTER_OFFERED'] },
            },
          })
          .catch(() => 0),
        this.prisma.repairWorkOrder
          .count({
            where: {
              buyerUserId: userId,
              status: { in: ['AWAITING_APPROVAL', 'CHANGE_ORDER_PENDING'] },
            },
          })
          .catch(() => 0),
      ]);

    const buyerDrawer: DrawerGroupDto[] = [
      {
        id: 'buyer_account_activity',
        titleAr: 'حسابي ونشاطي',
        titleEn: 'My Account & Activity',
        items: [
          {
            id: 'cars_b_favorites',
            labelAr: 'السيارات والخدمات المفضلة',
            labelEn: 'Favorite Cars & Services',
            iconKey: 'favorite',
            route: '/sections/cars/favorites',
          },
          {
            id: 'cars_b_compare',
            labelAr: 'مقارنة السيارات',
            labelEn: 'Compare Cars',
            iconKey: 'compare_arrows',
            route: '/compare?section=cars',
          },
          {
            id: 'cars_b_search_history',
            labelAr: 'سجل البحث والمشاهدة',
            labelEn: 'Search & Viewing History',
            iconKey: 'history',
            route: '/search?section=cars&tab=history',
          },
          {
            id: 'cars_b_conversations',
            labelAr: 'المحادثات',
            labelEn: 'Conversations',
            iconKey: 'chat_bubble',
            route: '/conversations?category=cars',
          },
        ],
      },
      {
        id: 'buyer_cars',
        titleAr: 'السيارات',
        titleEn: 'Cars',
        items: [
          {
            id: 'cars_b_inquiries',
            labelAr: 'استفسارات السيارات',
            labelEn: 'Car Inquiries',
            iconKey: 'question_answer',
            route: '/transactions?section=cars&type=inquiries',
          },
          {
            id: 'cars_b_inspections',
            labelAr: 'تقارير الفحص',
            labelEn: 'Inspection Reports',
            iconKey: 'fact_check',
            route: '/cars/garage?tab=inspections',
          },
          {
            id: 'cars_b_viewings',
            labelAr: 'سجل المعاينات',
            labelEn: 'Viewings History',
            iconKey: 'event_note',
            route: '/viewings?section=cars',
          },
          {
            id: 'cars_b_documents',
            labelAr: 'مستندات السيارات',
            labelEn: 'Vehicle Documents',
            iconKey: 'folder_shared',
            route: '/cars/garage?tab=documents',
          },
        ],
      },
      {
        id: 'buyer_maintenance',
        titleAr: 'الصيانة',
        titleEn: 'Maintenance',
        items: [
          {
            id: 'cars_b_my_garage',
            labelAr: 'ملف سياراتي (My Garage)',
            labelEn: 'My Garage',
            iconKey: 'garage',
            route: '/cars/garage',
            badgeCount: garageCount,
          },
          {
            id: 'cars_b_quotations',
            labelAr: 'تقديرات وفواتير الصيانة',
            labelEn: 'Maintenance Quotations & Invoices',
            iconKey: 'request_quote',
            route: '/cars/maintenance-requests',
            badgeCount: pendingQuotesCount,
          },
          {
            id: 'cars_b_work_orders',
            labelAr: 'موافقات الإصلاح وسجل الصيانة',
            labelEn: 'Repair Approvals & Service Log',
            iconKey: 'build_circle',
            route: '/cars/work-orders',
            badgeCount: activeWorkOrdersCount,
          },
          {
            id: 'cars_b_warranty',
            labelAr: 'الضمان وسجل الإصلاحات',
            labelEn: 'Warranty & Repair History',
            iconKey: 'verified_user',
            route: '/cars/garage?tab=warranty',
          },
        ],
      },
      {
        id: 'buyer_settings',
        titleAr: 'الإعدادات والخدمات',
        titleEn: 'Settings & Services',
        items: [
          {
            id: 'cars_b_notifications',
            labelAr: 'إعدادات التنبيهات',
            labelEn: 'Notification Settings',
            iconKey: 'notifications',
            route: '/notifications/settings?section=cars',
          },
          {
            id: 'cars_b_payments',
            labelAr: 'المدفوعات والفواتير',
            labelEn: 'Payments & Invoices',
            iconKey: 'receipt_long',
            route: '/transactions?section=cars&tab=payments',
          },
          {
            id: 'cars_b_support',
            labelAr: 'الدعم والمساعدة',
            labelEn: 'Help & Support',
            iconKey: 'support_agent',
            route: '/support?section=cars',
          },
          {
            id: 'cars_b_section_settings',
            labelAr: 'إعدادات القسم',
            labelEn: 'Section Settings',
            iconKey: 'tune',
            route: '/settings?section=cars',
          },
        ],
      },
    ];

    const hasCarActivity = activityCtx.activitySlugs.some((s) =>
      [AUTOMOTIVE_ACTIVITY_SLUGS.CAR_SELLER, AUTOMOTIVE_ACTIVITY_SLUGS.CAR_SHOWROOM].includes(
        s as any,
      ),
    );
    const hasMaintenanceActivity = activityCtx.activitySlugs.some((s) =>
      [
        AUTOMOTIVE_ACTIVITY_SLUGS.MAINTENANCE_CENTER,
        AUTOMOTIVE_ACTIVITY_SLUGS.MOBILE_MAINTENANCE,
        AUTOMOTIVE_ACTIVITY_SLUGS.INSPECTION_CENTER,
        AUTOMOTIVE_ACTIVITY_SLUGS.SPARE_PARTS_PROVIDER,
      ].includes(s as any),
    );

    const sellerDrawer: DrawerGroupDto[] = [];

    if (activityCtx.isSeller) {
      sellerDrawer.push({
        id: 'seller_business',
        titleAr: 'إدارة النشاط',
        titleEn: 'Business Management',
        items: [
          {
            id: 'cars_s_profile',
            labelAr: 'بيانات النشاط التجاري',
            labelEn: 'Business Profile',
            iconKey: 'storefront',
            route: '/seller-settings?section=cars&tab=profile',
          },
          {
            id: 'cars_s_branches',
            labelAr: 'الفروع والمواقع',
            labelEn: 'Branches & Locations',
            iconKey: 'location_on',
            route: '/seller-settings?section=cars&tab=branches',
          },
          {
            id: 'cars_s_staff',
            labelAr: 'الموظفون والفنيون',
            labelEn: 'Staff & Technicians',
            iconKey: 'groups',
            route: '/seller-settings?section=cars&tab=staff',
          },
          {
            id: 'cars_s_permissions',
            labelAr: 'الصلاحيات',
            labelEn: 'Permissions',
            iconKey: 'admin_panel_settings',
            route: '/seller-settings?section=cars&tab=permissions',
          },
          {
            id: 'cars_s_hours',
            labelAr: 'ساعات العمل والتوفر',
            labelEn: 'Working Hours & Availability',
            iconKey: 'schedule',
            route: '/seller-settings?section=cars&tab=hours',
          },
        ],
      });

      if (hasCarActivity) {
        sellerDrawer.push({
          id: 'seller_cars',
          titleAr: 'إدارة السيارات',
          titleEn: 'Cars Management',
          items: [
            {
              id: 'cars_s_archive',
              labelAr: 'أرشيف السيارات',
              labelEn: 'Cars Archive',
              iconKey: 'inventory_2',
              route: '/seller-center?section=cars&tab=archive',
            },
            {
              id: 'cars_s_pricing',
              labelAr: 'إدارة الأسعار والعروض',
              labelEn: 'Pricing & Offers',
              iconKey: 'local_offer',
              route: '/seller-center?section=cars&tab=offers',
            },
            {
              id: 'cars_s_docs',
              labelAr: 'مستندات السيارات',
              labelEn: 'Vehicle Documents',
              iconKey: 'description',
              route: '/seller-center?section=cars&tab=documents',
            },
            {
              id: 'cars_s_performance',
              labelAr: 'أداء الإعلانات',
              labelEn: 'Listing Performance',
              iconKey: 'insights',
              route: '/seller-center?section=cars&tab=analytics',
            },
          ],
        });
      }

      if (hasMaintenanceActivity) {
        sellerDrawer.push({
          id: 'seller_maintenance',
          titleAr: 'إدارة الصيانة',
          titleEn: 'Maintenance Management',
          items: [
            {
              id: 'cars_s_specialties',
              labelAr: 'تخصصات وخدمات الصيانة',
              labelEn: 'Maintenance Specialties & Services',
              iconKey: 'handyman',
              route: '/seller-center?section=cars&tab=services',
            },
            {
              id: 'cars_s_technicians',
              labelAr: 'إدارة الفنيين',
              labelEn: 'Technicians Management',
              iconKey: 'engineering',
              route: '/seller-settings?section=cars&tab=technicians',
            },
            {
              id: 'cars_s_parts',
              labelAr: 'قطع الغيار المستخدمة',
              labelEn: 'Spare Parts Used',
              iconKey: 'settings_suggest',
              route: '/cars/provider/work-orders?tab=parts',
            },
            {
              id: 'cars_s_quotes',
              labelAr: 'التسعير والفواتير',
              labelEn: 'Quotations & Invoices',
              iconKey: 'request_quote',
              route: '/cars/provider/requests',
            },
            {
              id: 'cars_s_reviews',
              labelAr: 'تقييمات العملاء',
              labelEn: 'Customer Reviews',
              iconKey: 'star_rate',
              route: '/seller-center?section=cars&tab=reviews',
            },
          ],
        });
      }

      sellerDrawer.push(
        {
          id: 'seller_finance',
          titleAr: 'المالية والتقارير',
          titleEn: 'Finance & Reports',
          items: [
            {
              id: 'cars_s_transactions',
              labelAr: 'المعاملات المالية',
              labelEn: 'Financial Transactions',
              iconKey: 'account_balance_wallet',
              route: '/transactions?section=cars&mode=seller',
            },
            {
              id: 'cars_s_reports',
              labelAr: 'تقارير المبيعات والخدمات',
              labelEn: 'Sales & Service Reports',
              iconKey: 'bar_chart',
              route: '/seller-center?section=cars&tab=reports',
            },
            {
              id: 'cars_s_records',
              labelAr: 'السجلات والمستندات',
              labelEn: 'Records & Documents',
              iconKey: 'folder',
              route: '/seller-center?section=cars&tab=records',
            },
          ],
        },
        {
          id: 'seller_settings',
          titleAr: 'الإعدادات',
          titleEn: 'Settings',
          items: [
            {
              id: 'cars_s_notifications',
              labelAr: 'التنبيهات',
              labelEn: 'Notifications',
              iconKey: 'notifications',
              route: '/notifications/settings?section=cars&mode=seller',
            },
            {
              id: 'cars_s_support',
              labelAr: 'الدعم والمساعدة',
              labelEn: 'Help & Support',
              iconKey: 'support_agent',
              route: '/support?section=cars&mode=seller',
            },
            {
              id: 'cars_s_section_settings',
              labelAr: 'إعدادات القسم',
              labelEn: 'Section Settings',
              iconKey: 'tune',
              route: '/seller-settings?section=cars',
            },
          ],
        },
      );
    }

    return {
      sectionSlug: 'cars',
      isSeller: activityCtx.isSeller,
      activeActivities: activityCtx.activeActivities,
      activitySlugs: activityCtx.activitySlugs,
      permissions: activityCtx.permissions,
      hasCarActivity,
      hasMaintenanceActivity,
      buyerDrawer,
      sellerDrawer,
    };
  }
}
