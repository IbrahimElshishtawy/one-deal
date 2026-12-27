/// Validates and resolves internal GoRouter destinations from push notification
/// payloads. Never trusts arbitrary external URLs or unvalidated paths.
class NotificationNavigationService {
  static const Set<String> _validSections = {
    'real-estate',
    'home-appliances',
    'services',
    'building-materials',
    'cars',
    'fashion',
  };

  static const Set<String> _allowedPrefixes = {
    '/notifications',
    '/orders/',
    '/transactions/',
    '/chat/',
    '/listings/',
    '/seller/listings/',
    '/offers/',
    '/buyer-requests/',
    '/support/tickets/',
    '/viewings/',
    '/bookings/',
    '/rfq/',
    '/payments/',
    '/settings/security',
    '/sections/',
  };

  static const Set<String> _publicPrefixes = {
    '/listings/',
    '/sections/',
  };

  static final RegExp _safePathPattern = RegExp(r'^/[a-zA-Z0-9/_\-]+$');

  /// Resolves a validated internal route path from a notification data payload.
  /// Returns `null` if the payload does not contain a valid, safe destination.
  String? resolveRoute(
    Map<String, dynamic> payload, {
    required bool isAuthenticated,
  }) {
    final rawCandidate = _extractCandidateRoute(payload);
    if (rawCandidate == null || rawCandidate.isEmpty) {
      return isAuthenticated ? '/notifications' : '/login';
    }

    // Reject external URLs, schemes, query injection, or path traversal.
    if (rawCandidate.contains('://') ||
        rawCandidate.contains('..') ||
        rawCandidate.contains('?') ||
        rawCandidate.contains('#') ||
        !_safePathPattern.hasMatch(rawCandidate)) {
      return isAuthenticated ? '/notifications' : null;
    }

    final isAllowed = _allowedPrefixes.any(
      (prefix) => rawCandidate == prefix || rawCandidate.startsWith(prefix),
    );
    if (!isAllowed) {
      return isAuthenticated ? '/notifications' : null;
    }

    if (rawCandidate.startsWith('/sections/')) {
      final segments = rawCandidate.split('/');
      if (segments.length < 3 || !_validSections.contains(segments[2])) {
        return isAuthenticated ? '/notifications' : null;
      }
    }

    final isPublic = _publicPrefixes.any(
      (prefix) => rawCandidate.startsWith(prefix),
    );
    if (!isPublic && !isAuthenticated) {
      return '/login';
    }

    return rawCandidate;
  }

  String? _extractCandidateRoute(Map<String, dynamic> payload) {
    final explicit = (payload['deepLink'] ?? payload['actionUrl'])?.toString().trim();
    if (explicit != null && explicit.isNotEmpty) {
      return explicit;
    }

    final entityType = payload['entityType']?.toString().toLowerCase().trim();
    final entityId = payload['entityId']?.toString().trim();
    final sectionSlug = payload['sectionSlug']?.toString().trim();

    if (entityType == null || entityId == null || entityId.isEmpty) {
      return null;
    }

    switch (entityType) {
      case 'order':
        return '/orders/$entityId';
      case 'transaction':
        return '/transactions/$entityId';
      case 'chat':
      case 'conversation':
        return '/chat/$entityId';
      case 'listing':
        return '/listings/$entityId';
      case 'offer':
        return '/offers/$entityId';
      case 'buyer_request':
        if (sectionSlug != null && _validSections.contains(sectionSlug)) {
          return '/sections/$sectionSlug/requests/$entityId';
        }
        return '/buyer-requests/$entityId';
      case 'support_ticket':
      case 'ticket':
        return '/support/tickets/$entityId';
      case 'viewing':
        return '/viewings/$entityId';
      case 'booking':
        return '/bookings/$entityId';
      case 'rfq':
        return '/rfq/$entityId';
      case 'payment':
        return '/payments/$entityId';
      default:
        return null;
    }
  }
}
