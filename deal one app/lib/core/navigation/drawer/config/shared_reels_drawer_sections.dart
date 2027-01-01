import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/drawer/models/drawer_item_config.dart';

/// Shared centralized Reels drawer items for Buyer access across all 6 sections.
///
/// Uses the single centralized `/reels` route with section/scope query parameters
/// rather than duplicating Reels systems per section.
List<DrawerItemConfig> buildBuyerReelsDrawerItems(String sectionSlug) {
  return [
    DrawerItemConfig(
      id: 'reels_explore_$sectionSlug',
      labelAr: 'استكشاف الريلز',
      labelEn: 'Explore Reels',
      icon: Icons.smart_display_rounded,
      route: '/reels',
      queryParameters: const {'scope': 'explore'},
      categoryContext: sectionSlug,
      visibilityRule: NavigationVisibilityRule.always,
    ),
    DrawerItemConfig(
      id: 'reels_section_$sectionSlug',
      labelAr: 'ريلز هذا القسم',
      labelEn: 'Section Reels',
      icon: Icons.video_library_rounded,
      route: '/reels',
      queryParameters: {'scope': 'section', 'sectionSlug': sectionSlug},
      categoryContext: sectionSlug,
      visibilityRule: NavigationVisibilityRule.always,
    ),
    DrawerItemConfig(
      id: 'reels_global_$sectionSlug',
      labelAr: 'الريلز العامة',
      labelEn: 'Global Reels',
      icon: Icons.public_rounded,
      route: '/reels',
      queryParameters: const {'scope': 'global'},
      categoryContext: sectionSlug,
      visibilityRule: NavigationVisibilityRule.always,
    ),
    DrawerItemConfig(
      id: 'reels_saved_$sectionSlug',
      labelAr: 'الريلز المحفوظة',
      labelEn: 'Saved Reels',
      icon: Icons.bookmark_rounded,
      route: '/reels',
      queryParameters: const {'scope': 'saved'},
      categoryContext: sectionSlug,
      requiredCapability: NavigationCapability.authenticated,
      visibilityRule: NavigationVisibilityRule.always,
    ),
  ];
}

/// Shared centralized Seller Reels/Video tools across all 6 sections.
///
/// Strictly gated by [NavigationVisibilityRule.sellerOnly] and
/// [NavigationCapability.verifiedSeller] so buyers never see seller-only actions.
List<DrawerItemConfig> buildSellerReelsDrawerItems(String sectionSlug) {
  const sellerCap = NavigationCapability.verifiedSeller;
  const sellerRule = NavigationVisibilityRule.sellerOnly;

  return [
    DrawerItemConfig(
      id: 'seller_reels_create_$sectionSlug',
      labelAr: 'إنشاء ريل',
      labelEn: 'Create Reel',
      icon: Icons.video_call_rounded,
      route: '/seller/reels/create',
      queryParameters: {'sectionSlug': sectionSlug},
      categoryContext: sectionSlug,
      requiredCapability: sellerCap,
      visibilityRule: sellerRule,
    ),
    DrawerItemConfig(
      id: 'seller_reels_upload_$sectionSlug',
      labelAr: 'رفع فيديو',
      labelEn: 'Upload Video',
      icon: Icons.cloud_upload_rounded,
      route: '/seller/reels/upload',
      queryParameters: {'sectionSlug': sectionSlug},
      categoryContext: sectionSlug,
      requiredCapability: sellerCap,
      visibilityRule: sellerRule,
    ),
    DrawerItemConfig(
      id: 'seller_reels_my_$sectionSlug',
      labelAr: 'فيديوهاتي (ريلز)',
      labelEn: 'My Reels',
      icon: Icons.video_collection_rounded,
      route: '/seller/reels',
      queryParameters: {'sectionSlug': sectionSlug},
      categoryContext: sectionSlug,
      requiredCapability: sellerCap,
      visibilityRule: sellerRule,
    ),
    DrawerItemConfig(
      id: 'seller_reels_drafts_$sectionSlug',
      labelAr: 'المسودات',
      labelEn: 'Drafts',
      icon: Icons.drafts_rounded,
      route: '/seller/reels',
      queryParameters: {'sectionSlug': sectionSlug, 'status': 'DRAFT'},
      categoryContext: sectionSlug,
      requiredCapability: sellerCap,
      visibilityRule: sellerRule,
    ),
    DrawerItemConfig(
      id: 'seller_reels_history_$sectionSlug',
      labelAr: 'سجل الرفع',
      labelEn: 'Upload History',
      icon: Icons.history_rounded,
      route: '/seller/reels',
      queryParameters: {'sectionSlug': sectionSlug, 'tab': 'history'},
      categoryContext: sectionSlug,
      requiredCapability: sellerCap,
      visibilityRule: sellerRule,
    ),
    DrawerItemConfig(
      id: 'seller_reels_processing_$sectionSlug',
      labelAr: 'قيد المعالجة',
      labelEn: 'Processing Videos',
      icon: Icons.autorenew_rounded,
      route: '/seller/reels',
      queryParameters: {'sectionSlug': sectionSlug, 'status': 'PROCESSING'},
      categoryContext: sectionSlug,
      requiredCapability: sellerCap,
      visibilityRule: sellerRule,
    ),
    DrawerItemConfig(
      id: 'seller_reels_published_$sectionSlug',
      labelAr: 'المنشورة',
      labelEn: 'Published Videos',
      icon: Icons.check_circle_outline_rounded,
      route: '/seller/reels',
      queryParameters: {'sectionSlug': sectionSlug, 'status': 'PUBLISHED'},
      categoryContext: sectionSlug,
      requiredCapability: sellerCap,
      visibilityRule: sellerRule,
    ),
    DrawerItemConfig(
      id: 'seller_reels_failed_$sectionSlug',
      labelAr: 'عمليات الرفع الفاشلة',
      labelEn: 'Failed Uploads',
      icon: Icons.error_outline_rounded,
      route: '/seller/reels',
      queryParameters: {'sectionSlug': sectionSlug, 'status': 'FAILED'},
      categoryContext: sectionSlug,
      requiredCapability: sellerCap,
      visibilityRule: sellerRule,
    ),
    DrawerItemConfig(
      id: 'seller_reels_analytics_$sectionSlug',
      labelAr: 'تحليلات الفيديو',
      labelEn: 'Video Analytics',
      icon: Icons.analytics_rounded,
      route: '/seller/reels/analytics',
      queryParameters: {'sectionSlug': sectionSlug},
      categoryContext: sectionSlug,
      requiredCapability: sellerCap,
      visibilityRule: sellerRule,
    ),
  ];
}
