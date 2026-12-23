import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';

class QuickCategoryItemConfig {
  final String id;
  final String slug;
  final String titleAr;
  final String titleEn;
  final String icon;
  final bool enabled;
  final int sortOrder;

  const QuickCategoryItemConfig({
    required this.id,
    required this.slug,
    required this.titleAr,
    required this.titleEn,
    required this.icon,
    required this.enabled,
    required this.sortOrder,
  });

  factory QuickCategoryItemConfig.fromJson(Map<String, dynamic> json) {
    return QuickCategoryItemConfig(
      id: (json['id'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      titleAr: (json['titleAr'] ?? '').toString(),
      titleEn: (json['titleEn'] ?? '').toString(),
      icon: (json['icon'] ?? 'apps').toString(),
      enabled: json['enabled'] != false,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }
}

class HomeSectionItemConfig {
  final String id;
  final String type;
  final String titleAr;
  final String titleEn;
  final bool enabled;
  final int sortOrder;
  final int maxItems;

  const HomeSectionItemConfig({
    required this.id,
    required this.type,
    required this.titleAr,
    required this.titleEn,
    required this.enabled,
    required this.sortOrder,
    required this.maxItems,
  });

  factory HomeSectionItemConfig.fromJson(Map<String, dynamic> json) {
    return HomeSectionItemConfig(
      id: (json['id'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      titleAr: (json['titleAr'] ?? '').toString(),
      titleEn: (json['titleEn'] ?? '').toString(),
      enabled: json['enabled'] != false,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      maxItems: (json['maxItems'] as num?)?.toInt() ?? 10,
    );
  }
}

class HeroBannerConfig {
  final bool enabled;
  final String imageUrl;
  final String badgeAr;
  final String badgeEn;
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;

  const HeroBannerConfig({
    this.enabled = true,
    this.imageUrl = '',
    this.badgeAr = 'تجربة تسوق متكاملة للمنزل',
    this.badgeEn = 'Curated Home & Decor',
    this.titleAr = 'جدّد بيتك بأحدث الأجهزة والديكور',
    this.titleEn = 'Elevate Your Home & Living',
    this.subtitleAr = 'تشكيلة مختارة من المعارض الموثقة بأفضل العروض اليومية',
    this.subtitleEn = 'Handpicked appliances & decor from verified showrooms',
  });

  factory HeroBannerConfig.fromJson(Map<String, dynamic> json) {
    return HeroBannerConfig(
      enabled: json['enabled'] != false,
      imageUrl: (json['imageUrl'] ?? '').toString(),
      badgeAr:
          (json['badgeAr'] ?? 'تجربة تسوق متكاملة للمنزل').toString(),
      badgeEn: (json['badgeEn'] ?? 'Curated Home & Decor').toString(),
      titleAr:
          (json['titleAr'] ?? 'جدّد بيتك بأحدث الأجهزة والديكور').toString(),
      titleEn: (json['titleEn'] ?? 'Elevate Your Home & Living').toString(),
      subtitleAr:
          (json['subtitleAr'] ??
                  'تشكيلة مختارة من المعارض الموثقة بأفضل العروض اليومية')
              .toString(),
      subtitleEn:
          (json['subtitleEn'] ??
                  'Handpicked appliances & decor from verified showrooms')
              .toString(),
    );
  }
}

class StoreStoriesConfig {
  final bool enabled;
  final String titleAr;
  final String titleEn;
  final List<String> pinnedStoreIds;
  final List<String> hiddenStoreIds;
  final int maxItems;

  const StoreStoriesConfig({
    this.enabled = true,
    this.titleAr = 'اكتشف المتاجر',
    this.titleEn = 'Discover Stores',
    this.pinnedStoreIds = const [],
    this.hiddenStoreIds = const [],
    this.maxItems = 12,
  });

  factory StoreStoriesConfig.fromJson(Map<String, dynamic> json) {
    return StoreStoriesConfig(
      enabled: json['enabled'] != false,
      titleAr: (json['titleAr'] ?? 'اكتشف المتاجر').toString(),
      titleEn: (json['titleEn'] ?? 'Discover Stores').toString(),
      pinnedStoreIds: (json['pinnedStoreIds'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList(),
      hiddenStoreIds: (json['hiddenStoreIds'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList(),
      maxItems: (json['maxItems'] as num?)?.toInt() ?? 12,
    );
  }
}

class ElectronicsDecorRemoteConfig {
  final String defaultCategorySlug;
  final HeroBannerConfig heroBanner;
  final StoreStoriesConfig storeStories;
  final List<QuickCategoryItemConfig> quickCategories;
  final List<HomeSectionItemConfig> homeSections;
  final int maxDiscountPercent;
  final int lowStockThreshold;
  final bool allowUsedItems;
  final bool enableFlashDeals;
  final bool enableVerifiedStoresStrip;
  final bool enableProductComparison;

  const ElectronicsDecorRemoteConfig({
    this.defaultCategorySlug = 'home-appliances',
    this.heroBanner = const HeroBannerConfig(),
    this.storeStories = const StoreStoriesConfig(),
    required this.quickCategories,
    required this.homeSections,
    required this.maxDiscountPercent,
    required this.lowStockThreshold,
    required this.allowUsedItems,
    required this.enableFlashDeals,
    required this.enableVerifiedStoresStrip,
    required this.enableProductComparison,
  });

  static const ElectronicsDecorRemoteConfig fallback =
      ElectronicsDecorRemoteConfig(
        quickCategories: [
          QuickCategoryItemConfig(
            id: 'all',
            slug: 'home-appliances',
            titleAr: 'الكل',
            titleEn: 'All',
            icon: 'apps',
            enabled: true,
            sortOrder: 0,
          ),
          QuickCategoryItemConfig(
            id: 'large-appliances',
            slug: 'large-appliances',
            titleAr: 'أجهزة كبيرة',
            titleEn: 'Large Appliances',
            icon: 'kitchen',
            enabled: true,
            sortOrder: 1,
          ),
          QuickCategoryItemConfig(
            id: 'screens',
            slug: 'tvs-screens',
            titleAr: 'شاشات',
            titleEn: 'Screens & TVs',
            icon: 'tv',
            enabled: true,
            sortOrder: 2,
          ),
          QuickCategoryItemConfig(
            id: 'furniture',
            slug: 'furniture',
            titleAr: 'أثاث',
            titleEn: 'Furniture',
            icon: 'chair',
            enabled: true,
            sortOrder: 3,
          ),
          QuickCategoryItemConfig(
            id: 'decor-lighting',
            slug: 'decor-lighting',
            titleAr: 'ديكور وإضاءة',
            titleEn: 'Decor & Lighting',
            icon: 'lightbulb',
            enabled: true,
            sortOrder: 4,
          ),
          QuickCategoryItemConfig(
            id: 'small-appliances',
            slug: 'small-appliances',
            titleAr: 'أجهزة صغيرة',
            titleEn: 'Small Appliances',
            icon: 'blender',
            enabled: true,
            sortOrder: 5,
          ),
          QuickCategoryItemConfig(
            id: 'used',
            slug: 'used-appliances',
            titleAr: 'مستعمل',
            titleEn: 'Used',
            icon: 'recycling',
            enabled: true,
            sortOrder: 6,
          ),
        ],
        homeSections: [
          HomeSectionItemConfig(
            id: 'banners',
            type: 'banners',
            titleAr: 'العروض المميزة',
            titleEn: 'Featured Banners',
            enabled: true,
            sortOrder: 0,
            maxItems: 5,
          ),
          HomeSectionItemConfig(
            id: 'shop_by_room',
            type: 'shop_by_room',
            titleAr: 'تصفح حسب الغرفة',
            titleEn: 'Shop by Room',
            enabled: true,
            sortOrder: 1,
            maxItems: 7,
          ),
          HomeSectionItemConfig(
            id: 'shop_the_look',
            type: 'shop_the_look',
            titleAr: 'تسوق من التصميم',
            titleEn: 'Shop The Look',
            enabled: true,
            sortOrder: 2,
            maxItems: 6,
          ),
          HomeSectionItemConfig(
            id: 'smart_bundles',
            type: 'smart_bundles',
            titleAr: 'باقات تجهيز المنزل',
            titleEn: 'Smart Bundles',
            enabled: true,
            sortOrder: 3,
            maxItems: 6,
          ),
          HomeSectionItemConfig(
            id: 'verified_pre_owned',
            type: 'verified_pre_owned',
            titleAr: 'مستعمل موثق ومفحوص',
            titleEn: 'Verified Pre-owned',
            enabled: true,
            sortOrder: 4,
            maxItems: 8,
          ),
          HomeSectionItemConfig(
            id: 'brands_and_stores',
            type: 'brands_and_stores',
            titleAr: 'العلامات التجارية والمعارض',
            titleEn: 'Brands & Stores',
            enabled: true,
            sortOrder: 5,
            maxItems: 10,
          ),
          HomeSectionItemConfig(
            id: 'latest_products',
            type: 'latest_products',
            titleAr: 'أحدث المنتجات',
            titleEn: 'Latest Products',
            enabled: true,
            sortOrder: 6,
            maxItems: 20,
          ),
        ],
        maxDiscountPercent: 70,
        lowStockThreshold: 5,
        allowUsedItems: true,
        enableFlashDeals: true,
        enableVerifiedStoresStrip: true,
        enableProductComparison: true,
      );

  factory ElectronicsDecorRemoteConfig.fromJson(Map<String, dynamic> json) {
    final qcList = (json['quickCategories'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(QuickCategoryItemConfig.fromJson)
            .where((c) => c.enabled)
            .toList() ??
        List<QuickCategoryItemConfig>.of(fallback.quickCategories);
    qcList.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    final hsList = (json['homeSections'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(HomeSectionItemConfig.fromJson)
            .where((s) => s.enabled)
            .toList() ??
        List<HomeSectionItemConfig>.of(fallback.homeSections);
    hsList.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    final commercial =
        (json['commercialSettings'] as Map<String, dynamic>?) ?? const {};
    final policies =
        (json['productPolicies'] as Map<String, dynamic>?) ?? const {};
    final flags = (json['featureFlags'] as Map<String, dynamic>?) ?? const {};
    final heroJson = json['heroBanner'] as Map<String, dynamic>?;
    final storiesJson = json['storeStories'] as Map<String, dynamic>?;

    return ElectronicsDecorRemoteConfig(
      defaultCategorySlug:
          (json['defaultCategorySlug'] ?? 'home-appliances').toString(),
      heroBanner: heroJson != null
          ? HeroBannerConfig.fromJson(heroJson)
          : const HeroBannerConfig(),
      storeStories: storiesJson != null
          ? StoreStoriesConfig.fromJson(storiesJson)
          : const StoreStoriesConfig(),
      quickCategories: qcList,
      homeSections: hsList,
      maxDiscountPercent:
          (commercial['maxDiscountPercent'] as num?)?.toInt() ?? 70,
      lowStockThreshold:
          (commercial['lowStockThreshold'] as num?)?.toInt() ?? 5,
      allowUsedItems: policies['allowUsedItems'] != false,
      enableFlashDeals: flags['enableFlashDeals'] != false,
      enableVerifiedStoresStrip: flags['enableVerifiedStoresStrip'] != false,
      enableProductComparison: flags['enableProductComparison'] != false,
    );
  }
}

final electronicsDecorConfigProvider =
    FutureProvider<ElectronicsDecorRemoteConfig>((ref) async {
      try {
        final apiClient = ref.read(apiClientProvider);
        final response = await apiClient.get<dynamic>(
          '/marketplace/electronics-decor/config',
        );
        final raw = response.data;
        final payload = raw is Map<String, dynamic>
            ? (raw['data'] is Map<String, dynamic>
                  ? raw['data'] as Map<String, dynamic>
                  : raw)
            : null;
        if (payload != null) {
          return ElectronicsDecorRemoteConfig.fromJson(payload);
        }
      } catch (_) {
        // Graceful fallback to default config when offline
      }
      return ElectronicsDecorRemoteConfig.fallback;
    });

class SellerCommerceDashboardData {
  final double salesTodayEgp;
  final double salesYesterdayEgp;
  final int? salesChangePercent;
  final int ordersTodayCount;
  final double totalSalesEgp;
  final int totalOrdersCount;
  final double completedSalesEgp;
  final int completedOrdersCount;
  final int newOrdersCount;
  final int pendingConfirmationCount;
  final int inProgressOrdersCount;
  final int returnRequestsCount;
  final int unreadMessagesCount;
  final bool hasOutOfStockProducts;
  final int activeProducts;
  final int draftProducts;
  final int pendingReviewProducts;
  final int rejectedProducts;
  final int suspendedProducts;
  final int lowStockProducts;
  final int outOfStockProducts;
  final List<Map<String, dynamic>> topProducts;
  final List<Map<String, dynamic>> recentAlerts;

  const SellerCommerceDashboardData({
    required this.salesTodayEgp,
    this.salesYesterdayEgp = 0,
    this.salesChangePercent,
    required this.ordersTodayCount,
    required this.totalSalesEgp,
    required this.totalOrdersCount,
    this.completedSalesEgp = 0,
    this.completedOrdersCount = 0,
    required this.newOrdersCount,
    this.pendingConfirmationCount = 0,
    required this.inProgressOrdersCount,
    required this.returnRequestsCount,
    this.unreadMessagesCount = 0,
    this.hasOutOfStockProducts = false,
    required this.activeProducts,
    required this.draftProducts,
    required this.pendingReviewProducts,
    required this.rejectedProducts,
    required this.suspendedProducts,
    required this.lowStockProducts,
    required this.outOfStockProducts,
    required this.topProducts,
    required this.recentAlerts,
  });

  factory SellerCommerceDashboardData.fromJson(Map<String, dynamic> json) {
    final products = (json['products'] as Map<String, dynamic>?) ?? const {};
    final badges = (json['badges'] as Map<String, dynamic>?) ?? const {};
    final outOfStock = (products['outOfStock'] as num?)?.toInt() ?? 0;
    return SellerCommerceDashboardData(
      salesTodayEgp: (json['salesTodayEgp'] as num?)?.toDouble() ?? 0,
      salesYesterdayEgp: (json['salesYesterdayEgp'] as num?)?.toDouble() ?? 0,
      salesChangePercent: (json['salesChangePercent'] as num?)?.toInt(),
      ordersTodayCount: (json['ordersTodayCount'] as num?)?.toInt() ?? 0,
      totalSalesEgp: (json['totalSalesEgp'] as num?)?.toDouble() ?? 0,
      totalOrdersCount: (json['totalOrdersCount'] as num?)?.toInt() ?? 0,
      completedSalesEgp: (json['completedSalesEgp'] as num?)?.toDouble() ?? 0,
      completedOrdersCount:
          (json['completedOrdersCount'] as num?)?.toInt() ?? 0,
      newOrdersCount: (json['newOrdersCount'] as num?)?.toInt() ?? 0,
      pendingConfirmationCount:
          (badges['newOrdersNeedingConfirmation'] as num?)?.toInt() ??
          (json['pendingConfirmationCount'] as num?)?.toInt() ??
          0,
      inProgressOrdersCount:
          (json['inProgressOrdersCount'] as num?)?.toInt() ?? 0,
      returnRequestsCount: (json['returnRequestsCount'] as num?)?.toInt() ?? 0,
      unreadMessagesCount:
          (badges['unreadMessages'] as num?)?.toInt() ??
          (json['unreadMessagesCount'] as num?)?.toInt() ??
          0,
      hasOutOfStockProducts:
          (badges['hasOutOfStockProducts'] as bool?) ?? (outOfStock > 0),
      activeProducts: (products['active'] as num?)?.toInt() ?? 0,
      draftProducts: (products['draft'] as num?)?.toInt() ?? 0,
      pendingReviewProducts: (products['pendingReview'] as num?)?.toInt() ?? 0,
      rejectedProducts: (products['rejected'] as num?)?.toInt() ?? 0,
      suspendedProducts: (products['suspended'] as num?)?.toInt() ?? 0,
      lowStockProducts: (products['lowStock'] as num?)?.toInt() ?? 0,
      outOfStockProducts: outOfStock,
      topProducts: (json['topProducts'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .toList() ??
          const [],
      recentAlerts: (json['recentAlerts'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .toList() ??
          const [],
    );
  }
}

final sellerCommerceDashboardProvider =
    FutureProvider.autoDispose<SellerCommerceDashboardData>((ref) async {
      final apiClient = ref.read(apiClientProvider);
      final response = await apiClient.get<dynamic>(
        '/seller-center/commerce/dashboard',
        queryParameters: const {'categorySlug': 'home-appliances'},
      );
      final raw = response.data;
      final payload = raw is Map<String, dynamic>
          ? (raw['data'] is Map<String, dynamic>
                ? raw['data'] as Map<String, dynamic>
                : raw)
          : const <String, dynamic>{};
      return SellerCommerceDashboardData.fromJson(payload);
    });
