import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:market_space/app/app_localization.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/activity_hub/domain/entities/rfq_entity.dart';

/// Shared localization and formatting helpers for the Activity & Commerce Hub.
class ActivityHubL10n {
  static String formatPrice(
    double amount, {
    String currency = 'EGP',
    required bool isArabic,
  }) {
    final formatted = NumberFormat('#,##0.##').format(amount);
    if (currency.toUpperCase() == 'EGP') {
      return isArabic ? '$formatted ج.م' : '$formatted EGP';
    }
    return '$formatted $currency';
  }

  static bool isArabic(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'ar';

  static String hubTitle(BuildContext context, {bool isFavoritesOnly = false}) {
    final ar = isArabic(context);
    if (isFavoritesOnly) {
      return AppLocalization.of(context).activityTabFavorites;
    }
    return ar ? 'مركز النشاط' : 'Activity Hub';
  }

  static String roleLabel(BuildContext context, ActivityHubRoleMode mode) {
    final ar = isArabic(context);
    switch (mode) {
      case ActivityHubRoleMode.buyer:
        return ar ? 'مشتري' : 'Buyer';
      case ActivityHubRoleMode.seller:
        return ar ? 'بائع' : 'Seller';
    }
  }

  static String searchPlaceholder(BuildContext context) {
    return isArabic(context)
        ? 'ابحث برقم الطلب أو المنتج...'
        : 'Search by order # or product...';
  }

  static String statusFilterLabel(
    BuildContext context,
    ActivityStatusFilter filter,
  ) {
    final ar = isArabic(context);
    switch (filter) {
      case ActivityStatusFilter.all:
        return ar ? 'الكل' : 'All';
      case ActivityStatusFilter.active:
        return ar ? 'نشط' : 'Active';
      case ActivityStatusFilter.completed:
        return ar ? 'مكتمل' : 'Completed';
      case ActivityStatusFilter.cancelled:
        return ar ? 'ملغي' : 'Cancelled';
    }
  }

  static String tabLabel(
    BuildContext context,
    ActivityHubTab tab, {
    ActivityHubRoleMode roleMode = ActivityHubRoleMode.buyer,
  }) {
    final l10n = AppLocalization.of(context);
    final ar = isArabic(context);
    switch (tab) {
      case ActivityHubTab.cart:
        if (roleMode == ActivityHubRoleMode.seller) {
          return ar ? 'الطلبات' : 'Orders';
        }
        return ar ? 'السلة' : 'Cart';
      case ActivityHubTab.bookings:
        return ar ? 'الحجوزات' : 'Reservations';
      case ActivityHubTab.rfq:
        return ar ? 'طلبات التسعير' : 'Price Requests';
      case ActivityHubTab.favorites:
        return l10n.activityTabFavorites;
      case ActivityHubTab.purchaseRequests:
        return ar ? 'المفاوضات' : 'Negotiations';
    }
  }

  static String chatActionLabel(BuildContext context) =>
      isArabic(context) ? 'المحادثة' : 'Chat';

  static String filterSheetTitle(BuildContext context) =>
      isArabic(context) ? 'تصفية حسب الحالة' : 'Filter by Status';

  static String resetFiltersLabel(BuildContext context) =>
      isArabic(context) ? 'إعادة تعيين الفلاتر' : 'Reset Filters';

  static String noMatchingResultsTitle(BuildContext context) =>
      isArabic(context) ? 'لا توجد نتائج مطابقة' : 'No matching results';

  static String noMatchingResultsMessage(BuildContext context) =>
      isArabic(context)
          ? 'جرب تعديل البحث أو إزالة الفلاتر الحالية.'
          : 'Try adjusting your search or clearing active filters.';

  static String compactSectorLabel(
    BuildContext context,
    MarketplaceSectorCategory sector,
  ) {
    final ar = isArabic(context);
    switch (sector) {
      case MarketplaceSectorCategory.all:
        return ar ? 'الكل' : 'All';
      case MarketplaceSectorCategory.buildingMaterials:
        return ar ? 'مواد البناء' : 'Building Materials';
      case MarketplaceSectorCategory.carsMaintenance:
        return ar ? 'السيارات' : 'Cars';
      case MarketplaceSectorCategory.realEstate:
        return ar ? 'العقارات' : 'Real Estate';
      case MarketplaceSectorCategory.servicesEngineering:
        return ar ? 'الخدمات' : 'Services';
      case MarketplaceSectorCategory.homeAppliances:
        return ar ? 'الأجهزة' : 'Appliances';
      case MarketplaceSectorCategory.fashionAccessories:
        return ar ? 'الأزياء' : 'Fashion';
    }
  }

  static String sectorLabel(
    BuildContext context,
    MarketplaceSectorCategory sector,
  ) {
    final l10n = AppLocalization.of(context);
    switch (sector) {
      case MarketplaceSectorCategory.all:
        return l10n.activityFilterAll;
      case MarketplaceSectorCategory.realEstate:
        return l10n.favoritesSectorRealEstate;
      case MarketplaceSectorCategory.carsMaintenance:
        return l10n.favoritesSectorCars;
      case MarketplaceSectorCategory.servicesEngineering:
        return l10n.favoritesSectorServices;
      case MarketplaceSectorCategory.buildingMaterials:
        return l10n.favoritesSectorBuildingMaterials;
      case MarketplaceSectorCategory.homeAppliances:
        return l10n.favoritesSectorAppliances;
      case MarketplaceSectorCategory.fashionAccessories:
        return l10n.favoritesSectorFashion;
    }
  }

  static String bookingCategoryLabel(
    BuildContext context,
    BookingCategory category,
  ) {
    final l10n = AppLocalization.of(context);
    switch (category) {
      case BookingCategory.realEstate:
        return l10n.bookingsFilterRealEstate;
      case BookingCategory.carsMaintenance:
        return l10n.bookingsFilterCars;
      case BookingCategory.servicesEngineering:
        return l10n.bookingsFilterServices;
    }
  }

  static String bookingTypeLabel(BuildContext context, BookingType type) {
    final l10n = AppLocalization.of(context);
    switch (type) {
      case BookingType.propertyViewing:
        return l10n.bookingsTypePropertyViewing;
      case BookingType.propertyInspection:
        return l10n.bookingsTypePropertyInspection;
      case BookingType.agentContact:
        return l10n.bookingsTypeAgentContact;
      case BookingType.vehicleInspection:
        return l10n.bookingsTypeVehicleInspection;
      case BookingType.maintenanceBooking:
        return l10n.bookingsTypeMaintenance;
      case BookingType.serviceCenter:
        return l10n.bookingsTypeServiceCenter;
      case BookingType.plumbing:
        return l10n.bookingsTypePlumbing;
      case BookingType.electricity:
        return l10n.bookingsTypeElectricity;
      case BookingType.airConditioning:
        return l10n.bookingsTypeAc;
      case BookingType.construction:
        return l10n.bookingsTypeConstruction;
      case BookingType.engineering:
        return l10n.bookingsTypeEngineering;
    }
  }

  static String bookingStatusLabel(BuildContext context, BookingStatus status) {
    final l10n = AppLocalization.of(context);
    switch (status) {
      case BookingStatus.pending:
        return l10n.bookingsStatusPending;
      case BookingStatus.confirmed:
        return l10n.bookingsStatusConfirmed;
      case BookingStatus.rejected:
        return l10n.bookingsStatusRejected;
      case BookingStatus.cancelled:
        return l10n.bookingsStatusCancelled;
      case BookingStatus.completed:
        return l10n.bookingsStatusCompleted;
      case BookingStatus.unknown:
        return l10n.bookingsStatusUnknown;
    }
  }

  static String rfqStatusLabel(BuildContext context, RfqStatus status) {
    final l10n = AppLocalization.of(context);
    switch (status) {
      case RfqStatus.draft:
        return l10n.rfqStatusDraft;
      case RfqStatus.submitted:
        return l10n.rfqStatusSubmitted;
      case RfqStatus.underReview:
        return l10n.rfqStatusUnderReview;
      case RfqStatus.quoted:
        return l10n.rfqStatusQuoted;
      case RfqStatus.accepted:
        return l10n.rfqStatusAccepted;
      case RfqStatus.rejected:
        return l10n.rfqStatusRejected;
      case RfqStatus.closed:
        return l10n.rfqStatusClosed;
      case RfqStatus.unknown:
        return l10n.bookingsStatusUnknown;
    }
  }
}
