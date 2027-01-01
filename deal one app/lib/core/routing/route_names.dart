class RouteNames {
  static const String root = '/';
  static const String welcome = '/welcome';
  static const String welcomeName = 'welcome';
  static const String realEstate = '/real-estate';
  static const String realEstateFavorites = '/real-estate/favorites';
  static const String realEstateOrders = '/real-estate/orders';
  static const String realEstateDetail = '/real-estate/detail';
  static const String scopedSectionFavorites =
      '/sections/:categorySlug/favorites';
  static const String scopedSectionOrders = '/sections/:categorySlug/orders';
  static String scopedFavoritesFor(String sectionSlug) =>
      sectionSlug == 'real-estate'
      ? realEstateFavorites
      : '/sections/$sectionSlug/favorites';
  static String scopedOrdersFor(String sectionSlug) =>
      sectionSlug == 'real-estate'
      ? realEstateOrders
      : '/sections/$sectionSlug/orders';
  static const String homeServices = '/home-services';
  static const String homeAppliances = '/home-appliances';
  static const String appliancesSellerStudio = '/home-appliances/seller-studio';
  static const String appliancesSellerStudioName = 'appliances_seller_studio';
  static const String appliancesPriceInventory =
      '/home-appliances/seller-studio/price-inventory';
  static const String appliancesPriceInventoryName =
      'appliances_price_inventory';
  static String appliancesSellerStudioTab(int tab) =>
      '$appliancesSellerStudio?tab=$tab';
  static const String appliancesAllStores = '/home-appliances/stores';
  static const String appliancesShopTheLook = '/home-appliances/shop-the-look';
  static const String spacePlannerHome = '/home-appliances/space-planner';
  static const String spacePlannerCreate =
      '/home-appliances/space-planner/create';
  static const String spacePlannerProject =
      '/home-appliances/space-planner/projects/:projectId';
  static String spacePlannerProjectFor(String projectId) =>
      '/home-appliances/space-planner/projects/$projectId';
  static const String appliancesSavedDesigns = '/home-appliances/saved-designs';
  static const String appliancesWarrantyInvoices =
      '/home-appliances/warranty-invoices';
  static const String appliancesReturns = '/home-appliances/returns';
  static const String appliancesRecentlyViewed =
      '/home-appliances/recently-viewed';
  static const String appliancesSupport = '/home-appliances/support';
  static const String appliancesCart = '/home-appliances/cart';
  static const String appliancesAllStoresName = 'appliances_all_stores';
  static const String appliancesStoreProfile =
      '/home-appliances/stores/:accountId';
  static const String appliancesStoreProfileName = 'appliances_store_profile';
  static String appliancesStoreProfileFor(String accountId) =>
      '/home-appliances/stores/$accountId';

  static const String globalStores = '/stores';
  static const String globalStoresName = 'global_stores';
  static const String departmentStores = '/stores/:sectionSlug';
  static const String departmentStoresName = 'department_stores';
  static String departmentStoresFor(String sectionSlug) =>
      '/stores/$sectionSlug';
  static const String departmentStoreProfile =
      '/stores/:sectionSlug/:accountId';
  static const String departmentStoreProfileName = 'department_store_profile';
  static const String sellerPublicProfile = '/sellers/:sellerId';
  static const String sellerPublicProfileName = 'seller_public_profile';
  static String sellerPublicProfileFor(String sellerId) => '/sellers/$sellerId';
  static String departmentStoreProfileFor(
    String sectionSlug,
    String accountId,
  ) => '/stores/$sectionSlug/$accountId';
  static const String applianceCategoryListing = '/home-appliances/category';
  static const String buildingMaterials = '/building-materials';
  static const String steelRebarListing = '/building-materials/steel-rebar';
  static const String buildingMaterialCategoryDetail =
      '/building-materials/category-detail';
  static const String buildingMaterialsCategories =
      '/building-materials/categories';
  static const String buildingMaterialsCart = '/building-materials/cart';
  static const String buildingMaterialsCheckout =
      '/building-materials/checkout';
  static const String buildingMaterialsOrders = '/building-materials/orders';
  static const String buildingMaterialsOrderDetail =
      '/building-materials/orders/detail';
  static const String buildingMaterialsNotifications =
      '/building-materials/notifications';
  static const String buildingMaterialsProductDetail =
      '/building-materials/product-detail';
  static const String buildingMaterialsRfq = '/building-materials/rfq';
  static const String buildingMaterialsSuppliers =
      '/building-materials/suppliers';
  static const String buildingMaterialsMap = '/building-materials/map';
  static const String buildingMaterialsProjects =
      '/building-materials/projects';
  static const String buildingMaterialsSellerDashboard =
      '/building-materials/seller/dashboard';
  static const String buildingMaterialsSellerProducts =
      '/building-materials/seller/products';
  static const String buildingMaterialsSellerQuotations =
      '/building-materials/seller/quotations';
  static const String buildingMaterialsSellerInventory =
      '/building-materials/seller/inventory';
  static const String buildingMaterialsSellerFulfillment =
      '/building-materials/seller/fulfillment';
  static const String bmBuyerProfile = '/building-materials/buyer/profile';
  static const String bmBuyerProjectLocations =
      '/building-materials/buyer/project-locations';
  static const String bmBuyerSavedSuppliers =
      '/building-materials/buyer/saved-suppliers';
  static const String bmBuyerFavorites = '/building-materials/buyer/favorites';
  static const String bmBuyerPurchaseHistory =
      '/building-materials/buyer/purchase-history';
  static const String bmBuyerPurchaseRequests =
      '/building-materials/buyer/purchase-requests';
  static const String bmBuyerReceivedQuotations =
      '/building-materials/buyer/received-quotations';
  static const String bmBuyerQuotationsComparison =
      '/building-materials/buyer/quotations-comparison';
  static const String bmBuyerInvoicesDocuments =
      '/building-materials/buyer/invoices-documents';
  static const String bmBuyerPaymentsBalances =
      '/building-materials/buyer/payments-balances';
  static const String bmBuyerSupplyHistory =
      '/building-materials/buyer/supply-history';
  static const String bmBuyerMyProjects =
      '/building-materials/buyer/my-projects';
  static const String bmBuyerProjectBoq =
      '/building-materials/buyer/project-boq';
  static const String bmBuyerProjectBudget =
      '/building-materials/buyer/project-budget';
  static const String bmBuyerSupplySchedules =
      '/building-materials/buyer/supply-schedules';
  static const String bmBuyerMilestoneSupply =
      '/building-materials/buyer/milestone-supply';
  static const String bmBuyerPriceIndex =
      '/building-materials/buyer/price-index';
  static const String bmBuyerSupplierComparison =
      '/building-materials/buyer/supplier-comparison';
  static const String bmBuyerPriceHistory =
      '/building-materials/buyer/price-history';
  static const String bmBuyerSupportHelp =
      '/building-materials/buyer/support-help';
  static const String bmBuyerSectionSettings =
      '/building-materials/buyer/section-settings';
  static const String bmBuyerNotificationSettings =
      '/building-materials/buyer/notification-settings';
  static const String bmBuyerSwitchToSeller =
      '/building-materials/buyer/switch-to-seller';
  static const String acServiceDetail = '/home-services/ac-service-detail';
  static const String homeServicesCatalog = '/home-services/catalog';
  static const String homeServicesBookings = '/home-services/bookings';
  static const String homeServicesFavorites = '/home-services/favorites';
  static const String homeServicesNotifications =
      '/home-services/notifications';
  static const String homeServiceDetail = '/home-services/service-detail';
  static const String homeServiceProviderDetail =
      '/home-services/provider-detail';
  static const String homeServicesBookingWizard = '/home-services/book';
  static const String homeServicesBookingDetail =
      '/home-services/booking-detail';
  static const String homeServicesTechnicianTracking =
      '/home-services/tracking';
  // Engineering Services Navigation & Deep Links
  static const String engineeringSearch = '/home-services/search';
  static const String engineeringMyRequests = '/home-services/requests';
  static const String engineeringConsultations = '/home-services/consultations';
  static const String engineeringConsultationDetail =
      '/home-services/consultations/:consultationId';
  static const String engineeringRequestDetail =
      '/home-services/requests/:requestId';
  static const String engineeringQuoteDetail =
      '/home-services/quotes/:requestId';
  static const String engineeringProjectDetail =
      '/home-services/projects/:projectId';
  static const String engineeringConversations = '/home-services/conversations';
  static const String engineeringSellerDashboard =
      '/home-services/seller/dashboard';
  static const String engineeringSellerServices =
      '/home-services/seller/services';
  static const String engineeringSellerRequests =
      '/home-services/seller/requests';
  static const String engineeringSellerConversations =
      '/home-services/seller/conversations';
  static const String engineeringSellerProjects =
      '/home-services/seller/projects';

  // Engineering Services — Dedicated Buyer Hub Routes (Section-Isolated)
  static const String engineeringProfile = '/home-services/buyer/profile';
  static const String engineeringSavedLocations =
      '/home-services/buyer/locations';
  static const String engineeringFavorites = '/home-services/buyer/favorites';
  static const String engineeringTransactions =
      '/home-services/buyer/transactions';
  static const String engineeringProjects = '/home-services/buyer/projects';
  static const String engineeringAppointments =
      '/home-services/buyer/appointments';
  static const String engineeringDocuments = '/home-services/buyer/documents';
  static const String engineeringComparison = '/home-services/buyer/comparison';
  static const String engineeringReviews = '/home-services/buyer/reviews';
  static const String engineeringProjectBudget =
      '/home-services/buyer/projects/budget';
  static const String engineeringProjectLibrary =
      '/home-services/buyer/projects/library';
  static const String engineeringSupport = '/home-services/buyer/support';
  static const String engineeringDisputes = '/home-services/buyer/disputes';
  static const String engineeringSettings = '/home-services/buyer/settings';
  static const String engineeringNotificationSettings =
      '/home-services/buyer/notifications/settings';
  static const String engineeringSecurity = '/home-services/buyer/security';
  static const String engineeringCategoryDetail =
      '/home-services/category/:slug';

  static String engineeringCategoryDetailFor(
    String slug, {
    String? nameAr,
    String? nameEn,
  }) {
    final query = <String, String>{
      if (nameAr != null && nameAr.isNotEmpty) 'nameAr': nameAr,
      if (nameEn != null && nameEn.isNotEmpty) 'nameEn': nameEn,
    };
    final uri = Uri(
      path: '/home-services/category/${Uri.encodeComponent(slug)}',
      queryParameters: query.isEmpty ? null : query,
    );
    return uri.toString();
  }

  static String engineeringProjectBudgetFor(String projectId) =>
      '$engineeringProjectBudget?projectId=${Uri.encodeQueryComponent(projectId)}';

  static String engineeringProjectLibraryFor(String projectId) =>
      '$engineeringProjectLibrary?projectId=${Uri.encodeQueryComponent(projectId)}';

  static String engineeringRequestDetailFor(String requestId) =>
      '/home-services/requests/${Uri.encodeComponent(requestId)}';

  static String engineeringQuoteDetailFor(String requestId) =>
      '/home-services/quotes/${Uri.encodeComponent(requestId)}';

  static String engineeringProjectDetailFor(String projectId) =>
      '/home-services/projects/${Uri.encodeComponent(projectId)}';

  static String engineeringConsultationDetailFor(String consultationId) =>
      '/home-services/consultations/${Uri.encodeComponent(consultationId)}';

  static const String cars = '/cars';
  static const String carsReels = '/cars/reels';
  static const String carsMaintenance = '/cars/maintenance';
  static const String carsMaintenanceRequestNew =
      '/cars/maintenance/request/new';
  static String carsMaintenanceRequestDetailFor(String requestId) =>
      '/cars/maintenance/requests/${Uri.encodeComponent(requestId)}';
  static const String carsActivities = '/cars/activities';
  static const String carsMap = '/cars/map';
  static const String carsGarage = '/cars/garage';
  static const String carsCompare = '/cars/compare';
  static const String carsDetail = '/cars/detail';
  static const String carsBrowse = '/cars/browse';
  static const String fashion = '/fashion';
  static const String fashionReels = '/fashion/reels';
  static const String fashionMap = '/fashion/map';
  static const String fashionOrders = '/fashion/orders';
  static const String fashionFavorites = '/fashion/favorites';
  static const String fashionDetail = '/fashion/detail';
  static const String fashionCart = '/fashion/cart';
  static const String fashionCategories = '/fashion/categories';

  static const String explore = '/explore';
  static const String myActivity = '/my-activity';
  static const String activityHub = '/activity-hub';
  static const String favorites = '/favorites';
  static const String compare = '/compare';
  static const String compareName = 'compare';
  static const String profile = '/profile';
  static const String editAccount = '/profile/edit';
  static const String myRequests = '/profile/requests';
  static const String inspectionAppointments = '/profile/inspections';
  static const String settings = '/settings';
  static const String accountSettings = '/settings/account';
  static const String accountSecurity = '/settings/security';
  static const String activeSessions = '/settings/sessions';
  static const String languageSettings = '/settings/language';
  static const String appearanceSettings = '/settings/appearance';
  static const String notificationSettings = '/settings/notifications';
  static const String deleteAccount = '/settings/delete-account';
  static const String helpCenter = '/support';
  static const String supportFaq = '/support/faq';
  static const String supportTicket = '/support/ticket';
  static const String submitComplaint = '/support/complaints/new';
  static const String reportTechnicalProblem = '/support/technical/new';
  static const String mySupportRequests = '/support/requests';
  static const String supportRequestDetails = '/support/requests/:id';
  static String supportRequestDetailsFor(String id) => '/support/requests/$id';
  static const String myRequestsName = 'my_requests';
  static const String inspectionAppointmentsName = 'inspection_appointments';
  static const String settingsName = 'settings';
  static const String accountSettingsName = 'account_settings';
  static const String accountSecurityName = 'account_security';
  static const String activeSessionsName = 'active_sessions';
  static const String languageSettingsName = 'language_settings';
  static const String appearanceSettingsName = 'appearance_settings';
  static const String notificationSettingsName = 'notification_settings';
  static const String deleteAccountName = 'delete_account';
  static const String helpCenterName = 'help_center';
  static const String supportFaqName = 'support_faq';
  static const String supportTicketName = 'support_ticket';
  static const String submitComplaintName = 'submit_complaint';
  static const String reportTechnicalProblemName = 'report_technical_problem';
  static const String mySupportRequestsName = 'my_support_requests';
  static const String supportRequestDetailsName = 'support_request_details';
  static const String conversations = '/conversations';
  static const String chatSettings = '/conversations/settings';
  static const String conversationChat = '/conversations/:id';
  static const String realEstateMap = '/real-estate/map';
  static const String activePreviews = '/real-estate/previews';
  static const String previewRoute = '/real-estate/previews/route';
  static const String requestInspection = '/real-estate/request-inspection';
  static const String inspectionSuccess = '/real-estate/inspection-success';
  static const String liveViewings = '/real-estate/live-viewings';
  static const String createLiveViewing = '/real-estate/live-viewings/create';
  static const String myLiveViewingBookings =
      '/real-estate/live-viewings/my-bookings';
  static const String liveViewingDetail = '/real-estate/live-viewings/:id';
  static String liveViewingDetailFor(String id) =>
      '/real-estate/live-viewings/$id';
  static const String editLiveViewing = '/real-estate/live-viewings/:id/edit';
  static String editLiveViewingFor(String id) =>
      '/real-estate/live-viewings/$id/edit';
  static const String categoryMap = '/map/:categorySlug';
  static String categoryMapFor(String slug) => '/map/$slug';
  static const String sectionCategories = '/categories/:categorySlug';
  static String sectionCategoriesFor(String slug) => '/categories/$slug';
  static const String categoryLanding = '/categories/view/:id';
  static String categoryLandingFor(String idOrSlug) =>
      '/categories/view/$idOrSlug';
  static const String sellerManagement = '/seller/:categorySlug/:mode';
  static String sellerManagementFor(String slug, String mode) =>
      '/seller/$slug/$mode';
  static const String createListing = '/listings/create';
  static String createListingFor(String slug, {String? listingKind}) {
    final params = <String, String>{'category': slug};
    if (listingKind != null && listingKind.isNotEmpty) {
      params['kind'] = listingKind;
    }
    return Uri(path: createListing, queryParameters: params).toString();
  }

  static String activityHubFor({required String tab, String? categorySlug}) {
    final params = <String, String>{'tab': tab};
    if (categorySlug != null && categorySlug.isNotEmpty) {
      params['category'] = categorySlug;
    }
    return Uri(path: activityHub, queryParameters: params).toString();
  }

  /// Returns true if [location] targets one of the 4 branches hosted inside
  /// GoRouter's [StatefulShellRoute] (`root`, `favorites`, `activityHub`, `profile`).
  ///
  /// Shell branch routes must be navigated via `context.go` / `context.goNamed`
  /// (never `push` / `pushNamed`) to avoid duplicate Navigator GlobalKey crashes.
  static bool isShellBranchLocation(String location) {
    final path = Uri.tryParse(location)?.path ?? location;
    return path == root ||
        path == favorites ||
        path == activityHub ||
        path == profile;
  }

  /// Returns true if [routeName] targets one of the 4 [StatefulShellRoute] branches.
  static bool isShellBranchName(String routeName) {
    return routeName == rootName ||
        routeName == favoritesName ||
        routeName == activityHubName ||
        routeName == profileName;
  }

  static const String realEstateGallery = '/real-estate/gallery/:id';
  static const String realEstateReels = '/real-estate/reels';
  static const String realEstateExplore = '/real-estate/explore';
  static const String realEstateDevelopers = '/real-estate/developers';
  static const String realEstateRecentlyViewed = '/real-estate/recently-viewed';
  static const String realEstateContracts = '/real-estate/contracts';
  static const String realEstateTransactions = '/real-estate/transactions';
  static const String realEstateSupport = '/real-estate/support';
  static String realEstateExploreFor({String? tab}) =>
      tab != null && tab.isNotEmpty
      ? '$realEstateExplore?tab=${Uri.encodeComponent(tab)}'
      : realEstateExplore;
  static const String search = '/search';
  static const String listingDetail = '/listings/:id';
  static String listingDetailFor(String id) => '/listings/$id';
  static const String onboarding = '/onboarding';
  static const String signUp = '/sign-up';
  static const String otpVerification = '/otp-verification';
  static const String verificationSuccess = '/verification-success';
  static const String accountBlocked = '/account-blocked';
  static const String terms = '/terms';
  static const String privacy = '/privacy';
  static const String login = '/login';
  static const String globalNotifications = '/notifications';
  static const String notFound = '/not-found';

  // Seller Verification & Business Upgrade Flow
  static const String sellerVerification = '/seller-verification';
  static const String sellerVerificationType = '/seller-verification/type';
  static const String sellerVerificationInfo = '/seller-verification/info';
  static const String sellerVerificationRequirements =
      '/seller-verification/requirements';
  static const String sellerVerificationUpload = '/seller-verification/upload';
  static const String sellerVerificationReview = '/seller-verification/review';
  static const String sellerVerificationSuccess =
      '/seller-verification/success';
  static const String sellerVerificationTracking =
      '/seller-verification/tracking';
  static const String sellerVerificationProfile =
      '/seller-verification/profile';
  static const String sellerVerificationUpgrade =
      '/seller-verification/upgrade';
  static const String sellerCenter = '/seller-center';
  static const String sellerAllProducts = '/seller-center/all-products';
  static const String sellerAllProductsName = 'seller_all_products';
  static String sellerCenterTabFor({
    required String sectionSlug,
    required int tab,
  }) => Uri(
    path: sellerCenter,
    queryParameters: {'section': sectionSlug, 'tab': '$tab'},
  ).toString();
  static String _normalizeSegment(String raw) =>
      raw.trim().replaceAll(RegExp(r'^/+|/+$'), '');

  static String sellerListingDetailFor(String id) =>
      '/seller-center/my-listings/${_normalizeSegment(id)}';
  static String sellerListingEditFor(String id, {bool resubmit = false}) =>
      '/seller-center/listings/${_normalizeSegment(id)}/edit${resubmit ? '?resubmit=true' : ''}';
  static String sellerListingMediaFor(String id) =>
      '/seller-center/listings/${_normalizeSegment(id)}/media';
  static String sellerListingViewingsFor(String id, {String? initialStatus}) =>
      Uri(
        path: '/seller-center/listings/${_normalizeSegment(id)}/viewings',
        queryParameters: initialStatus != null && initialStatus.isNotEmpty
            ? {'status': initialStatus}
            : null,
      ).toString();
  static const String sellerSettings = '/seller-center/settings';
  static const String sellerSettingsBusinessProfile =
      '/seller-center/settings/business-profile';
  static const String sellerSettingsPermissions =
      '/seller-center/settings/permissions';
  static const String sellerSettingsNotifications =
      '/seller-center/settings/notifications';
  static const String sellerSettingsCommunication =
      '/seller-center/settings/communication';
  static const String sellerSettingsSecurity =
      '/seller-center/settings/security';
  static const String myMemberships = '/memberships';
  static const String myMembershipsName = 'my_memberships';
  static const String sectionOnboarding = '/sections/:sectionSlug/onboarding';
  static const String sectionOnboardingName = 'section_onboarding';

  static String sectionOnboardingFor(String sectionSlug) =>
      '/sections/$sectionSlug/onboarding';
  static const String businessCenter = '/business-center';
  static const String businessCenterName = 'business_center';
  static const String businessActivityDetails =
      '/business-center/activities/:activityId';
  static const String businessActivityDetailsName = 'business_activity_details';

  static String businessActivityDetailsFor(String activityId) =>
      '/business-center/activities/$activityId';

  static const String searchName = 'search';
  static const String listingDetailName = 'listing_detail';
  static const String onboardingName = 'onboarding';
  static const String signUpName = 'sign_up';
  static const String otpVerificationName = 'otp_verification';
  static const String verificationSuccessName = 'verification_success';
  static const String accountBlockedName = 'account_blocked';
  static const String termsName = 'terms';
  static const String privacyName = 'privacy';
  static const String loginName = 'login';

  static const String rootName = 'root';
  static const String realEstateName = 'real_estate';
  static const String realEstateFavoritesName = 'real_estate_favorites';
  static const String realEstateOrdersName = 'real_estate_orders';
  static const String scopedSectionFavoritesName = 'scoped_section_favorites';
  static const String scopedSectionOrdersName = 'scoped_section_orders';
  static const String realEstateDetailName = 'real_estate_detail';
  static const String homeServicesName = 'home_services';
  static const String homeAppliancesName = 'home_appliances';
  static const String applianceCategoryListingName =
      'appliance_category_listing';
  static const String buildingMaterialsName = 'building_materials';
  static const String steelRebarListingName = 'steel_rebar_listing';
  static const String buildingMaterialCategoryDetailName =
      'building_material_category_detail';
  static const String buildingMaterialsCategoriesName =
      'building_materials_categories';
  static const String buildingMaterialsCartName = 'building_materials_cart';
  static const String buildingMaterialsCheckoutName =
      'building_materials_checkout';
  static const String buildingMaterialsOrdersName = 'building_materials_orders';
  static const String buildingMaterialsOrderDetailName =
      'building_materials_order_detail';
  static const String buildingMaterialsNotificationsName =
      'building_materials_notifications';
  static const String buildingMaterialsProductDetailName =
      'building_materials_product_detail';
  static const String buildingMaterialsRfqName = 'building_materials_rfq';
  static const String buildingMaterialsSuppliersName =
      'building_materials_suppliers';
  static const String buildingMaterialsMapName = 'building_materials_map';
  static const String buildingMaterialsProjectsName =
      'building_materials_projects';
  static const String buildingMaterialsSellerDashboardName =
      'building_materials_seller_dashboard';
  static const String buildingMaterialsSellerProductsName =
      'building_materials_seller_products';
  static const String buildingMaterialsSellerQuotationsName =
      'building_materials_seller_quotations';
  static const String buildingMaterialsSellerInventoryName =
      'building_materials_seller_inventory';
  static const String buildingMaterialsSellerFulfillmentName =
      'building_materials_seller_fulfillment';
  static const String acServiceDetailName = 'ac_service_detail';
  static const String homeServicesCatalogName = 'home_services_catalog';
  static const String homeServicesBookingsName = 'home_services_bookings';
  static const String homeServicesFavoritesName = 'home_services_favorites';
  static const String homeServicesNotificationsName =
      'home_services_notifications';
  static const String homeServiceDetailName = 'home_service_detail';
  static const String homeServiceProviderDetailName =
      'home_service_provider_detail';
  static const String homeServicesBookingWizardName =
      'home_services_booking_wizard';
  static const String homeServicesBookingDetailName =
      'home_services_booking_detail';
  static const String homeServicesTechnicianTrackingName =
      'home_services_technician_tracking';
  static const String engineeringSearchName = 'engineering_search';
  static const String engineeringMyRequestsName = 'engineering_my_requests';
  static const String engineeringConsultationsName =
      'engineering_consultations';
  static const String engineeringConsultationDetailName =
      'engineering_consultation_detail';
  static const String engineeringRequestDetailName =
      'engineering_request_detail';
  static const String engineeringQuoteDetailName = 'engineering_quote_detail';
  static const String engineeringProjectDetailName =
      'engineering_project_detail';
  static const String engineeringConversationsName =
      'engineering_conversations';
  static const String engineeringSellerDashboardName =
      'engineering_seller_dashboard';
  static const String engineeringSellerServicesName =
      'engineering_seller_services';
  static const String engineeringSellerRequestsName =
      'engineering_seller_requests';
  static const String engineeringSellerConversationsName =
      'engineering_seller_conversations';
  static const String engineeringSellerProjectsName =
      'engineering_seller_projects';
  static const String engineeringProfileName = 'engineering_profile';
  static const String engineeringSavedLocationsName =
      'engineering_saved_locations';
  static const String engineeringFavoritesName = 'engineering_favorites';
  static const String engineeringTransactionsName = 'engineering_transactions';
  static const String engineeringProjectsName = 'engineering_projects';
  static const String engineeringAppointmentsName = 'engineering_appointments';
  static const String engineeringDocumentsName = 'engineering_documents';
  static const String engineeringComparisonName = 'engineering_comparison';
  static const String engineeringReviewsName = 'engineering_reviews';
  static const String engineeringProjectBudgetName =
      'engineering_project_budget';
  static const String engineeringProjectLibraryName =
      'engineering_project_library';
  static const String engineeringSupportName = 'engineering_support';
  static const String engineeringDisputesName = 'engineering_disputes';
  static const String engineeringSettingsName = 'engineering_settings';
  static const String engineeringNotificationSettingsName =
      'engineering_notification_settings';
  static const String engineeringSecurityName = 'engineering_security';
  static const String engineeringCategoryDetailName =
      'engineering_category_detail';
  static const String carsName = 'cars';
  static const String carsDetailName = 'cars_detail';
  static const String carsBrowseName = 'cars_browse';
  static const String fashionName = 'fashion';
  static const String fashionDetailName = 'fashion_detail';
  static const String fashionCartName = 'fashion_cart';
  static const String fashionCategoriesName = 'fashion_categories';
  static const String fashionReelsName = 'fashion_reels';
  static const String fashionMapName = 'fashion_map';
  static const String fashionOrdersName = 'fashion_orders';
  static const String fashionFavoritesName = 'fashion_favorites';
  static const String exploreName = 'explore';
  static const String myActivityName = 'my_activity';
  static const String activityHubName = 'activity_hub';
  static const String favoritesName = 'favorites';
  static const String profileName = 'profile';
  static const String editAccountName = 'edit_account';
  static const String conversationsName = 'conversations';
  static const String chatSettingsName = 'chat_settings';
  static const String conversationChatName = 'conversation_chat';
  static const String realEstateMapName = 'real_estate_map';
  static const String activePreviewsName = 'active_previews';
  static const String previewRouteName = 'preview_route';
  static const String requestInspectionName = 'request_inspection';
  static const String inspectionSuccessName = 'inspection_success';
  static const String categoryMapName = 'category_map';
  static const String sectionCategoriesName = 'section_categories';
  static const String sellerManagementName = 'seller_management';
  static const String createListingName = 'create_listing';
  static const String realEstateGalleryName = 'real_estate_gallery';
  static const String realEstateReelsName = 'real_estate_reels';
  static const String realEstateExploreName = 'real_estate_explore';
  static const String globalNotificationsName = 'global_notifications';
  static const String notFoundName = 'not_found';

  static const String sellerVerificationName = 'seller_verification';
  static const String sellerVerificationTypeName = 'seller_verification_type';
  static const String sellerVerificationInfoName = 'seller_verification_info';
  static const String sellerVerificationRequirementsName =
      'seller_verification_requirements';
  static const String sellerVerificationUploadName =
      'seller_verification_upload';
  static const String sellerVerificationReviewName =
      'seller_verification_review';
  static const String sellerVerificationSuccessName =
      'seller_verification_success';
  static const String sellerVerificationTrackingName =
      'seller_verification_tracking';
  static const String sellerVerificationProfileName =
      'seller_verification_profile';
  static const String sellerVerificationUpgradeName =
      'seller_verification_upgrade';
  static const String sellerCenterName = 'seller_center';
  static const String sellerListingDetailName = 'seller_listing_detail';
  static const String sellerListingEditName = 'seller_listing_edit';
  static const String sellerListingWorkspaceEditName =
      'seller_listing_workspace_edit';
  static const String sellerListingMediaName = 'seller_listing_media';
  static const String sellerListingViewingsName = 'seller_listing_viewings';

  // Phase 17 — Enterprise Commerce Orders Routes
  static const String myOrders = '/orders';
  static const String myOrdersName = 'my_orders';
  static const String sellerOrders = '/seller/orders';
  static const String sellerOrdersName = 'seller_orders';

  // Unified Transaction Center Routes
  static const String buyerTransactionCenter = '/transactions/buyer';
  static const String buyerTransactionCenterName = 'buyer_transaction_center';
  static const String sellerTransactionCenter = '/transactions/seller';
  static const String sellerTransactionCenterName = 'seller_transaction_center';
  static const String transactionDetail = '/transactions/:transactionId';
  static const String transactionDetailName = 'transaction_detail';
  static String transactionDetailFor(String transactionId) =>
      '/transactions/$transactionId';
  static const String requestOffers =
      '/transactions/requests/:requestId/offers';
  static const String requestOffersName = 'request_offers';
}
