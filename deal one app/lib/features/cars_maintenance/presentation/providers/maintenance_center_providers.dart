import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';

Map<String, dynamic> _unwrapMap(dynamic raw) {
  if (raw is Map<String, dynamic>) {
    if (raw['data'] is Map<String, dynamic>) {
      return Map<String, dynamic>.from(raw['data'] as Map<String, dynamic>);
    }
    return Map<String, dynamic>.from(raw);
  }
  return const <String, dynamic>{};
}

List<Map<String, dynamic>> _unwrapList(dynamic raw) {
  if (raw is List) {
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }
  if (raw is Map<String, dynamic>) {
    final d = raw['data'] ?? raw['items'];
    if (d is List) {
      return d.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (d is Map<String, dynamic> && d['items'] is List) {
      return (d['items'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
  }
  return const <Map<String, dynamic>>[];
}

class MaintenanceHomeQuery {
  final String search;
  final String city;
  final bool authenticated;

  const MaintenanceHomeQuery({
    this.search = '',
    this.city = '',
    this.authenticated = false,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MaintenanceHomeQuery &&
          search == other.search &&
          city == other.city &&
          authenticated == other.authenticated;

  @override
  int get hashCode => Object.hash(search, city, authenticated);
}

final maintenanceSettingsProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  try {
    final res =
        await ref.read(apiClientProvider).get('/automotive/maintenance/settings');
    return _unwrapMap(res.data);
  } catch (_) {
    return const <String, dynamic>{};
  }
});

final maintenanceCategoriesProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final api = ref.read(apiClientProvider);
  try {
    final res = await api.get('/automotive/maintenance/categories');
    final list = _unwrapList(res.data);
    if (list.isNotEmpty) return list;
  } catch (_) {}

  final legacyRes = await api.get('/automotive/categories');
  return _unwrapList(legacyRes.data);
});

final maintenanceHomeProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, MaintenanceHomeQuery>((ref, query) async {
  final api = ref.read(apiClientProvider);
  final params = {
    if (query.search.trim().isNotEmpty) 'search': query.search.trim(),
    if (query.city.trim().isNotEmpty) 'city': query.city.trim(),
  };

  // 1. Try new Maintenance Center home endpoint (authenticated, then public)
  if (query.authenticated) {
    try {
      final res = await api.get(
        '/automotive/maintenance/home/me',
        queryParameters: params,
      );
      final data = _unwrapMap(res.data);
      if (data.isNotEmpty) return data;
    } catch (_) {}
  }

  try {
    final res = await api.get(
      '/automotive/maintenance/home',
      queryParameters: params,
    );
    final data = _unwrapMap(res.data);
    if (data.isNotEmpty) return data;
  } catch (_) {}

  // 2. Fallback to already-deployed live endpoints when staging/prod backend
  // has not yet been updated with /automotive/maintenance/home
  final results = await Future.wait([
    api
        .get(
          '/automotive/maintenance-centers',
          queryParameters: {
            if (query.search.trim().isNotEmpty) 'search': query.search.trim(),
            'limit': 20,
          },
        )
        .then((r) => _unwrapList(r.data))
        .catchError((_) => const <Map<String, dynamic>>[]),
    api
        .get('/automotive/emergency-types')
        .then((r) => _unwrapList(r.data))
        .catchError((_) => const <Map<String, dynamic>>[]),
    api
        .get('/automotive/categories')
        .then((r) => _unwrapList(r.data))
        .catchError((_) => const <Map<String, dynamic>>[]),
  ]);

  final centers = results[0];
  final emergencyServices = results[1];
  final categories = results[2];

  return <String, dynamic>{
    'settings': const <String, dynamic>{},
    'categories': categories,
    'emergencyServices': emergencyServices,
    'nearbyCenters': centers,
    'offers': const <Map<String, dynamic>>[],
    'mobileServices': const <Map<String, dynamic>>[],
    'spareParts': const <Map<String, dynamic>>[],
    'carCare': const <Map<String, dynamic>>[],
    'recommendedCenters':
        centers.where((c) => c['isFeatured'] == true).toList(),
    'recentUserRequests': const <Map<String, dynamic>>[],
  };
});

final maintenanceRequestTimelineProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, requestId) async {
  final res = await ref
      .read(apiClientProvider)
      .get('/automotive/maintenance/requests/$requestId/timeline');
  return _unwrapMap(res.data);
});
