import 'package:flutter/widgets.dart';

import 'package:market_space/core/security/token_provider.dart';
import 'package:market_space/core/routing/route_names.dart';

abstract class RouteGuard {
  Future<String?> evaluateRedirect(BuildContext context, String currentRoute);
}

/// Evaluates route access against live session authentication state and stored tokens.
class SessionRouteGuard implements RouteGuard {
  final TokenProvider tokenProvider;
  final bool Function()? isAuthenticatedProvider;

  /// Routes that require an authenticated session.
  static const Set<String> protectedRoutes = {
    RouteNames.favorites,
    RouteNames.activityHub,
    RouteNames.myActivity,
    RouteNames.globalNotifications,
    RouteNames.requestInspection,
    RouteNames.buildingMaterialsCart,
    RouteNames.buildingMaterialsCheckout,
    RouteNames.buildingMaterialsOrders,
    RouteNames.buildingMaterialsOrderDetail,
    RouteNames.buildingMaterialsNotifications,
    RouteNames.buildingMaterialsRfq,
    RouteNames.buildingMaterialsProjects,
    RouteNames.buildingMaterialsSellerDashboard,
    RouteNames.buildingMaterialsSellerProducts,
    RouteNames.buildingMaterialsSellerQuotations,
    RouteNames.buildingMaterialsSellerInventory,
    RouteNames.buildingMaterialsSellerFulfillment,
    RouteNames.fashionCart,
    RouteNames.homeServicesBookings,
    RouteNames.homeServicesFavorites,
    RouteNames.homeServicesNotifications,
    RouteNames.homeServicesBookingWizard,
    RouteNames.homeServicesBookingDetail,
    RouteNames.homeServicesTechnicianTracking,
    RouteNames.sellerVerification,
    RouteNames.sellerVerificationType,
    RouteNames.sellerVerificationInfo,
    RouteNames.sellerVerificationRequirements,
    RouteNames.sellerVerificationUpload,
    RouteNames.sellerVerificationReview,
    RouteNames.sellerVerificationSuccess,
    RouteNames.sellerVerificationTracking,
    RouteNames.sellerVerificationProfile,
    RouteNames.sellerVerificationUpgrade,
    RouteNames.sellerCenter,
    RouteNames.myOrders,
    RouteNames.sellerOrders,
    RouteNames.sellerSettings,
    RouteNames.sellerSettingsBusinessProfile,
    RouteNames.sellerSettingsPermissions,
    RouteNames.sellerSettingsNotifications,
    RouteNames.sellerSettingsCommunication,
    RouteNames.sellerSettingsSecurity,
    RouteNames.createListing,
    RouteNames.businessCenter,
    RouteNames.myMemberships,
    RouteNames.conversations,
    RouteNames.chatSettings,
    RouteNames.editAccount,
    RouteNames.accountSettings,
    RouteNames.accountSecurity,
    RouteNames.activeSessions,
    RouteNames.notificationSettings,
    RouteNames.deleteAccount,
    RouteNames.myRequests,
    RouteNames.inspectionAppointments,
    RouteNames.createLiveViewing,
    RouteNames.myLiveViewingBookings,
    RouteNames.supportTicket,
    RouteNames.submitComplaint,
    RouteNames.reportTechnicalProblem,
    RouteNames.mySupportRequests,
  };

  /// Authentication entry routes redirected away once authenticated.
  /// Excludes OTP verification & verification success so the in-progress
  /// verification flow transitions naturally to `VerificationSuccessPage`.
  static const Set<String> authEntryRoutes = {
    RouteNames.login,
    RouteNames.signUp,
  };

  /// All auth-flow routes that must never be used as post-login redirect targets.
  static const Set<String> _excludedRedirectPaths = {
    RouteNames.login,
    RouteNames.signUp,
    RouteNames.otpVerification,
    RouteNames.verificationSuccess,
  };

  SessionRouteGuard({
    required this.tokenProvider,
    this.isAuthenticatedProvider,
  });

  static bool isProtectedPath(String path) =>
      protectedRoutes.contains(path) ||
      path.startsWith('/home-services/buyer/') ||
      path.startsWith('${RouteNames.sellerCenter}/') ||
      path.startsWith('${RouteNames.mySupportRequests}/') ||
      path.startsWith('/seller/') ||
      path.startsWith('/building-materials/seller/') ||
      path.startsWith('${RouteNames.businessCenter}/') ||
      path.startsWith('${RouteNames.conversations}/') ||
      path.startsWith('/sections/');

  static bool isAuthEntryPath(String path) => authEntryRoutes.contains(path);

  /// Validates that [target] is a safe in-app redirect path and not an auth loop.
  static bool isSafeRedirectTarget(String? target) {
    if (target == null) return false;
    final trimmed = target.trim();
    if (!trimmed.startsWith('/') || trimmed.startsWith('//')) return false;
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null || parsed.path.isEmpty) return false;
    return !_excludedRedirectPaths.contains(parsed.path);
  }

  @override
  Future<String?> evaluateRedirect(
    BuildContext context,
    String currentRoute,
  ) async {
    final uri = Uri.tryParse(currentRoute);
    final path = uri?.path ?? currentRoute;
    final hasValidSession =
        isAuthenticatedProvider?.call() ?? await tokenProvider.hasValidToken();

    if (!hasValidSession && isProtectedPath(path)) {
      final encodedTarget = Uri.encodeComponent(currentRoute);
      return '${RouteNames.login}?redirect=$encodedTarget';
    }

    if (hasValidSession && isAuthEntryPath(path)) {
      final redirectParam = uri?.queryParameters['redirect'];
      if (isSafeRedirectTarget(redirectParam)) {
        return redirectParam!;
      }
      return RouteNames.root;
    }

    return null;
  }
}
