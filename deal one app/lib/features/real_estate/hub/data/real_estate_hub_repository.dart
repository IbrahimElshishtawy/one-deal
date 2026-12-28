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
    try {
      final res = await _api.get(
        '/real-estate/developers',
        queryParameters: {
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
          if (type != null && type.isNotEmpty) 'type': type,
          if (verifiedOnly) 'verified': 'true',
        },
      );
      return _extractList(res.data);
    } catch (_) {
      // Fallback to live /listings endpoint if backend hasn't restarted yet
      final res = await _api.get(
        '/listings',
        queryParameters: {
          'categorySlug': 'real-estate',
          'limit': 30,
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
        },
      );
      final listings = _extractList(res.data);
      final bySeller = <String, Map<String, dynamic>>{};
      for (final l in listings) {
        final acc = l['account'] is Map
            ? Map<String, dynamic>.from(l['account'] as Map)
            : const <String, dynamic>{};
        final sellerId =
            acc['id']?.toString() ?? l['accountId']?.toString() ?? '';
        if (sellerId.isEmpty) continue;
        final existing = bySeller[sellerId];
        if (existing != null) {
          existing['activeListingsCount'] =
              (existing['activeListingsCount'] as int) + 1;
        } else {
          bySeller[sellerId] = {
            'id': sellerId,
            'sellerId': sellerId,
            'name':
                acc['displayName']?.toString() ??
                l['sellerName']?.toString() ??
                'شركة عقارية',
            'isVerified': acc['verificationStatus'] == 'approved',
            'activeListingsCount': 1,
          };
        }
      }
      return bySeller.values.toList();
    }
  }

  Future<List<Map<String, dynamic>>> listViewedHistory() async {
    try {
      final res = await _api.get('/real-estate/history/viewed');
      return _extractList(res.data);
    } catch (_) {
      final res = await _api.get('/favorites', queryParameters: {'limit': 20});
      return _extractList(res.data).map((f) {
        final l = f['listing'] is Map
            ? Map<String, dynamic>.from(f['listing'] as Map)
            : f;
        return {
          'id': l['id']?.toString() ?? '',
          'title': l['title']?.toString() ?? 'عقار',
          'price': l['price'] ?? 0,
          'currency': l['currency']?.toString() ?? 'EGP',
          'location': l['governorateName']?.toString() ?? 'مصر',
        };
      }).toList();
    }
  }

  Future<List<Map<String, dynamic>>> listMyDocuments({String? category}) async {
    try {
      final res = await _api.get(
        '/real-estate/documents/me',
        queryParameters: {
          if (category != null && category.isNotEmpty) 'category': category,
        },
      );
      return _extractList(res.data);
    } catch (_) {
      final res = await _api.get(
        '/real-estate/workflows/my',
        queryParameters: {'limit': 30},
      );
      return _extractList(res.data).map((w) {
        final ref = w['reference']?.toString() ?? '';
        return {
          'id': w['id']?.toString() ?? '',
          'reference': ref.isNotEmpty ? ref : 'DOC',
          'title': 'مستند / اتفاقية عقارية ($ref)',
          'status': w['currentStatus']?.toString() ?? 'PENDING',
        };
      }).toList();
    }
  }

  Future<Map<String, dynamic>> listMyTransactions({String? status}) async {
    try {
      final res = await _api.get(
        '/real-estate/transactions/me',
        queryParameters: {
          if (status != null && status.isNotEmpty) 'status': status,
        },
      );
      final raw = res.data;
      return raw is Map && raw['data'] is Map
          ? Map<String, dynamic>.from(raw['data'] as Map)
          : (raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{});
    } catch (_) {
      final res = await _api.get(
        '/real-estate/workflows/my',
        queryParameters: {'limit': 30},
      );
      final workflows = _extractList(res.data);
      double totalPaid = 0;
      double pendingAmount = 0;
      final items = workflows.map((w) {
        final offers = (w['offers'] as List?)?.whereType<Map>().toList() ?? [];
        final price = offers.isNotEmpty
            ? double.tryParse(offers.first['proposedPrice']?.toString() ?? '') ??
                0
            : 0.0;
        final st = w['currentStatus']?.toString() ?? 'PENDING';
        if (st == 'COMPLETED' || st == 'AGREEMENT_REACHED') {
          totalPaid += price;
        } else {
          pendingAmount += price;
        }
        return {
          'id': w['id']?.toString() ?? '',
          'reference': w['reference']?.toString() ?? 'TRX',
          'status': st,
          'amount': price,
          'currency': 'EGP',
        };
      }).toList();
      return {
        'summary': {'totalPaid': totalPaid, 'pendingAmount': pendingAmount},
        'items': items,
      };
    }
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
