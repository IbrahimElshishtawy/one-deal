import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/navigation/context/context_navigation_models.dart';
import 'package:market_space/core/navigation/context/context_navigation_resolver.dart';
import 'package:market_space/core/providers/core_providers.dart';

/// Reactive Context-Aware Navigation provider.
/// Re-evaluates automatically whenever route location or auth session changes.
final contextNavigationProvider = Provider.autoDispose
    .family<ResolvedNavigationConfig, String>((ref, location) {
  final session = ref.watch(sessionProvider);
  final isAuthenticated = session.isAuthenticated;

  final pageType = ContextNavigationResolver.classifyPageType(location);
  final sectionSlug = ContextNavigationResolver.detectSectionSlug(location);

  final role = !isAuthenticated
      ? NavigationUserRole.guest
      : (pageType == NavigationPageType.sellerDashboard
          ? NavigationUserRole.seller
          : NavigationUserRole.customer);

  return ContextNavigationResolver.resolve(
    NavigationContext(
      location: location,
      pageType: pageType,
      sectionSlug: sectionSlug,
      role: role,
      isAuthenticated: isAuthenticated,
    ),
  );
});
