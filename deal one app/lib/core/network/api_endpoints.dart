/// Authoritative API endpoint paths discovered and verified from OpenAPI 3.0 specification.
/// All paths are relative to the validated API global prefix (e.g. `/api/v1`).
class ApiEndpoints {
  // Health probes (Excluded from global prefix in server, resolved at origin root)
  static const String healthLive = '/health/live';
  static const String healthReady = '/health/ready';

  // App Update Policy (Public, pre-auth)
  static const String appUpdatePolicy = '/app-update/policy';

  // Dynamic CMS: Welcome Screen, Onboarding, Home Widget Builder & Auth Policy
  static const String welcomeScreen = '/welcome-screen';
  static String welcomeScreenComponent(String componentId) =>
      '/welcome-screen/components/$componentId';
  static const String onboardingPublished = '/onboarding/published';
  static const String homeConfig = '/home/config';
  static const String homeShortcuts = '/home/shortcuts';
  static const String homeBanners = '/home/banners';
  static String homeWidgetData(String widgetKey) => '/home/widgets/$widgetKey';
  static const String authPublicPolicy = '/auth/policy/public';

  // Advanced Category-Specific Filtering & Search
  static const String filtersConfig = '/filters/config';
  static const String listingsSearch = '/listings/search';
  static const String savedSearches = '/filters/saved-searches';
  static String savedSearchById(String id) => '/filters/saved-searches/$id';

  // Purchase & Reservation Requests
  static const String purchaseRequests = '/purchase-requests';
  static const String myPurchaseRequests = '/purchase-requests/my';
  static const String sellerPurchaseRequests = '/purchase-requests/seller';
  static String respondPurchaseRequest(String id) =>
      '/purchase-requests/$id/respond';
  static String cancelPurchaseRequest(String id) =>
      '/purchase-requests/$id/cancel';

  // Authentication & Sessions
  static const String sendOtp = '/auth/otp/send';
  static const String resendOtp = '/auth/otp/resend';
  static const String otpStatus = '/auth/otp/status';
  static const String verifyOtp = '/auth/otp/verify';
  static const String login = '/auth/login';
  static const String setPassword = '/auth/password/set';
  static const String changePassword = '/auth/password/change';
  static const String forgotPassword = '/auth/password/forgot';
  static const String resetPassword = '/auth/password/reset';
  static const String refreshToken = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String authMe = '/auth/me';
  static const String requestEmailVerification =
      '/auth/email/verification/request';
  static const String resendEmailVerification =
      '/auth/email/verification/resend';
  static const String verifyEmail = '/auth/email/verify';
  static const String devGuestLogin = '/auth/dev-guest';
  static const String activeSessions = '/auth/sessions';
  static String sessionById(String id) => '/auth/sessions/$id';
  static const String terminateOtherSessions =
      '/auth/sessions/terminate-others';
  static const String terminateAllSessions = '/auth/sessions/terminate-all';

  // Users
  static const String userMe = '/users/me';
  static const String userSettings = '/users/me/settings';
  static const String userNotificationPreferences =
      '/users/me/notifications/preferences';
  static const String userDeletionEligibility =
      '/users/me/deletion-eligibility';
  static const String userDeleteAccount = '/users/me/delete-account';

  // Support & Legal
  static const String supportFaq = '/support/faq';
  static const String supportTickets = '/support/tickets';
  static String supportTicketById(String id) => '/support/tickets/$id';
  static String supportTicketMessages(String id) =>
      '/support/tickets/$id/messages';
  static String supportTicketClose(String id) => '/support/tickets/$id/close';
  static const String legalTerms = '/legal/terms';
  static const String legalPrivacy = '/legal/privacy';

  // Accounts & Multi-tenancy
  static const String accounts = '/accounts';
  static const String myAccounts = '/accounts/my-accounts';
  static String accountById(String id) => '/accounts/$id';
  static String accountBranches(String id) => '/accounts/$id/branches';
  static String accountBranchDetail(String id, String branchId) =>
      '/accounts/$id/branches/$branchId';
  static String accountMembers(String id) => '/accounts/$id/members';
  static String inviteMember(String id) => '/accounts/$id/members/invite';
  static String removeMember(String id, String userId) =>
      '/accounts/$id/members/$userId';
  static String accountServiceAreas(String id) =>
      '/accounts/$id/service-areas';
  static String accountServiceAreaDetail(String id, String serviceAreaId) =>
      '/accounts/$id/service-areas/$serviceAreaId';
  static String accountVerifications(String id) =>
      '/accounts/$id/verifications';

  // Seller Verification & Business Upgrade
  static const String sellerApplicationRequirements =
      '/seller-applications/requirements';
  static const String sellerApplications = '/seller-applications';
  static const String sellerApplicationMe = '/seller-applications/me';
  static const String sellerApplicationMeCorrections =
      '/seller-applications/me/corrections';
  static const String sellerApplicationMeHistory =
      '/seller-applications/me/history';
  static const String sellerApplicationMeDocumentUploadUrl =
      '/seller-applications/me/documents/upload-url';
  static const String sellerApplicationMeDocuments =
      '/seller-applications/me/documents';
  static String sellerApplicationMeDocumentReplace(String documentId) =>
      '/seller-applications/me/documents/$documentId/replace';
  static String sellerApplicationMeDocumentAccess(String documentId) =>
      '/seller-applications/me/documents/$documentId/access';
  static String sellerApplicationMeDocumentDelete(String documentId) =>
      '/seller-applications/me/documents/$documentId';
  static const String sellerApplicationMeSubmit =
      '/seller-applications/me/submit';
  static const String sellerApplicationMeDevApprove =
      '/seller-applications/me/dev-approve';
  static const String sellerApplicationMeResubmit =
      '/seller-applications/me/resubmit';
  static const String sellerApplicationMeWithdraw =
      '/seller-applications/me/withdraw';
  static const String sellerApplicationMeRenew =
      '/seller-applications/me/renew';
  static const String sellerCategoryPermissionsMe =
      '/seller-applications/me/category-permissions';
  static const String sellerCategoryPermissionsRequest =
      '/seller-applications/me/category-permissions/request';

  // Seller Center (Verified Sellers Only)
  static const String sellerCenterDashboard = '/seller-center/dashboard';
  static const String sellerCenterListings = '/seller-center/listings';
  static const String sellerCenterListingsStats = '/seller-center/listings/stats';
  static const String sellerCenterListingsBulk = '/seller-center/listings/bulk';
  static String sellerCenterListingDetail(String id) =>
      '/seller-center/listings/$id';
  static String sellerCenterListingWorkspace(String id) =>
      '/seller-center/listings/$id/workspace';
  static String sellerCenterListingInterested(String id) =>
      '/seller-center/listings/$id/interested';
  static String sellerCenterListingOutreach(String id) =>
      '/seller-center/listings/$id/outreach';
  static String sellerCenterListingCloseDeal(String id) =>
      '/seller-center/listings/$id/close-deal';
  static String listingComments(String id) => '/listings/$id/comments';
  static String listingCommentById(String listingId, String commentId) =>
      '/listings/$listingId/comments/$commentId';
  static String listingCommentReply(String listingId, String commentId) =>
      '/listings/$listingId/comments/$commentId/reply';
  static String listingCommentPin(String listingId, String commentId) =>
      '/listings/$listingId/comments/$commentId/pin';
  static String listingReviews(String id) => '/listings/$id/reviews';
  static String listingReviewEligibility(String id) =>
      '/listings/$id/reviews/eligibility';
  static String listingReviewReply(String listingId, String reviewId) =>
      '/listings/$listingId/reviews/$reviewId/reply';
  static String sellerCenterListingAnalytics(String id) =>
      '/seller-center/listings/$id/analytics';
  static String sellerCenterListingDuplicate(String id) =>
      '/seller-center/listings/$id/duplicate';
  static String sellerCenterListingRenew(String id) =>
      '/seller-center/listings/$id/renew';
  static const String sellerCenterInteractions = '/seller-center/interactions';
  static const String sellerCenterConversations =
      '/seller-center/conversations';
  static const String sellerCenterDeals = '/seller-center/deals';
  static String sellerCenterDealById(String id) => '/seller-center/deals/$id';
  static const String sellerCenterAnalytics = '/seller-center/analytics';

  // Seller Settings & Business Management
  static const String sellerSettingsBusinessProfile =
      '/seller-settings/business-profile';
  static const String sellerSettingsCategorySettings =
      '/seller-settings/business-profile/category-settings';
  static const String sellerSettingsNotifications =
      '/seller-settings/notifications';
  static const String sellerSettingsCommunication =
      '/seller-settings/communication';
  static const String sellerSettingsAccountClosure =
      '/seller-settings/account-closure';
  static const String authSessions = '/auth/sessions';
  static String authSessionById(String id) => '/auth/sessions/$id';
  static const String authTerminateAllSessions = '/auth/sessions/terminate-all';
  static const String authChangePassword = '/auth/password/change';
  static const String sellerApplicationDashboard =
      '/seller-applications/dashboard';
  static const String sellerBusinessUpgrade =
      '/seller-applications/me/business-upgrade';
  static const String sellerBusinessUpgradeSubmit =
      '/seller-applications/me/business-upgrade/submit';
  static const String sellerBusinessUpgradeResubmit =
      '/seller-applications/me/business-upgrade/resubmit';

  // Categories & Dynamic Attributes
  static const String categories = '/categories';
  static String categoryBySlug(String slug) => '/categories/$slug';
  static String categoryFields(String slug) => '/categories/$slug/fields';

  // Geographic Locations
  static const String governorates = '/locations/governorates';
  static String cityAreas(int cityId) => '/locations/cities/$cityId/areas';

  // Listings Lifecycle & Contact Reveal
  static const String listings = '/listings';
  static const String batchPrices = '/listings/prices/batch';
  static const String home = '/home';
  static const String homeFeatured = '/home/featured';
  static const String homeLatest = '/home/latest';
  static const String homeRecommended = '/home/recommended';
  static const String homeCategories = '/home/categories';
  static String homeSection(String slug) => '/home/sections/$slug';
  static String listingDetails(String id) => '/listings/$id';
  static String listingAvailability(String id) => '/listings/$id/availability';
  static String listingStatus(String id) => '/listings/$id/status';
  static String submitForModeration(String id) => '/listings/$id/submit';
  static String contactSeller(String id) => '/listings/$id/contact';
  static String revealContact(String id) => '/listings/$id/reveal-contact';

  // Search
  static const String search = '/search';
  static const String searchSuggestions = '/search/suggestions';

  // Favorites & Buyer Journey
  static const String favorites = '/favorites';
  static const String favoritesSummary = '/favorites/summary';
  static const String favoriteCollections = '/favorites/collections';
  static String favoriteCollectionById(String collectionId) =>
      '/favorites/collections/$collectionId';
  static String favoriteCollectionItems(String collectionId) =>
      '/favorites/collections/$collectionId/items';
  static String favoriteCollectionItem(String collectionId, String listingId) =>
      '/favorites/collections/$collectionId/items/$listingId';
  static const String favoritesCompare = '/favorites/compare';
  static String favoriteItem(String listingId) => '/favorites/$listingId';
  static String listingFavoriteToggle(String listingId) =>
      '/listings/$listingId/favorite';
  static String favoriteStatus(String listingId) =>
      '/favorites/$listingId/status';
  static String favoriteInterest(String listingId) =>
      '/favorites/$listingId/interest';
  static String favoriteNote(String listingId) => '/favorites/$listingId/note';

  // Bookings & Appointments
  static const String bookings = '/bookings';
  static String bookingById(String id) => '/bookings/$id';
  static String bookingCancel(String id) => '/bookings/$id/cancel';
  static String bookingStatus(String id) => '/bookings/$id/status';

  // RFQ & Quotations
  static const String rfqs = '/rfqs';
  static String rfqById(String id) => '/rfqs/$id';
  static String rfqQuotations(String id) => '/rfqs/$id/quotations';
  static String quotationStatus(String id) => '/quotations/$id/status';

  // Cart (V1 Saved Basket)
  static const String cart = '/cart';
  static const String cartItems = '/cart/items';
  static String cartItem(String id) => '/cart/items/$id';

  // Media
  static const String imageUploadUrls = '/media/images/upload-url';
  static const String confirmUpload = '/media/confirm-upload';

  // Quotas
  static const String myQuotas = '/quotas/my-usage';

  // Trust & Safety / Reporting
  static const String reports = '/reports';

  // Conversations & Chat
  static const String conversations = '/conversations';
  static const String conversationsStream = '/conversations/stream';
  static String conversationMessages(String id) => '/conversations/$id/messages';

  // Video Feed / Reels
  static const String videoFeed = '/video-feed';
  static const String videoUploadToken = '/media/video/upload-token';

  // Push Notifications & Inbox
  static const String notifications = '/notifications';
  static const String markAllNotificationsRead = '/notifications/read-all';
  static String markNotificationRead(String id) => '/notifications/$id/read';
  static const String deviceToken = '/notifications/device-token';

  // Admin: Settings, Verifications & Staff Management
  static const String adminSettings = '/admin/settings';
  static String adminSettingByKey(String key) => '/admin/settings/$key';
  static const String adminModerationVerifications =
      '/admin/moderation/verifications';
  static String adminModerationVerificationDecision(String id) =>
      '/admin/moderation/verifications/$id/decision';
  static const String adminStaffRoles = '/admin/staff/roles';
  static const String adminStaff = '/admin/staff';
  static String adminStaffById(String id) => '/admin/staff/$id';

  // Centralized Mobile Remote Config, Ad Placements, KB & Support Live Chat
  static const String appConfig = '/app-config';
  static String adPlacementSlot(String slotKey) => '/ad-placements/$slotKey';
  static String promotionalAdImpression(String id) =>
      '/ad-placements/promotional/$id/impression';
  static String promotionalAdClick(String id) =>
      '/ad-placements/promotional/$id/click';
  static const String knowledgeBase = '/knowledge-base';
  static const String supportChatSession = '/support-chat/session';
  static String supportChatMessages(String sessionId) =>
      '/support-chat/session/$sessionId/messages';

  // Live Property Viewings
  static const String viewings = '/viewings';
  static String viewingById(String id) => '/viewings/$id';
  static String viewingBook(String id) => '/viewings/$id/book';
  static String viewingBookings(String id) => '/viewings/$id/bookings';
  static String viewingReport(String id) => '/viewings/$id/report';
  static const String sellerViewings = '/seller/viewings';
  static const String myViewings = '/users/me/viewings';

  // Global Categories & Products Showcase
  static const String categoriesTree = '/categories/tree';
  static const String categoriesHomeSections = '/categories/home-sections';
  static String categoryChildren(String id) => '/categories/$id/children';
  static String categoryProducts(String id) => '/categories/$id/products';
  static const String productsFeatured = '/products/featured';
  static const String productsLatest = '/products/latest';
}
