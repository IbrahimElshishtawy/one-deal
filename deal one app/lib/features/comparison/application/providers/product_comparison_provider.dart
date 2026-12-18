import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/buyer_journey/application/providers/buyer_journey_provider.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';
import 'package:market_space/features/buyer_journey/domain/repositories/buyer_journey_repository.dart';
import 'package:market_space/features/comparison/domain/models/comparison_models.dart';

const int kMinComparisonItems = 2;
const int kMaxComparisonItems = 4;

enum ComparisonActionStatus {
  added,
  removed,
  limitReached,
  incompatibleCategory,
  alreadySelected,
}

@immutable
class ComparisonActionResult {
  final ComparisonActionStatus status;
  final ComparisonCategoryGroup? activeGroup;
  final int count;

  const ComparisonActionResult({
    required this.status,
    this.activeGroup,
    required this.count,
  });

  bool get changed =>
      status == ComparisonActionStatus.added ||
      status == ComparisonActionStatus.removed;
}

@immutable
class ProductComparisonState {
  final List<ComparisonCandidate> items;
  final BuyerComparisonResult? liveResult;
  final bool isLoadingLive;
  final String? liveError;
  final bool showDifferencesOnly;

  const ProductComparisonState({
    this.items = const [],
    this.liveResult,
    this.isLoadingLive = false,
    this.liveError,
    this.showDifferencesOnly = false,
  });

  int get count => items.length;
  bool get isEmpty => items.isEmpty;
  bool get isFull => items.length >= kMaxComparisonItems;
  bool get canCompare => items.length >= kMinComparisonItems;

  ComparisonCategoryGroup? get activeGroup =>
      items.isEmpty ? null : items.first.categoryGroup;

  Set<String> get selectedIds => items.map((e) => e.id).toSet();

  bool contains(String listingId) => items.any((e) => e.id == listingId);

  bool isCompatibleCandidate(ComparisonCandidate candidate) {
    if (items.isEmpty) return true;
    return items.first.isCompatibleWith(candidate);
  }

  /// Merges live backend comparison data (`POST /favorites/compare`) with
  /// locally selected candidates so verified attributes & availability stay fresh.
  List<ComparisonCandidate> get resolvedItems {
    if (liveResult == null || liveResult!.items.isEmpty) return items;
    final byId = {for (final i in liveResult!.items) i.id: i};
    return items
        .map((candidate) {
          final live = byId[candidate.id];
          return live != null ? candidate.mergeWithServerItem(live) : candidate;
        })
        .toList(growable: false);
  }

  List<BuyerComparisonAttributeDef> get attributeDefinitions =>
      liveResult?.attributeDefinitions ?? const [];

  List<String> get unavailableIds => liveResult?.unavailableIds ?? const [];

  ComparisonMatrix buildMatrix({required bool isArabic}) {
    return ComparisonMatrixBuilder.build(
      items: resolvedItems,
      serverAttributeDefs: attributeDefinitions,
      isArabic: isArabic,
    );
  }

  ProductComparisonState copyWith({
    List<ComparisonCandidate>? items,
    BuyerComparisonResult? liveResult,
    bool clearLiveResult = false,
    bool? isLoadingLive,
    String? liveError,
    bool clearLiveError = false,
    bool? showDifferencesOnly,
  }) {
    return ProductComparisonState(
      items: items ?? this.items,
      liveResult: clearLiveResult ? null : (liveResult ?? this.liveResult),
      isLoadingLive: isLoadingLive ?? this.isLoadingLive,
      liveError: clearLiveError ? null : (liveError ?? this.liveError),
      showDifferencesOnly: showDifferencesOnly ?? this.showDifferencesOnly,
    );
  }
}

class ProductComparisonNotifier extends StateNotifier<ProductComparisonState> {
  final BuyerJourneyRepository? repository;
  final bool Function() isAuthenticated;

  ProductComparisonNotifier({
    this.repository,
    required this.isAuthenticated,
  }) : super(const ProductComparisonState());

  /// Adds or removes [candidate] from the shared comparison tray.
  /// Enforces:
  /// - No duplicates
  /// - Strict category compatibility
  /// - Maximum of 4 products at a time
  ComparisonActionResult toggleCandidate(ComparisonCandidate candidate) {
    if (state.contains(candidate.id)) {
      remove(candidate.id);
      return ComparisonActionResult(
        status: ComparisonActionStatus.removed,
        activeGroup: state.activeGroup,
        count: state.count,
      );
    }

    if (state.isFull) {
      return ComparisonActionResult(
        status: ComparisonActionStatus.limitReached,
        activeGroup: state.activeGroup,
        count: state.count,
      );
    }

    if (!state.isCompatibleCandidate(candidate)) {
      return ComparisonActionResult(
        status: ComparisonActionStatus.incompatibleCategory,
        activeGroup: state.activeGroup,
        count: state.count,
      );
    }

    final updated = [...state.items, candidate];
    state = state.copyWith(
      items: updated,
      clearLiveError: true,
    );

    if (updated.length >= kMinComparisonItems && isAuthenticated()) {
      loadLiveComparison();
    }

    return ComparisonActionResult(
      status: ComparisonActionStatus.added,
      activeGroup: state.activeGroup,
      count: updated.length,
    );
  }

  /// Explicitly adds [candidate] without toggling off if already selected.
  ComparisonActionResult addCandidate(ComparisonCandidate candidate) {
    if (state.contains(candidate.id)) {
      return ComparisonActionResult(
        status: ComparisonActionStatus.alreadySelected,
        activeGroup: state.activeGroup,
        count: state.count,
      );
    }
    return toggleCandidate(candidate);
  }

  void remove(String listingId) {
    final updated = state.items
        .where((e) => e.id != listingId)
        .toList(growable: false);
    state = state.copyWith(
      items: updated,
      clearLiveResult: updated.length < kMinComparisonItems,
      clearLiveError: true,
    );
    if (updated.length >= kMinComparisonItems && isAuthenticated()) {
      loadLiveComparison();
    }
  }

  void clear() {
    state = const ProductComparisonState();
  }

  void toggleShowDifferencesOnly() {
    state = state.copyWith(showDifferencesOnly: !state.showDifferencesOnly);
  }

  /// Fetches live category attributes and availability from `POST /favorites/compare`.
  Future<void> loadLiveComparison() async {
    if (state.items.length < kMinComparisonItems) {
      state = state.copyWith(clearLiveResult: true, clearLiveError: true);
      return;
    }
    if (repository == null || !isAuthenticated()) {
      return;
    }

    state = state.copyWith(isLoadingLive: true, clearLiveError: true);
    try {
      final ids = state.items.map((e) => e.id).toList(growable: false);
      final result = await repository!.compareListings(ids);
      if (!mounted) return;
      state = state.copyWith(
        liveResult: result,
        isLoadingLive: false,
        clearLiveError: true,
      );
    } catch (err) {
      if (!mounted) return;
      state = state.copyWith(
        isLoadingLive: false,
        liveError: err.toString(),
      );
    }
  }
}

/// Global shared Riverpod provider for Smart Product Comparison.
/// Synchronized across all product cards, listing details, Favorites Center,
/// and the dedicated Comparison Screen.
final productComparisonProvider =
    StateNotifierProvider<ProductComparisonNotifier, ProductComparisonState>((
      ref,
    ) {
      BuyerJourneyRepository? repo;
      try {
        repo = ref.watch(buyerJourneyRepositoryProvider);
      } catch (_) {
        repo = null;
      }
      return ProductComparisonNotifier(
        repository: repo,
        isAuthenticated: () {
          try {
            return ref.read(sessionProvider).isAuthenticated;
          } catch (_) {
            return false;
          }
        },
      );
    });
