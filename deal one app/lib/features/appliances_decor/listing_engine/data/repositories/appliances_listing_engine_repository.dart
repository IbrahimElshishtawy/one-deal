import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/features/appliances_decor/listing_engine/domain/models/appliances_listing_engine_models.dart';

/// Data layer repository for the Appliances & Decor Listing Engine.
/// Reuses existing `/categories/*` and `/listings` backend contracts.
class AppliancesListingEngineRepository {
  final ApiClient apiClient;

  const AppliancesListingEngineRepository({required this.apiClient});

  Future<List<AppliancesSubcategory>> fetchSubcategories() async {
    final res = await apiClient.get('/categories/home-appliances/children');
    final raw = res.data is Map ? (res.data['data'] ?? res.data) : res.data;
    final itemsRaw = raw is Map && raw['items'] is List
        ? raw['items'] as List
        : (raw is List ? raw : const []);
    return itemsRaw
        .whereType<Map>()
        .map(
          (e) => AppliancesSubcategory.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }

  Future<List<AppliancesAttributeField>> fetchCategoryFields(
    String slug,
  ) async {
    final res = await apiClient.get('/categories/$slug/fields');
    final raw = res.data is Map ? (res.data['data'] ?? const []) : res.data;
    return (raw is List ? raw : const [])
        .whereType<Map>()
        .map(
          (e) =>
              AppliancesAttributeField.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }

  Future<void> submitListing({
    required AppliancesListingDraft draft,
    required List<String> mediaKeys,
    String? videoStreamUid,
    required bool saveAsDraft,
    int cityId = 1,
  }) async {
    final sub = draft.subcategory;
    if (sub == null) {
      throw StateError('Subcategory is required');
    }
    final price = draft.price ?? 0;

    final attributes = <String, dynamic>{
      ...draft.dynamicAttributes,
      'condition': draft.productType,
      if (draft.brand.trim().isNotEmpty) 'brand': draft.brand.trim(),
      if (draft.model.trim().isNotEmpty) 'model': draft.model.trim(),
      if (draft.color.trim().isNotEmpty) 'color': draft.color.trim(),
      if (draft.originalPrice != null && draft.originalPrice! > price)
        'originalPrice': draft.originalPrice,
      if (draft.sku.trim().isNotEmpty) 'sku': draft.sku.trim(),
      if (draft.variants.isNotEmpty)
        'variants': draft.variants.map((v) => v.toJson()).toList(),
      'hasWarranty': draft.hasWarranty,
      if (draft.hasWarranty && draft.warrantyDuration.trim().isNotEmpty)
        'warrantyDuration': draft.warrantyDuration.trim(),
      if (draft.hasWarranty && draft.warrantySource.trim().isNotEmpty)
        'warrantySource': draft.warrantySource.trim(),
      'deliveryAvailable': draft.deliveryAvailable,
      'deliveryCost': draft.deliveryCost,
      'storePickup': draft.storePickup,
      'needsInstallation': draft.needsInstallation,
      if (draft.needsInstallation) 'installationCost': draft.installationCost,
      if (draft.isPreOwned) ...{
        if (draft.usageDuration.trim().isNotEmpty)
          'usageDuration': draft.usageDuration.trim(),
        if (draft.defectsNotes.trim().isNotEmpty)
          'defectsNotes': draft.defectsNotes.trim(),
        if (draft.previousRepairs.trim().isNotEmpty)
          'previousRepairs': draft.previousRepairs.trim(),
      },
      if (videoStreamUid != null && videoStreamUid.isNotEmpty)
        'videoStreamUid': videoStreamUid,
    };

    await apiClient.post(
      '/listings',
      data: {
        'categoryId': sub.id,
        'cityId': cityId,
        'title': draft.title.trim(),
        'description': draft.description.trim(),
        'price': price,
        'availableQuantity': draft.availableQuantity,
        'condition': draft.productType == 'new' ? 'NEW' : 'USED',
        'listingKind': 'sale',
        'saveAsDraft': saveAsDraft,
        'mediaKeys': mediaKeys,
        if (videoStreamUid != null && videoStreamUid.isNotEmpty)
          'videoStreamUid': videoStreamUid,
        'attributes': attributes,
      },
    );
  }
}
