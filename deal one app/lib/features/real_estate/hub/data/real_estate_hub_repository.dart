import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/providers/core_providers.dart';

class RealEstateHubRepository {
  final ApiClient _api;
  const RealEstateHubRepository(this._api);

  List<Map<String, dynamic>> _extractList(dynamic raw) {
    final unwrapped = raw is Map && raw['data'] != null ? raw['data'] : raw;
    if (unwrapped is List) {
      return unwrapped
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (unwrapped is Map && unwrapped['items'] is List) {
      return (unwrapped['items'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  Future<List<Map<String, dynamic>>> listDevelopers({
    String? search,
    String? type,
    bool verifiedOnly = false,
  }) async {
    final res = await _api.get(
      '/real-estate/developers',
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (type != null && type.isNotEmpty) 'type': type,
        if (verifiedOnly) 'verified': 'true',
      },
    );
    return _extractList(res.data);
  }

  Future<List<Map<String, dynamic>>> listViewedHistory() async {
    final res = await _api.get('/real-estate/history/viewed');
    return _extractList(res.data);
  }

  Future<List<Map<String, dynamic>>> listMyDocuments({String? category}) async {
    final res = await _api.get(
      '/real-estate/documents/me',
      queryParameters: {
        if (category != null && category.isNotEmpty) 'category': category,
      },
    );
    return _extractList(res.data);
  }

  Future<Map<String, dynamic>> listMyTransactions({String? status}) async {
    final res = await _api.get(
      '/real-estate/transactions/me',
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );
    final raw = res.data;
    final map = raw is Map && raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : (raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{});
    return map;
  }

  Future<List<Map<String, dynamic>>> listSupportTickets() async {
    final res = await _api.get('/support/tickets');
    return _extractList(res.data);
  }

  Future<List<Map<String, dynamic>>> listSupportFaqs() async {
    final res = await _api.get('/support/faq');
    return _extractList(res.data);
  }

  Future<void> createSupportTicket({
    required String subject,
    required String message,
    required String category,
  }) async {
    await _api.post(
      '/support/tickets',
      data: {
        'subject': subject,
        'message': message,
        'category': category,
      },
    );
  }
}

final realEstateHubRepositoryProvider = Provider<RealEstateHubRepository>((ref) {
  return RealEstateHubRepository(ref.watch(apiClientProvider));
});

final reDevelopersProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, ({String search, String? type, bool verifiedOnly})>((
      ref,
      params,
    ) {
      return ref
          .watch(realEstateHubRepositoryProvider)
          .listDevelopers(
            search: params.search,
            type: params.type,
            verifiedOnly: params.verifiedOnly,
          );
    });

final reViewedHistoryProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
      return ref.watch(realEstateHubRepositoryProvider).listViewedHistory();
    });

final reDocumentsProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String?>((ref, category) {
      return ref
          .watch(realEstateHubRepositoryProvider)
          .listMyDocuments(category: category);
    });

final reTransactionsProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String?>((ref, status) {
      return ref
          .watch(realEstateHubRepositoryProvider)
          .listMyTransactions(status: status);
    });

final reSupportTicketsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
      return ref.watch(realEstateHubRepositoryProvider).listSupportTickets();
    });

final reSupportFaqsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
      return ref.watch(realEstateHubRepositoryProvider).listSupportFaqs();
    });
