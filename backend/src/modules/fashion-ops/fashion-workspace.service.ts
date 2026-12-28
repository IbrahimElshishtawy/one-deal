import { ForbiddenException, Injectable } from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';

export const FASHION_ACTIVITY_SLUGS = {
  FASHION_RETAIL_STORE: 'fashion_retail_store',
  CLOTHING_BRAND: 'clothing_brand',
  SHOES_BAGS_STORE: 'shoes_bags_store',
  ACCESSORIES_STORE: 'accessories_store',
  JEWELRY_STORE: 'jewelry_store',
  MULTI_CATEGORY_FASHION: 'multi_category_fashion',
  PRE_OWNED_FASHION: 'pre_owned_fashion',
} as const;

export interface FashionDrawerItemDto {
  id: string;
  labelAr: string;
  labelEn: string;
  iconKey: string;
  route: string;
  badgeCount?: number;
}

export interface FashionDrawerGroupDto {
  id: string;
  titleAr: string;
  titleEn: string;
  items: FashionDrawerItemDto[];
}

@Injectable()
export class FashionWorkspaceService {
  constructor(private readonly prisma: PrismaService) {}

  async getUserFashionActivities(userId: string) {
    const memberships = await this.prisma.sectionMembership.findMany({
      where: {
        userId,
        status: 'APPROVED',
        section: { slug: { in: ['fashion', 'fashion_accessories'] } },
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

  async assertUserHasFashionActivity(userId: string, allowedSlugs?: string[]) {
    const ctx = await this.getUserFashionActivities(userId);
    if (!ctx.isSeller) {
      throw new ForbiddenException('Active Fashion seller business activity is required');
    }
    if (allowedSlugs && allowedSlugs.length > 0) {
      const ok = ctx.activitySlugs.some((s) => allowedSlugs.includes(s));
      if (!ok) {
        throw new ForbiddenException(
          `Required Fashion activity (${allowedSlugs.join(' | ')}) is not active`,
        );
      }
    }
    return ctx;
  }

  async getWorkspaceDrawerConfig(userId: string) {
    const [activityCtx, wishlistCount, followingCount, pendingReturnsCount] =
      await Promise.all([
        this.getUserFashionActivities(userId).catch(() => ({
          isSeller: false,
          activitySlugs: [] as string[],
          activeActivities: [],
          permissions: [] as string[],
        })),
        this.prisma.fashionWishlist
          .count({ where: { ownerUserId: userId } })
          .catch(() => 0),
        this.prisma.fashionStoreFollow
          .count({ where: { followerUserId: userId } })
          .catch(() => 0),
        this.prisma.fashionReturnRequest
          .count({
            where: {
              buyerUserId: userId,
              status: { in: ['PENDING', 'INFO_REQUESTED'] },
            },
          })
          .catch(() => 0),
      ]);

    const buyerDrawer: FashionDrawerGroupDto[] = [
      {
        id: 'fashion_b_discovery',
        titleAr: 'التسوق والاكتشاف',
        titleEn: 'Shopping & Discovery',
        items: [
          {
            id: 'fash_b_viewed',
            labelAr: 'سجل المشاهدة',
            labelEn: 'Viewing History',
            iconKey: 'history',
            route: '/fashion/wishlists?tab=viewed',
          },
          {
            id: 'fash_b_wishlists',
            labelAr: 'قوائم الرغبات',
            labelEn: 'Wishlists',
            iconKey: 'favorite_border',
            route: '/fashion/wishlists',
            badgeCount: wishlistCount,
          },
          {
            id: 'fash_b_following',
            labelAr: 'المتاجر التي أتابعها',
            labelEn: 'Following Stores',
            iconKey: 'storefront',
            route: '/fashion/following',
            badgeCount: followingCount,
          },
          {
            id: 'fash_b_coupons',
            labelAr: 'العروض والكوبونات',
            labelEn: 'Offers & Coupons',
            iconKey: 'local_offer',
            route: '/fashion/coupons',
          },
        ],
      },
      {
        id: 'fashion_b_sizes',
        titleAr: 'مقاساتي وتفضيلاتي',
        titleEn: 'My Sizes & Preferences',
        items: [
          {
            id: 'fash_b_my_sizes',
            labelAr: 'مقاساتي الشخصية',
            labelEn: 'My Sizes',
            iconKey: 'straighten',
            route: '/fashion/sizes',
          },
          {
            id: 'fash_b_preferences',
            labelAr: 'تفضيلات الأزياء',
            labelEn: 'Fashion Preferences',
            iconKey: 'style',
            route: '/fashion/sizes?tab=preferences',
          },
        ],
      },
      {
        id: 'fashion_b_orders',
        titleAr: 'مشترياتي',
        titleEn: 'My Purchases',
        items: [
          {
            id: 'fash_b_orders',
            labelAr: 'سجل الطلبات',
            labelEn: 'Order History',
            iconKey: 'shopping_bag',
            route: '/orders?section=fashion',
          },
          {
            id: 'fash_b_returns',
            labelAr: 'الإرجاع والاستبدال',
            labelEn: 'Returns & Exchanges',
            iconKey: 'assignment_return',
            route: '/fashion/returns',
            badgeCount: pendingReturnsCount,
          },
          {
            id: 'fash_b_shipping',
            labelAr: 'الشحن والتوصيل',
            labelEn: 'Shipping & Delivery',
            iconKey: 'local_shipping',
            route: '/orders?section=fashion&tab=shipping',
          },
          {
            id: 'fash_b_invoices',
            labelAr: 'الفواتير والمدفوعات',
            labelEn: 'Invoices & Payments',
            iconKey: 'receipt_long',
            route: '/transactions?section=fashion&tab=payments',
          },
        ],
      },
      {
        id: 'fashion_b_support',
        titleAr: 'التواصل والدعم',
        titleEn: 'Communication & Support',
        items: [
          {
            id: 'fash_b_chat',
            labelAr: 'المحادثات',
            labelEn: 'Conversations',
            iconKey: 'chat_bubble',
            route: '/conversations?category=fashion',
          },
          {
            id: 'fash_b_support',
            labelAr: 'الدعم والشكاوى',
            labelEn: 'Support & Complaints',
            iconKey: 'support_agent',
            route: '/support?section=fashion',
          },
          {
            id: 'fash_b_notifications',
            labelAr: 'إعدادات التنبيهات',
            labelEn: 'Notification Settings',
            iconKey: 'notifications',
            route: '/notifications/settings?section=fashion',
          },
          {
            id: 'fash_b_settings',
            labelAr: 'إعدادات القسم',
            labelEn: 'Section Settings',
            iconKey: 'tune',
            route: '/settings?section=fashion',
          },
        ],
      },
    ];

    const sellerDrawer: FashionDrawerGroupDto[] = [];
    const supportsShopTheLook = activityCtx.activitySlugs.some((s) =>
      [
        FASHION_ACTIVITY_SLUGS.FASHION_RETAIL_STORE,
        FASHION_ACTIVITY_SLUGS.CLOTHING_BRAND,
        FASHION_ACTIVITY_SLUGS.MULTI_CATEGORY_FASHION,
      ].includes(s as any),
    );

    if (activityCtx.isSeller) {
      sellerDrawer.push(
        {
          id: 'fashion_s_store',
          titleAr: 'إدارة المتجر',
          titleEn: 'Store Management',
          items: [
            {
              id: 'fash_s_profile',
              labelAr: 'بيانات المتجر',
              labelEn: 'Store Profile',
              iconKey: 'storefront',
              route: '/seller-settings?section=fashion&tab=profile',
            },
            {
              id: 'fash_s_storefront',
              labelAr: 'تصميم واجهة المتجر',
              labelEn: 'Storefront Customization',
              iconKey: 'palette',
              route: '/seller-center?section=fashion&tab=storefront',
            },
            {
              id: 'fash_s_collections',
              labelAr: 'المجموعات والتشكيلات',
              labelEn: 'Collections',
              iconKey: 'collections_bookmark',
              route: '/seller-center?section=fashion&tab=collections',
            },
            {
              id: 'fash_s_branches',
              labelAr: 'الفروع ومواقع المتجر',
              labelEn: 'Branches & Locations',
              iconKey: 'location_on',
              route: '/seller-settings?section=fashion&tab=branches',
            },
          ],
        },
        {
          id: 'fashion_s_products',
          titleAr: 'إدارة المنتجات',
          titleEn: 'Products Management',
          items: [
            {
              id: 'fash_s_archive',
              labelAr: 'أرشيف المنتجات',
              labelEn: 'Product Archive',
              iconKey: 'inventory_2',
              route: '/seller-center?section=fashion&tab=archive',
            },
            {
              id: 'fash_s_unpublished',
              labelAr: 'المنتجات غير المنشورة',
              labelEn: 'Unpublished Products',
              iconKey: 'unpublished',
              route: '/seller-center?section=fashion&tab=drafts',
            },
            {
              id: 'fash_s_rejected',
              labelAr: 'المنتجات المرفوضة',
              labelEn: 'Rejected Products',
              iconKey: 'report_problem',
              route: '/seller-center?section=fashion&tab=rejected',
            },
            {
              id: 'fash_s_pricing',
              labelAr: 'إدارة الأسعار والخصومات',
              labelEn: 'Pricing & Discounts',
              iconKey: 'price_change',
              route: '/seller-center?section=fashion&tab=pricing',
            },
          ],
        },
        {
          id: 'fashion_s_sales',
          titleAr: 'المبيعات وخدمة العملاء',
          titleEn: 'Sales & Customer Service',
          items: [
            {
              id: 'fash_s_sales_history',
              labelAr: 'سجل المبيعات',
              labelEn: 'Sales History',
              iconKey: 'point_of_sale',
              route: '/seller-center?section=fashion&tab=sales',
            },
            {
              id: 'fash_s_returns',
              labelAr: 'طلبات الإرجاع والاستبدال',
              labelEn: 'Returns & Exchanges',
              iconKey: 'assignment_return',
              route: '/fashion/returns?mode=seller',
            },
            {
              id: 'fash_s_chat',
              labelAr: 'المحادثات',
              labelEn: 'Conversations',
              iconKey: 'chat_bubble',
              route: '/conversations?category=fashion&mode=seller',
            },
            {
              id: 'fash_s_reviews',
              labelAr: 'تقييمات العملاء',
              labelEn: 'Customer Reviews',
              iconKey: 'star_rate',
              route: '/seller-center?section=fashion&tab=reviews',
            },
          ],
        },
        {
          id: 'fashion_s_marketing',
          titleAr: 'التسويق والعروض',
          titleEn: 'Marketing & Promotions',
          items: [
            {
              id: 'fash_s_coupons',
              labelAr: 'الكوبونات',
              labelEn: 'Coupons',
              iconKey: 'local_offer',
              route: '/fashion/coupons?mode=seller',
            },
            {
              id: 'fash_s_campaigns',
              labelAr: 'الحملات الترويجية',
              labelEn: 'Promotional Campaigns',
              iconKey: 'campaign',
              route: '/seller-center?section=fashion&tab=campaigns',
            },
            ...(supportsShopTheLook
              ? [
                  {
                    id: 'fash_s_looks',
                    labelAr: 'إدارة الإطلالات (Shop the Look)',
                    labelEn: 'Shop the Look',
                    iconKey: 'checkroom',
                    route: '/seller-center?section=fashion&tab=looks',
                  },
                ]
              : []),
          ],
        },
        {
          id: 'fashion_s_analytics',
          titleAr: 'التحليلات والإدارة',
          titleEn: 'Analytics & Administration',
          items: [
            {
              id: 'fash_s_reports',
              labelAr: 'تقارير المبيعات وتحليلات المنتجات',
              labelEn: 'Sales & Product Analytics',
              iconKey: 'insights',
              route: '/seller-center?section=fashion&tab=analytics',
            },
            {
              id: 'fash_s_shipping',
              labelAr: 'إعدادات الشحن',
              labelEn: 'Shipping Settings',
              iconKey: 'local_shipping',
              route: '/seller-settings?section=fashion&tab=shipping',
            },
            {
              id: 'fash_s_staff',
              labelAr: 'الموظفون والصلاحيات',
              labelEn: 'Employees & Permissions',
              iconKey: 'groups',
              route: '/seller-settings?section=fashion&tab=staff',
            },
            {
              id: 'fash_s_finance',
              labelAr: 'المعاملات المالية',
              labelEn: 'Financial Transactions',
              iconKey: 'account_balance_wallet',
              route: '/transactions?section=fashion&mode=seller',
            },
            {
              id: 'fash_s_settings',
              labelAr: 'إعدادات النشاط',
              labelEn: 'Activity Settings',
              iconKey: 'tune',
              route: '/seller-settings?section=fashion',
            },
          ],
        },
      );
    }

    return {
      sectionSlug: 'fashion',
      isSeller: activityCtx.isSeller,
      activeActivities: activityCtx.activeActivities,
      activitySlugs: activityCtx.activitySlugs,
      permissions: activityCtx.permissions,
      buyerDrawer,
      sellerDrawer,
    };
  }
}
