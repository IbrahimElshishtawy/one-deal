import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/building_materials/data/datasources/bm_buyer_remote_datasource.dart';
import 'package:market_space/features/building_materials/data/repositories/bm_buyer_repository_impl.dart';
import 'package:market_space/features/building_materials/domain/entities/bm_buyer_entities.dart';
import 'package:market_space/features/building_materials/domain/repositories/bm_buyer_repository.dart';

final bmBuyerRemoteDataSourceProvider = Provider<BmBuyerRemoteDataSource>((
  ref,
) {
  return BmBuyerRemoteDataSource(ref.watch(apiClientProvider));
});

final bmBuyerRepositoryProvider = Provider<BmBuyerRepository>((ref) {
  return BmBuyerRepositoryImpl(ref.watch(bmBuyerRemoteDataSourceProvider));
});

/// Project Site Locations (CRUD persisted to `/users/me/settings`)
class BmProjectLocationsNotifier
    extends AsyncNotifier<List<BmProjectLocation>> {
  @override
  Future<List<BmProjectLocation>> build() async {
    return ref.read(bmBuyerRepositoryProvider).getProjectLocations();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(bmBuyerRepositoryProvider).getProjectLocations(),
    );
  }

  Future<void> upsert(BmProjectLocation location) async {
    final current = List<BmProjectLocation>.from(state.valueOrNull ?? const []);
    final idx = current.indexWhere((e) => e.id == location.id);
    if (location.isDefault) {
      for (var i = 0; i < current.length; i++) {
        current[i] = current[i].copyWith(isDefault: false);
      }
    }
    if (idx >= 0) {
      current[idx] = location;
    } else {
      current.insert(0, location);
    }
    await ref.read(bmBuyerRepositoryProvider).saveProjectLocations(current);
    state = AsyncData(current);
  }

  Future<void> remove(String id) async {
    final current = (state.valueOrNull ?? const [])
        .where((e) => e.id != id)
        .toList();
    await ref.read(bmBuyerRepositoryProvider).saveProjectLocations(current);
    state = AsyncData(current);
  }
}

final bmProjectLocationsProvider =
    AsyncNotifierProvider<BmProjectLocationsNotifier, List<BmProjectLocation>>(
      BmProjectLocationsNotifier.new,
    );

/// Saved Supplier IDs
class BmSavedSuppliersNotifier extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() async {
    return ref.read(bmBuyerRepositoryProvider).getSavedSupplierIds();
  }

  Future<void> toggle(String supplierId) async {
    final next = Set<String>.from(state.valueOrNull ?? const <String>{});
    if (!next.add(supplierId)) {
      next.remove(supplierId);
    }
    await ref.read(bmBuyerRepositoryProvider).saveSupplierIds(next);
    state = AsyncData(next);
  }
}

final bmSavedSupplierIdsProvider =
    AsyncNotifierProvider<BmSavedSuppliersNotifier, Set<String>>(
      BmSavedSuppliersNotifier.new,
    );

/// Project BOQ Items
class BmBoqNotifier extends AsyncNotifier<List<BmBoqLineItem>> {
  @override
  Future<List<BmBoqLineItem>> build() async {
    return ref.read(bmBuyerRepositoryProvider).getBoqItems();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(bmBuyerRepositoryProvider).getBoqItems(),
    );
  }

  Future<void> upsert(BmBoqLineItem item) async {
    final current = List<BmBoqLineItem>.from(state.valueOrNull ?? const []);
    final idx = current.indexWhere((e) => e.id == item.id);
    if (idx >= 0) {
      current[idx] = item;
    } else {
      current.insert(0, item);
    }
    await ref.read(bmBuyerRepositoryProvider).saveBoqItems(current);
    state = AsyncData(current);
  }

  Future<void> remove(String id) async {
    final current = (state.valueOrNull ?? const [])
        .where((e) => e.id != id)
        .toList();
    await ref.read(bmBuyerRepositoryProvider).saveBoqItems(current);
    state = AsyncData(current);
  }
}

final bmBoqItemsProvider =
    AsyncNotifierProvider<BmBoqNotifier, List<BmBoqLineItem>>(
      BmBoqNotifier.new,
    );

/// Project Budget Targets
class BmBudgetTargetsNotifier
    extends AsyncNotifier<List<BmProjectBudgetTarget>> {
  @override
  Future<List<BmProjectBudgetTarget>> build() async {
    return ref.read(bmBuyerRepositoryProvider).getBudgetTargets();
  }

  Future<void> upsert(BmProjectBudgetTarget target) async {
    final current = List<BmProjectBudgetTarget>.from(
      state.valueOrNull ?? const [],
    );
    final idx = current.indexWhere((e) => e.projectId == target.projectId);
    if (idx >= 0) {
      current[idx] = target;
    } else {
      current.insert(0, target);
    }
    await ref.read(bmBuyerRepositoryProvider).saveBudgetTargets(current);
    state = AsyncData(current);
  }
}

final bmBudgetTargetsProvider =
    AsyncNotifierProvider<BmBudgetTargetsNotifier, List<BmProjectBudgetTarget>>(
      BmBudgetTargetsNotifier.new,
    );

/// Section Settings
class BmSectionSettingsNotifier extends AsyncNotifier<BmSectionSettings> {
  @override
  Future<BmSectionSettings> build() async {
    return ref.read(bmBuyerRepositoryProvider).getSectionSettings();
  }

  Future<void> save(BmSectionSettings next) async {
    await ref.read(bmBuyerRepositoryProvider).saveSectionSettings(next);
    state = AsyncData(next);
  }
}

final bmSectionSettingsProvider =
    AsyncNotifierProvider<BmSectionSettingsNotifier, BmSectionSettings>(
      BmSectionSettingsNotifier.new,
    );

/// Notification Preferences
class BmNotificationPrefsNotifier extends AsyncNotifier<BmNotificationPrefs> {
  @override
  Future<BmNotificationPrefs> build() async {
    return ref.read(bmBuyerRepositoryProvider).getNotificationPrefs();
  }

  Future<void> save(BmNotificationPrefs next) async {
    await ref.read(bmBuyerRepositoryProvider).saveNotificationPrefs(next);
    state = AsyncData(next);
  }
}

final bmNotificationPrefsProvider =
    AsyncNotifierProvider<BmNotificationPrefsNotifier, BmNotificationPrefs>(
      BmNotificationPrefsNotifier.new,
    );

/// Live Market Prices Index
final bmMarketPricesProvider = FutureProvider<List<BmMarketPriceEntry>>((
  ref,
) async {
  return ref.read(bmBuyerRepositoryProvider).getMarketPrices();
});

/// Market Price History
final bmPriceHistoryProvider =
    FutureProvider.family<List<BmPriceHistorySnapshot>, String?>((
      ref,
      materialKey,
    ) async {
      return ref
          .read(bmBuyerRepositoryProvider)
          .getPriceHistory(materialKey: materialKey);
    });

/// Buyer Purchase Requests
final bmPurchaseRequestsProvider = FutureProvider<List<BmPurchaseRequestItem>>((
  ref,
) async {
  return ref.read(bmBuyerRepositoryProvider).getMyPurchaseRequests();
});

/// Support FAQs & Tickets
final bmSupportFaqsProvider = FutureProvider<List<BmSupportFaq>>((ref) async {
  return ref.read(bmBuyerRepositoryProvider).getSupportFaqs();
});

final bmSupportTicketsProvider = FutureProvider<List<BmSupportTicketItem>>((
  ref,
) async {
  return ref.read(bmBuyerRepositoryProvider).getSupportTickets();
});
