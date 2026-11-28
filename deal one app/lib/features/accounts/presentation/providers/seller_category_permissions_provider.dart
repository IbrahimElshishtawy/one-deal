import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/core/providers/core_providers.dart';

enum SellerCategoryPermissionStatus {
  notRequested,
  pending,
  approved,
  rejected,
  suspended;

  static SellerCategoryPermissionStatus fromApi(String? raw) {
    switch ((raw ?? '').toUpperCase().trim()) {
      case 'PENDING':
        return SellerCategoryPermissionStatus.pending;
      case 'APPROVED':
        return SellerCategoryPermissionStatus.approved;
      case 'REJECTED':
        return SellerCategoryPermissionStatus.rejected;
      case 'SUSPENDED':
        return SellerCategoryPermissionStatus.suspended;
      default:
        return SellerCategoryPermissionStatus.notRequested;
    }
  }

  String label(bool isArabic) {
    switch (this) {
      case SellerCategoryPermissionStatus.notRequested:
        return isArabic ? 'غير مطلوب' : 'Not Requested';
      case SellerCategoryPermissionStatus.pending:
        return isArabic ? 'قيد المراجعة' : 'Pending';
      case SellerCategoryPermissionStatus.approved:
        return isArabic ? 'معتمد' : 'Approved';
      case SellerCategoryPermissionStatus.rejected:
        return isArabic ? 'مرفوض' : 'Rejected';
      case SellerCategoryPermissionStatus.suspended:
        return isArabic ? 'موقوف' : 'Suspended';
    }
  }
}

class SellerCategoryPermissionItem {
  final String categorySlug;
  final String labelAr;
  final String labelEn;
  final SellerCategoryPermissionStatus status;
  final bool isApproved;
  final List<String> compatibleListingKinds;
  final String? reason;
  final String? notes;

  const SellerCategoryPermissionItem({
    required this.categorySlug,
    required this.labelAr,
    required this.labelEn,
    required this.status,
    required this.isApproved,
    required this.compatibleListingKinds,
    this.reason,
    this.notes,
  });

  factory SellerCategoryPermissionItem.fromJson(Map<String, dynamic> json) {
    final rawKinds = json['compatibleListingKinds'];
    final kinds = rawKinds is List
        ? rawKinds.map((e) => e.toString().toLowerCase().trim()).toList()
        : const <String>[];
    return SellerCategoryPermissionItem(
      categorySlug: json['categorySlug']?.toString() ?? '',
      labelAr: json['labelAr']?.toString() ?? '',
      labelEn: json['labelEn']?.toString() ?? '',
      status: SellerCategoryPermissionStatus.fromApi(
        json['status']?.toString(),
      ),
      isApproved: json['isApproved'] == true,
      compatibleListingKinds: kinds,
      reason: json['reason']?.toString(),
      notes: json['notes']?.toString(),
    );
  }
}

class SellerCategoryPermissionsSummary {
  final String? accountId;
  final bool sellerAccountApproved;
  final bool hasApprovedCategories;
  final List<String> approvedCategories;
  final List<SellerCategoryPermissionItem> permissions;

  const SellerCategoryPermissionsSummary({
    this.accountId,
    required this.sellerAccountApproved,
    required this.hasApprovedCategories,
    required this.approvedCategories,
    required this.permissions,
  });

  const SellerCategoryPermissionsSummary.empty()
      : accountId = null,
        sellerAccountApproved = false,
        hasApprovedCategories = false,
        approvedCategories = const [],
        permissions = const [];

  List<SellerCategoryPermissionItem> approvedForListingKind(String kind) {
    final normalizedKind = kind.toLowerCase().trim();
    return permissions
        .where(
          (p) =>
              p.isApproved &&
              p.compatibleListingKinds.contains(normalizedKind),
        )
        .toList();
  }

  List<String> get availableListingKinds {
    final seen = <String>{};
    final result = <String>[];
    for (final p in permissions.where((e) => e.isApproved)) {
      for (final kind in p.compatibleListingKinds) {
        if (seen.add(kind)) {
          result.add(kind);
        }
      }
    }
    return result;
  }

  factory SellerCategoryPermissionsSummary.fromJson(Map<String, dynamic> json) {
    final inner = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;
    final rawPerms = inner['permissions'];
    final perms = rawPerms is List
        ? rawPerms
            .whereType<Map>()
            .map(
              (m) => SellerCategoryPermissionItem.fromJson(
                Map<String, dynamic>.from(m),
              ),
            )
            .toList()
        : const <SellerCategoryPermissionItem>[];
    final rawApproved = inner['approvedCategories'];
    final approved = rawApproved is List
        ? rawApproved.map((e) => e.toString()).toList()
        : perms.where((p) => p.isApproved).map((p) => p.categorySlug).toList();

    return SellerCategoryPermissionsSummary(
      accountId: inner['accountId']?.toString(),
      sellerAccountApproved: inner['sellerAccountApproved'] == true,
      hasApprovedCategories:
          inner['hasApprovedCategories'] == true || approved.isNotEmpty,
      approvedCategories: approved,
      permissions: perms,
    );
  }
}

class SellerCategoryPermissionsRepository {
  final ApiClient apiClient;

  const SellerCategoryPermissionsRepository({required this.apiClient});

  Future<SellerCategoryPermissionsSummary> getMyCategoryPermissions() async {
    final response = await apiClient.get(
      ApiEndpoints.sellerCategoryPermissionsMe,
    );
    final raw = response.data;
    if (raw is Map) {
      return SellerCategoryPermissionsSummary.fromJson(
        Map<String, dynamic>.from(raw),
      );
    }
    return const SellerCategoryPermissionsSummary.empty();
  }

  Future<SellerCategoryPermissionsSummary> requestCategoryPermissions({
    required List<String> categories,
    String? notes,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.sellerCategoryPermissionsRequest,
      data: {
        'categories': categories,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
    final raw = response.data;
    if (raw is Map) {
      return SellerCategoryPermissionsSummary.fromJson(
        Map<String, dynamic>.from(raw),
      );
    }
    return const SellerCategoryPermissionsSummary.empty();
  }
}

final sellerCategoryPermissionsRepositoryProvider =
    Provider<SellerCategoryPermissionsRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return SellerCategoryPermissionsRepository(apiClient: apiClient);
});

final sellerCategoryPermissionsProvider =
    FutureProvider<SellerCategoryPermissionsSummary>((ref) async {
  final session = ref.watch(sessionProvider);
  if (!session.isAuthenticated) {
    return const SellerCategoryPermissionsSummary.empty();
  }
  final repository = ref.watch(sellerCategoryPermissionsRepositoryProvider);
  return repository.getMyCategoryPermissions();
});
