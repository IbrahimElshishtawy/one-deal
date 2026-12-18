import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/buyer_journey/application/providers/buyer_journey_provider.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';
import 'package:market_space/features/buyer_journey/presentation/theme/buyer_journey_theme.dart';
import 'package:market_space/features/comparison/application/providers/product_comparison_provider.dart';
import 'package:market_space/features/comparison/domain/models/comparison_models.dart';
import 'package:market_space/features/comparison/presentation/widgets/product_comparison_table.dart';

/// Buyer Journey Center — Tab 4: Smart Side-by-Side Comparison (2–4 compatible items).
/// Synchronized with [productComparisonProvider] and supports full-screen `/compare`.
class BuyerComparisonTab extends ConsumerWidget {
  const BuyerComparisonTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final buyerState = ref.watch(buyerJourneyProvider);
    final buyerNotifier = ref.read(buyerJourneyProvider.notifier);
    final compState = ref.watch(productComparisonProvider);
    final compNotifier = ref.read(productComparisonProvider.notifier);
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    // Prefer global shared comparison state; fall back to buyerJourney comparedListings
    // when populated directly via buyerJourneyProvider (e.g. legacy callers/tests).
    final useGlobal = compState.items.isNotEmpty;
    final items = useGlobal
        ? compState.resolvedItems
        : buyerState.comparedListings
              .map(ComparisonCandidate.fromBuyerSavedListing)
              .toList(growable: false);

    final serverDefs = useGlobal
        ? compState.attributeDefinitions
        : (buyerState.comparisonResult?.attributeDefinitions ?? const []);

    final matrix = ComparisonMatrixBuilder.build(
      items: items,
      serverAttributeDefs: serverDefs,
      isArabic: isArabic,
    );

    return KeyedSubtree(
      key: const Key('buyer_comparison_tab'),
      child: Column(
        children: [
          if (items.length >= kMinComparisonItems)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  key: const Key('open_fullscreen_compare_btn'),
                  onPressed: () =>
                      GoRouter.maybeOf(context)?.push(RouteNames.compare),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: BuyerJourneyTheme.accentBlue(context),
                  ),
                  icon: const Icon(Icons.open_in_full_rounded, size: 15),
                  label: Text(
                    isArabic ? 'عرض بملء الشاشة' : 'Full-Screen View',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          Expanded(
            child: ProductComparisonTable(
              items: items,
              matrix: matrix,
              showDifferencesOnly: compState.showDifferencesOnly,
              isLoadingLive: useGlobal
                  ? compState.isLoadingLive
                  : buyerState.isComparing,
              onToggleDifferencesOnly: compNotifier.toggleShowDifferencesOnly,
              onRemoveItem: (id) {
                compNotifier.remove(id);
                if (buyerState.comparedIds.contains(id)) {
                  buyerNotifier.toggleCompare(id);
                }
              },
              onClearAll: () {
                compNotifier.clear();
                buyerNotifier.clearComparison();
              },
              browseActionLabel: isArabic
                  ? 'اختيار من المحفوظات'
                  : 'Browse Saved Listings',
              onBrowseAction: () =>
                  buyerNotifier.setSection(BuyerJourneySection.saved),
            ),
          ),
        ],
      ),
    );
  }
}
