import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/buyer_journey/presentation/theme/buyer_journey_theme.dart';
import 'package:market_space/features/comparison/application/providers/product_comparison_provider.dart';
import 'package:market_space/features/comparison/presentation/widgets/product_comparison_table.dart';

/// Dedicated full-screen Smart Product Comparison screen (`/compare`).
class ProductComparisonScreen extends ConsumerStatefulWidget {
  const ProductComparisonScreen({super.key});

  @override
  ConsumerState<ProductComparisonScreen> createState() =>
      _ProductComparisonScreenState();
}

class _ProductComparisonScreenState
    extends ConsumerState<ProductComparisonScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final state = ref.read(productComparisonProvider);
      if (state.canCompare && state.liveResult == null && !state.isLoadingLive) {
        ref.read(productComparisonProvider.notifier).loadLiveComparison();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final state = ref.watch(productComparisonProvider);
    final notifier = ref.read(productComparisonProvider.notifier);
    final matrix = state.buildMatrix(isArabic: isArabic);

    return Scaffold(
      key: const Key('product_comparison_screen'),
      backgroundColor: BuyerJourneyTheme.canvasBg(context),
      appBar: AppBar(
        backgroundColor: BuyerJourneyTheme.surface(context),
        elevation: 0,
        title: Text(
          isArabic ? 'مقارنة المنتجات' : 'Product Comparison',
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            color: BuyerJourneyTheme.textPrimary(context),
          ),
        ),
        actions: [
          if (state.canCompare)
            IconButton(
              tooltip: isArabic ? 'تحديث المواصفات' : 'Refresh specs',
              onPressed: state.isLoadingLive
                  ? null
                  : notifier.loadLiveComparison,
              icon: Icon(
                Icons.refresh_rounded,
                color: BuyerJourneyTheme.textSecondary(context),
              ),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ProductComparisonTable(
          items: state.resolvedItems,
          matrix: matrix,
          showDifferencesOnly: state.showDifferencesOnly,
          isLoadingLive: state.isLoadingLive,
          onToggleDifferencesOnly: notifier.toggleShowDifferencesOnly,
          onRemoveItem: notifier.remove,
          onClearAll: notifier.clear,
          browseActionLabel: isArabic ? 'تصفح المنتجات' : 'Browse Products',
          onBrowseAction: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              GoRouter.maybeOf(context)?.go(RouteNames.root);
            }
          },
        ),
      ),
    );
  }
}
