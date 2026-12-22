import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/appliances_decor/discovery/application/providers/appliances_discovery_providers.dart';
import 'package:market_space/features/appliances_decor/discovery/presentation/widgets/discovery_masonry_grid.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

/// "منتجات ممكن تعجبك" section for Appliances & Decor product details.
/// Strictly isolated to Appliances & Decor by the backend; renders nothing for
/// Real Estate or other sections, or when no similar products are available.
class SimilarAppliancesSection extends ConsumerWidget {
  final String productId;

  const SimilarAppliancesSection({
    super.key,
    required this.productId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final asyncSimilar = ref.watch(similarAppliancesProductsProvider(productId));

    return asyncSimilar.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();
        return Column(
          key: const Key('similar_appliances_section'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                isArabic ? 'منتجات ممكن تعجبك' : 'Products You Might Like',
                style: CommerceDesignTokens.titleLarge(context),
              ),
            ),
            const SizedBox(height: 12),
            DiscoveryMasonryGrid(
              items: items,
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ],
        );
      },
    );
  }
}
