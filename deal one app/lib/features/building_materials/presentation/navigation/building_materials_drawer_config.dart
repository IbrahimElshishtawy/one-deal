import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';

/// Admin-controllable Feature Flags for Building Materials & Electrical Supplies
/// drawer capabilities. Defaults reflect actual backend readiness — never
/// exposing fake/mock functionality or bypassing [AccountCapabilities] RBAC.
@immutable
class BuildingMaterialsDrawerFeatureFlags {
  final bool marketPriceIndexEnabled;
  final bool priceAlertsEnabled;
  final bool boqProjectsEnabled;
  final bool multiWarehouseEnabled;
  final bool priceValidityRulesEnabled;
  final Set<String> disabledItemIds;

  const BuildingMaterialsDrawerFeatureFlags({
    this.marketPriceIndexEnabled = true,
    this.priceAlertsEnabled = false,
    this.boqProjectsEnabled = true,
    this.multiWarehouseEnabled = true,
    this.priceValidityRulesEnabled = false,
    this.disabledItemIds = const {},
  });
}

final buildingMaterialsDrawerFeatureFlagsProvider =
    Provider<BuildingMaterialsDrawerFeatureFlags>(
      (ref) => const BuildingMaterialsDrawerFeatureFlags(),
    );

enum BuildingMaterialsDrawerAction {
  navigateRoute,
  openLocationSelector,
  openSettingsSheet,
  switchToSellerMode,
  switchToBuyerMode,
}

@immutable
class BuildingMaterialsDrawerItem {
  final String id;
  final String labelAr;
  final String labelEn;
  final IconData icon;
  final String? route;
  final BuildingMaterialsDrawerAction action;
  final NavigationCapability requiredCapability;
  final bool isBackendSupported;

  const BuildingMaterialsDrawerItem({
    required this.id,
    required this.labelAr,
    required this.labelEn,
    required this.icon,
    this.route,
    this.action = BuildingMaterialsDrawerAction.navigateRoute,
    this.requiredCapability = NavigationCapability.none,
    this.isBackendSupported = true,
  });

  String localizedLabel(bool isArabic) => isArabic ? labelAr : labelEn;
}

@immutable
class BuildingMaterialsDrawerSection {
  final String id;
  final String titleAr;
  final String titleEn;
  final IconData icon;
  final List<BuildingMaterialsDrawerItem> items;

  const BuildingMaterialsDrawerSection({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.icon,
    required this.items,
  });

  String localizedTitle(bool isArabic) => isArabic ? titleAr : titleEn;
}

/// Pure, centralized configuration & permission guard resolver for
/// Building Materials & Electrical Supplies Buyer & Seller Drawers.
class BuildingMaterialsDrawerConfig {
  BuildingMaterialsDrawerConfig._();

  static const String sectionSlug = MapCategoryRegistry.buildingMaterialsSlug;

  /// Resolves Buyer Drawer sections in exact order:
  /// A. حسابي | B. إدارة المشتريات | C. إدارة المشاريع | D. السوق والأسعار | E. المساعدة والإعدادات
  static List<BuildingMaterialsDrawerSection> resolveBuyerSections({
    required AccountCapabilities capabilities,
    BuildingMaterialsDrawerFeatureFlags flags =
        const BuildingMaterialsDrawerFeatureFlags(),
  }) {
    final rawSections = <BuildingMaterialsDrawerSection>[
      BuildingMaterialsDrawerSection(
        id: 'bm_buyer_account',
        titleAr: 'حسابي',
        titleEn: 'My Account',
        icon: Icons.person_outline_rounded,
        items: [
          const BuildingMaterialsDrawerItem(
            id: 'bm_buyer_profile',
            labelAr: 'الملف الشخصي',
            labelEn: 'Profile',
            icon: Icons.person_outline_rounded,
            route: RouteNames.profile,
          ),
          const BuildingMaterialsDrawerItem(
            id: 'bm_buyer_project_addresses',
            labelAr: 'عناوين مواقع المشاريع',
            labelEn: 'Project Site Addresses',
            icon: Icons.location_on_outlined,
            action: BuildingMaterialsDrawerAction.openLocationSelector,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_buyer_saved_suppliers',
            labelAr: 'الموردون المحفوظون',
            labelEn: 'Saved Suppliers',
            icon: Icons.store_mall_directory_outlined,
            route: RouteNames.departmentStoresFor(sectionSlug),
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_buyer_favorites',
            labelAr: 'المفضلة',
            labelEn: 'Favorites',
            icon: Icons.favorite_outline_rounded,
            route: RouteNames.scopedFavoritesFor(sectionSlug),
          ),
        ],
      ),
      BuildingMaterialsDrawerSection(
        id: 'bm_buyer_procurement',
        titleAr: 'إدارة المشتريات',
        titleEn: 'Procurement Management',
        icon: Icons.shopping_bag_outlined,
        items: [
          BuildingMaterialsDrawerItem(
            id: 'bm_buyer_purchase_history',
            labelAr: 'سجل المشتريات',
            labelEn: 'Purchase History',
            icon: Icons.history_rounded,
            route: RouteNames.activityHubFor(
              tab: 'orders',
              categorySlug: sectionSlug,
            ),
            requiredCapability: NavigationCapability.authenticated,
          ),
          const BuildingMaterialsDrawerItem(
            id: 'bm_buyer_purchase_orders',
            labelAr: 'طلبات الشراء',
            labelEn: 'Purchase Orders',
            icon: Icons.receipt_long_outlined,
            route: RouteNames.buyerTransactionCenter,
            requiredCapability: NavigationCapability.authenticated,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_buyer_received_quotes',
            labelAr: 'عروض الأسعار المستلمة',
            labelEn: 'Received Quotations',
            icon: Icons.request_quote_outlined,
            route: RouteNames.activityHubFor(
              tab: 'rfq',
              categorySlug: sectionSlug,
            ),
            requiredCapability: NavigationCapability.authenticated,
          ),
          const BuildingMaterialsDrawerItem(
            id: 'bm_buyer_compare_quotes',
            labelAr: 'مقارنة عروض الأسعار',
            labelEn: 'Compare Quotations',
            icon: Icons.compare_arrows_rounded,
            route: RouteNames.compare,
          ),
          const BuildingMaterialsDrawerItem(
            id: 'bm_buyer_invoices_docs',
            labelAr: 'الفواتير والمستندات',
            labelEn: 'Invoices & Documents',
            icon: Icons.description_outlined,
            route: RouteNames.buyerTransactionCenter,
            requiredCapability: NavigationCapability.authenticated,
          ),
          const BuildingMaterialsDrawerItem(
            id: 'bm_buyer_payments_dues',
            labelAr: 'المدفوعات والمستحقات',
            labelEn: 'Payments & Dues',
            icon: Icons.account_balance_wallet_outlined,
            route: RouteNames.buyerTransactionCenter,
            requiredCapability: NavigationCapability.authenticated,
          ),
          const BuildingMaterialsDrawerItem(
            id: 'bm_buyer_supply_log',
            labelAr: 'سجل التوريدات',
            labelEn: 'Supply & Delivery Log',
            icon: Icons.local_shipping_outlined,
            route: RouteNames.buyerTransactionCenter,
            requiredCapability: NavigationCapability.authenticated,
          ),
        ],
      ),
      if (flags.boqProjectsEnabled)
        BuildingMaterialsDrawerSection(
          id: 'bm_buyer_projects',
          titleAr: 'إدارة المشاريع',
          titleEn: 'Project Management',
          icon: Icons.architecture_outlined,
          items: [
            const BuildingMaterialsDrawerItem(
              id: 'bm_buyer_my_projects',
              labelAr: 'مشاريعي',
              labelEn: 'My Projects',
              icon: Icons.folder_special_outlined,
              route: RouteNames.buyerTransactionCenter,
              requiredCapability: NavigationCapability.authenticated,
            ),
            BuildingMaterialsDrawerItem(
              id: 'bm_buyer_boq',
              labelAr: 'قوائم احتياجات ومواد المشروع (BOQ)',
              labelEn: 'Project BOQ & Material Lists',
              icon: Icons.checklist_rounded,
              route: RouteNames.activityHubFor(
                tab: 'rfq',
                categorySlug: sectionSlug,
              ),
              requiredCapability: NavigationCapability.authenticated,
            ),
            const BuildingMaterialsDrawerItem(
              id: 'bm_buyer_project_budget',
              labelAr: 'ميزانية المشروع',
              labelEn: 'Project Budget',
              icon: Icons.pie_chart_outline_rounded,
              route: RouteNames.buyerTransactionCenter,
              requiredCapability: NavigationCapability.authenticated,
            ),
            const BuildingMaterialsDrawerItem(
              id: 'bm_buyer_supply_schedules',
              labelAr: 'جداول التوريد',
              labelEn: 'Supply Schedules',
              icon: Icons.calendar_month_outlined,
              route: RouteNames.buyerTransactionCenter,
              requiredCapability: NavigationCapability.authenticated,
            ),
            BuildingMaterialsDrawerItem(
              id: 'bm_buyer_phased_supply',
              labelAr: 'طلبات التوريد المرحلية',
              labelEn: 'Phased Supply Requests',
              icon: Icons.timeline_rounded,
              route: RouteNames.activityHubFor(
                tab: 'rfq',
                categorySlug: sectionSlug,
              ),
              requiredCapability: NavigationCapability.authenticated,
            ),
          ],
        ),
      if (flags.marketPriceIndexEnabled)
        BuildingMaterialsDrawerSection(
          id: 'bm_buyer_market_prices',
          titleAr: 'السوق والأسعار',
          titleEn: 'Market & Prices',
          icon: Icons.trending_up_rounded,
          items: [
            const BuildingMaterialsDrawerItem(
              id: 'bm_buyer_price_index',
              labelAr: 'مؤشر أسعار مواد البناء',
              labelEn: 'Building Materials Price Index',
              icon: Icons.show_chart_rounded,
              route: RouteNames.buildingMaterials,
            ),
            const BuildingMaterialsDrawerItem(
              id: 'bm_buyer_compare_suppliers',
              labelAr: 'مقارنة أسعار الموردين',
              labelEn: 'Compare Supplier Prices',
              icon: Icons.balance_rounded,
              route: RouteNames.compare,
            ),
            const BuildingMaterialsDrawerItem(
              id: 'bm_buyer_price_history',
              labelAr: 'سجل تغير الأسعار',
              labelEn: 'Price Change History',
              icon: Icons.history_toggle_off_rounded,
              route: RouteNames.buildingMaterials,
              isBackendSupported: true,
            ),
            BuildingMaterialsDrawerItem(
              id: 'bm_buyer_price_alerts',
              labelAr: 'تنبيهات الأسعار',
              labelEn: 'Price Alerts',
              icon: Icons.notifications_active_outlined,
              route: RouteNames.globalNotifications,
              requiredCapability: NavigationCapability.authenticated,
              isBackendSupported: flags.priceAlertsEnabled,
            ),
          ],
        ),
      const BuildingMaterialsDrawerSection(
        id: 'bm_buyer_help_settings',
        titleAr: 'المساعدة والإعدادات',
        titleEn: 'Help & Settings',
        icon: Icons.settings_outlined,
        items: [
          BuildingMaterialsDrawerItem(
            id: 'bm_buyer_support',
            labelAr: 'الدعم والمساعدة',
            labelEn: 'Support & Help',
            icon: Icons.support_agent_rounded,
            route: RouteNames.helpCenter,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_buyer_section_settings',
            labelAr: 'إعدادات القسم',
            labelEn: 'Section Settings',
            icon: Icons.tune_rounded,
            action: BuildingMaterialsDrawerAction.openSettingsSheet,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_buyer_notification_settings',
            labelAr: 'إعدادات الإشعارات',
            labelEn: 'Notification Settings',
            icon: Icons.notifications_none_rounded,
            route: RouteNames.globalNotifications,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_buyer_switch_to_seller',
            labelAr: 'التبديل إلى وضع البائع',
            labelEn: 'Switch to Seller Mode',
            icon: Icons.swap_horiz_rounded,
            action: BuildingMaterialsDrawerAction.switchToSellerMode,
          ),
        ],
      ),
    ];

    return _filterSections(
      rawSections,
      capabilities: capabilities,
      flags: flags,
    );
  }

  /// Resolves Seller Drawer sections in exact order (strictly RBAC-gated):
  /// A. بيانات النشاط التجاري | B. إدارة الكتالوج والمخزون | C. إدارة المبيعات | D. إدارة الأسعار | E. إدارة النشاط
  static List<BuildingMaterialsDrawerSection> resolveSellerSections({
    required AccountCapabilities capabilities,
    BuildingMaterialsDrawerFeatureFlags flags =
        const BuildingMaterialsDrawerFeatureFlags(),
  }) {
    if (!capabilities.canManageBuildingMaterialsProducts) {
      return const [];
    }

    const sellerCap = NavigationCapability.manageBuildingMaterialsProducts;
    final productsRoute = RouteNames.sellerManagementFor(
      sectionSlug,
      'products',
    );
    final incomingRfqRoute = '$productsRoute?tab=incoming';

    final rawSections = <BuildingMaterialsDrawerSection>[
      const BuildingMaterialsDrawerSection(
        id: 'bm_seller_business',
        titleAr: 'بيانات النشاط التجاري',
        titleEn: 'Business Profile',
        icon: Icons.business_outlined,
        items: [
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_commercial_profile',
            labelAr: 'الملف التجاري',
            labelEn: 'Commercial Profile',
            icon: Icons.storefront_outlined,
            route: RouteNames.businessCenter,
            requiredCapability: sellerCap,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_company_data',
            labelAr: 'بيانات الشركة والمورد',
            labelEn: 'Company & Supplier Details',
            icon: Icons.badge_outlined,
            route: RouteNames.sellerVerification,
            requiredCapability: sellerCap,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_branches_warehouses',
            labelAr: 'الفروع والمخازن',
            labelEn: 'Branches & Warehouses',
            icon: Icons.warehouse_outlined,
            route: RouteNames.businessCenter,
            requiredCapability: sellerCap,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_coverage_delivery',
            labelAr: 'مناطق التغطية والتوصيل',
            labelEn: 'Coverage & Delivery Zones',
            icon: Icons.map_outlined,
            action: BuildingMaterialsDrawerAction.openLocationSelector,
            requiredCapability: sellerCap,
          ),
        ],
      ),
      BuildingMaterialsDrawerSection(
        id: 'bm_seller_catalog_inventory',
        titleAr: 'إدارة الكتالوج والمخزون',
        titleEn: 'Catalog & Inventory',
        icon: Icons.inventory_2_outlined,
        items: [
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_product_catalog',
            labelAr: 'كتالوج المنتجات',
            labelEn: 'Product Catalog',
            icon: Icons.grid_view_outlined,
            route: productsRoute,
            requiredCapability: sellerCap,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_categories_units',
            labelAr: 'التصنيفات والوحدات',
            labelEn: 'Categories & Units',
            icon: Icons.category_outlined,
            route: RouteNames.sectionCategoriesFor(sectionSlug),
            requiredCapability: sellerCap,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_price_lists',
            labelAr: 'قوائم الأسعار',
            labelEn: 'Price Lists',
            icon: Icons.price_change_outlined,
            route: productsRoute,
            requiredCapability: sellerCap,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_warehouse_mgmt',
            labelAr: 'إدارة المخازن',
            labelEn: 'Warehouse Management',
            icon: Icons.inventory_outlined,
            route: productsRoute,
            requiredCapability: sellerCap,
            isBackendSupported: flags.multiWarehouseEnabled,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_supply_sources',
            labelAr: 'مصادر التوريد',
            labelEn: 'Supply Sources',
            icon: Icons.factory_outlined,
            route: RouteNames.businessCenter,
            requiredCapability: sellerCap,
          ),
        ],
      ),
      BuildingMaterialsDrawerSection(
        id: 'bm_seller_sales',
        titleAr: 'إدارة المبيعات',
        titleEn: 'Sales Management',
        icon: Icons.point_of_sale_outlined,
        items: [
          const BuildingMaterialsDrawerItem(
            id: 'bm_seller_orders_log',
            labelAr: 'سجل الطلبات',
            labelEn: 'Orders Log',
            icon: Icons.receipt_long_outlined,
            route: RouteNames.sellerTransactionCenter,
            requiredCapability: sellerCap,
          ),
          const BuildingMaterialsDrawerItem(
            id: 'bm_seller_customers',
            labelAr: 'العملاء',
            labelEn: 'Customers',
            icon: Icons.people_outline_rounded,
            route: RouteNames.sellerTransactionCenter,
            requiredCapability: sellerCap,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_submitted_quotes',
            labelAr: 'عروض الأسعار المقدمة',
            labelEn: 'Submitted Quotations',
            icon: Icons.request_quote_outlined,
            route: incomingRfqRoute,
            requiredCapability: sellerCap,
          ),
          const BuildingMaterialsDrawerItem(
            id: 'bm_seller_invoices',
            labelAr: 'الفواتير',
            labelEn: 'Invoices',
            icon: Icons.description_outlined,
            route: RouteNames.sellerTransactionCenter,
            requiredCapability: sellerCap,
          ),
          const BuildingMaterialsDrawerItem(
            id: 'bm_seller_payments',
            labelAr: 'المدفوعات',
            labelEn: 'Payments',
            icon: Icons.payments_outlined,
            route: RouteNames.sellerTransactionCenter,
            requiredCapability: sellerCap,
          ),
          const BuildingMaterialsDrawerItem(
            id: 'bm_seller_returns',
            labelAr: 'المرتجعات',
            labelEn: 'Returns',
            icon: Icons.assignment_return_outlined,
            route: RouteNames.sellerTransactionCenter,
            requiredCapability: sellerCap,
          ),
          const BuildingMaterialsDrawerItem(
            id: 'bm_seller_delivery_log',
            labelAr: 'سجل التسليم والتوريد',
            labelEn: 'Delivery & Supply Log',
            icon: Icons.local_shipping_outlined,
            route: RouteNames.sellerTransactionCenter,
            requiredCapability: sellerCap,
          ),
        ],
      ),
      BuildingMaterialsDrawerSection(
        id: 'bm_seller_pricing',
        titleAr: 'إدارة الأسعار',
        titleEn: 'Pricing Management',
        icon: Icons.sell_outlined,
        items: [
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_update_prices',
            labelAr: 'تحديث أسعار المنتجات',
            labelEn: 'Update Product Prices',
            icon: Icons.edit_note_rounded,
            route: productsRoute,
            requiredCapability: sellerCap,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_price_history',
            labelAr: 'سجل تغير الأسعار',
            labelEn: 'Price Change History',
            icon: Icons.history_rounded,
            route: productsRoute,
            requiredCapability: sellerCap,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_price_validity',
            labelAr: 'قواعد صلاحية الأسعار',
            labelEn: 'Price Validity Rules',
            icon: Icons.rule_rounded,
            route: productsRoute,
            requiredCapability: sellerCap,
            isBackendSupported: flags.priceValidityRulesEnabled,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_wholesale_prices',
            labelAr: 'أسعار الجملة والكميات',
            labelEn: 'Wholesale & Tier Pricing',
            icon: Icons.layers_outlined,
            route: productsRoute,
            requiredCapability: sellerCap,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_market_watch',
            labelAr: 'متابعة أسعار السوق',
            labelEn: 'Market Price Watch',
            icon: Icons.trending_up_rounded,
            route: RouteNames.buildingMaterials,
            requiredCapability: sellerCap,
            isBackendSupported: flags.marketPriceIndexEnabled,
          ),
        ],
      ),
      const BuildingMaterialsDrawerSection(
        id: 'bm_seller_operations',
        titleAr: 'إدارة النشاط',
        titleEn: 'Business Operations',
        icon: Icons.admin_panel_settings_outlined,
        items: [
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_team_rbac',
            labelAr: 'الموظفون والصلاحيات',
            labelEn: 'Team & Permissions',
            icon: Icons.groups_outlined,
            route: RouteNames.businessCenter,
            requiredCapability: sellerCap,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_reports',
            labelAr: 'التقارير والإحصائيات',
            labelEn: 'Reports & Analytics',
            icon: Icons.insights_rounded,
            route: RouteNames.sellerTransactionCenter,
            requiredCapability: sellerCap,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_reviews',
            labelAr: 'تقييمات العملاء',
            labelEn: 'Customer Reviews',
            icon: Icons.star_outline_rounded,
            route: RouteNames.myActivity,
            requiredCapability: sellerCap,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_business_settings',
            labelAr: 'إعدادات النشاط',
            labelEn: 'Business Settings',
            icon: Icons.settings_outlined,
            action: BuildingMaterialsDrawerAction.openSettingsSheet,
            requiredCapability: sellerCap,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_support',
            labelAr: 'الدعم والمساعدة',
            labelEn: 'Support & Help',
            icon: Icons.support_agent_rounded,
            route: RouteNames.helpCenter,
            requiredCapability: sellerCap,
          ),
          BuildingMaterialsDrawerItem(
            id: 'bm_seller_switch_to_buyer',
            labelAr: 'التبديل إلى وضع المشتري',
            labelEn: 'Switch to Buyer Mode',
            icon: Icons.swap_horiz_rounded,
            action: BuildingMaterialsDrawerAction.switchToBuyerMode,
            requiredCapability: sellerCap,
          ),
        ],
      ),
    ];

    return _filterSections(
      rawSections,
      capabilities: capabilities,
      flags: flags,
    );
  }

  static List<BuildingMaterialsDrawerSection> _filterSections(
    List<BuildingMaterialsDrawerSection> sections, {
    required AccountCapabilities capabilities,
    required BuildingMaterialsDrawerFeatureFlags flags,
  }) {
    final result = <BuildingMaterialsDrawerSection>[];
    for (final section in sections) {
      final visibleItems = section.items.where((item) {
        if (!item.isBackendSupported) return false;
        if (flags.disabledItemIds.contains(item.id)) return false;
        if (!capabilities.hasCapability(item.requiredCapability)) return false;
        return true;
      }).toList();
      if (visibleItems.isNotEmpty) {
        result.add(
          BuildingMaterialsDrawerSection(
            id: section.id,
            titleAr: section.titleAr,
            titleEn: section.titleEn,
            icon: section.icon,
            items: visibleItems,
          ),
        );
      }
    }
    return result;
  }
}
