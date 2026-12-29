import 'package:market_space/core/navigation/config/navigation_item_config.dart';
import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';
import 'package:market_space/features/transactions/domain/entities/transaction_center_entities.dart';

/// Buyer "My Requests" 9-status filter buckets for Engineering Services.
enum EngineeringBuyerRequestBucket {
  newRequests('new_requests', 'الطلبات الجديدة', 'New Requests'),
  awaitingQuotes('awaiting_quotes', 'في انتظار عروض الأسعار', 'Awaiting Quotes'),
  receivedQuotes('received_quotes', 'عروض الأسعار المستلمة', 'Received Quotes'),
  negotiations('negotiations', 'التفاوض', 'Negotiations'),
  pendingApproval('pending_approval', 'في انتظار الموافقة', 'Pending Approval'),
  accepted('accepted', 'الطلبات المقبولة', 'Accepted'),
  inProgress('in_progress', 'الطلبات قيد التنفيذ', 'In Progress'),
  completed('completed', 'الطلبات المكتملة', 'Completed'),
  cancelled('cancelled', 'الطلبات الملغاة', 'Cancelled');

  final String id;
  final String labelAr;
  final String labelEn;

  const EngineeringBuyerRequestBucket(this.id, this.labelAr, this.labelEn);

  String localizedLabel(bool isArabic) => isArabic ? labelAr : labelEn;
}

/// Engineering Services "My Consultations" lifecycle filter buckets.
enum EngineeringConsultationBucket {
  upcoming('upcoming', 'الاستشارات القادمة', 'Upcoming'),
  pending('pending', 'طلبات الحجز المعلقة', 'Pending'),
  confirmed('confirmed', 'المواعيد المؤكدة', 'Confirmed'),
  inProgress('in_progress', 'الاستشارات الجارية', 'In Progress'),
  completed('completed', 'الاستشارات المكتملة', 'Completed'),
  cancelled('cancelled', 'الاستشارات الملغاة', 'Cancelled');

  final String id;
  final String labelAr;
  final String labelEn;

  const EngineeringConsultationBucket(this.id, this.labelAr, this.labelEn);

  String localizedLabel(bool isArabic) => isArabic ? labelAr : labelEn;
}

/// Seller "Requests" 6-status filter buckets for Engineering Services.
enum EngineeringSellerRequestBucket {
  newRequests('new_requests', 'طلبات جديدة', 'New Requests'),
  needsQuotation('needs_quotation', 'تحتاج تسعير', 'Needs Quotation'),
  submittedQuotes('submitted_quotes', 'عروض مقدمة', 'Submitted Quotes'),
  negotiations('negotiations', 'مفاوضات', 'Negotiations'),
  accepted('accepted', 'مقبولة', 'Accepted'),
  rejectedExpired('rejected_expired', 'مرفوضة / منتهية', 'Rejected / Expired');

  final String id;
  final String labelAr;
  final String labelEn;

  const EngineeringSellerRequestBucket(this.id, this.labelAr, this.labelEn);

  String localizedLabel(bool isArabic) => isArabic ? labelAr : labelEn;
}

/// Centralized Engineering Services navigation helpers, status classifiers,
/// section isolation guards, and Admin-safe navigation policy enforcement.
class EngineeringNavigationConfig {
  EngineeringNavigationConfig._();

  static const String sectionSlug = MapCategoryRegistry.servicesSlug;

  /// Registered Engineering Services routes allowed in Admin-configurable menus.
  static const Set<String> registeredRoutes = {
    RouteNames.homeServices,
    RouteNames.engineeringSearch,
    RouteNames.engineeringMyRequests,
    RouteNames.engineeringConsultations,
    RouteNames.engineeringConversations,
    RouteNames.homeServicesFavorites,
    RouteNames.engineeringSellerDashboard,
    RouteNames.engineeringSellerServices,
    RouteNames.engineeringSellerRequests,
    RouteNames.engineeringSellerConversations,
    RouteNames.engineeringSellerProjects,
    RouteNames.engineeringProfile,
    RouteNames.engineeringSavedLocations,
    RouteNames.engineeringFavorites,
    RouteNames.engineeringTransactions,
    RouteNames.engineeringProjects,
    RouteNames.engineeringAppointments,
    RouteNames.engineeringDocuments,
    RouteNames.engineeringComparison,
    RouteNames.engineeringReviews,
    RouteNames.engineeringProjectBudget,
    RouteNames.engineeringProjectLibrary,
    RouteNames.engineeringSupport,
    RouteNames.engineeringDisputes,
    RouteNames.engineeringSettings,
    RouteNames.engineeringNotificationSettings,
    RouteNames.engineeringSecurity,
  };

  /// Dedicated Buyer Drawer routes for Engineering Services (section-isolated).
  static const Set<String> buyerDrawerRoutes = {
    RouteNames.engineeringProfile,
    RouteNames.engineeringSavedLocations,
    RouteNames.engineeringFavorites,
    RouteNames.engineeringTransactions,
    RouteNames.engineeringProjects,
    RouteNames.engineeringAppointments,
    RouteNames.engineeringDocuments,
    RouteNames.engineeringComparison,
    RouteNames.engineeringReviews,
    RouteNames.engineeringProjectBudget,
    RouteNames.engineeringProjectLibrary,
    RouteNames.engineeringSupport,
    RouteNames.engineeringDisputes,
    RouteNames.engineeringSettings,
    RouteNames.engineeringNotificationSettings,
    RouteNames.engineeringSecurity,
  };

  /// Strictly filters [requests] to Engineering Services only — never mixes
  /// Real Estate or Appliances & Decor data.
  static List<BuyerRequestEntity> filterEngineeringRequests(
    List<BuyerRequestEntity> requests,
  ) {
    return requests.where((req) {
      final normalized = MapCategoryRegistry.normalizeSlug(req.sectionSlug);
      return normalized == sectionSlug;
    }).toList();
  }

  /// Classifies a real backend [BuyerRequestEntity] into the Buyer 8-status model.
  static EngineeringBuyerRequestBucket classifyBuyerRequest(
    BuyerRequestEntity request,
  ) {
    final status = request.status.toUpperCase().trim();
    if (status == 'CANCELLED' || status == 'CANCELED' || status == 'EXPIRED') {
      return EngineeringBuyerRequestBucket.cancelled;
    }
    if (status == 'COMPLETED' || status == 'CLOSED' || status == 'DONE') {
      return EngineeringBuyerRequestBucket.completed;
    }
    if (status == 'IN_PROGRESS' ||
        status == 'ACTIVE_PROJECT' ||
        status == 'FULFILLING') {
      return EngineeringBuyerRequestBucket.inProgress;
    }
    if (status == 'ACCEPTED') {
      return EngineeringBuyerRequestBucket.accepted;
    }
    if (status == 'PENDING_APPROVAL' || status == 'AWAITING_APPROVAL') {
      return EngineeringBuyerRequestBucket.pendingApproval;
    }
    if (status == 'NEGOTIATING' ||
        status == 'COUNTER_OFFERED' ||
        status == 'IN_NEGOTIATION') {
      return EngineeringBuyerRequestBucket.negotiations;
    }
    if (status == 'OFFERS_RECEIVED' ||
        status == 'QUOTED' ||
        request.offersCount > 0) {
      return EngineeringBuyerRequestBucket.receivedQuotes;
    }
    if (status == 'AWAITING_QUOTES' ||
        status == 'OPEN' ||
        status == 'PUBLISHED') {
      return EngineeringBuyerRequestBucket.awaitingQuotes;
    }
    return EngineeringBuyerRequestBucket.newRequests;
  }

  /// Classifies a real backend [BuyerRequestEntity] into the Seller 6-status model.
  static EngineeringSellerRequestBucket classifySellerRequest(
    BuyerRequestEntity request,
  ) {
    final status = request.status.toUpperCase().trim();
    if (status == 'REJECTED' ||
        status == 'EXPIRED' ||
        status == 'CANCELLED' ||
        status == 'CANCELED') {
      return EngineeringSellerRequestBucket.rejectedExpired;
    }
    if (status == 'ACCEPTED' ||
        status == 'IN_PROGRESS' ||
        status == 'COMPLETED' ||
        status == 'ACTIVE_PROJECT') {
      return EngineeringSellerRequestBucket.accepted;
    }
    if (status == 'NEGOTIATING' ||
        status == 'COUNTER_OFFERED' ||
        status == 'IN_NEGOTIATION') {
      return EngineeringSellerRequestBucket.negotiations;
    }
    if (status == 'QUOTED' ||
        status == 'OFFER_SUBMITTED' ||
        status == 'OFFERS_RECEIVED' ||
        request.offersCount > 0) {
      return EngineeringSellerRequestBucket.submittedQuotes;
    }
    if (status == 'NEEDS_QUOTATION' || status == 'AWAITING_QUOTES') {
      return EngineeringSellerRequestBucket.needsQuotation;
    }
    return EngineeringSellerRequestBucket.newRequests;
  }

  /// Applies optional Admin-configured tab visibility/ordering while strictly
  /// enforcing:
  /// 1. No Admin setting can bypass [AccountCapabilities] RBAC.
  /// 2. No Admin setting can expose unregistered routes.
  /// 3. Maximum 5 tabs (never a 6th tab).
  static List<NavigationItemConfig> resolveAdminSafeNavigationItems({
    required AccountCapabilities capabilities,
    required bool forceBuyerMode,
    List<String>? adminOrderedTabIds,
    Set<String>? adminDisabledTabIds,
  }) {
    final baseConfig = SectionNavigationRegistry.resolveConfig(
      sectionSlug,
      capabilities,
      forceBuyerMode: forceBuyerMode,
    );

    final validItems = baseConfig.items.where((item) {
      if (!registeredRoutes.contains(item.destination)) return false;
      if (item.requiresPermission &&
          !capabilities.hasCapability(item.requiredCapability)) {
        return false;
      }
      if (adminDisabledTabIds != null &&
          adminDisabledTabIds.contains(item.id)) {
        return false;
      }
      return true;
    }).toList();

    if (adminOrderedTabIds != null && adminOrderedTabIds.isNotEmpty) {
      final orderMap = <String, int>{};
      for (var i = 0; i < adminOrderedTabIds.length; i++) {
        orderMap[adminOrderedTabIds[i]] = i;
      }
      validItems.sort((a, b) {
        final oa = orderMap[a.id] ?? 999;
        final ob = orderMap[b.id] ?? 999;
        return oa.compareTo(ob);
      });
    }

    return validItems.take(5).toList();
  }
}
