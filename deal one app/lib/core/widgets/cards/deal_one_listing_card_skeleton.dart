import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/loading/deal_one_shimmer.dart';
import 'package:market_space/core/widgets/cards/deal_one_listing_card.dart';

/// Dark-mode shimmer skeleton matching [DealOneListingCard]'s exact
/// 55/45 proportions, `16px` radius, and 4-row detail layout.
class DealOneListingCardSkeleton extends StatelessWidget {
  const DealOneListingCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    const placeholderColor = Color(0xFF262B31);

    return Container(
      decoration: BoxDecoration(
        color: DealOneListingCard.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: DealOneListingCard.borderColor,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: DealOneShimmer(
        baseColor: const Color(0xFF23272D),
        highlightColor: const Color(0xFF323841),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Media Area (~55%)
            Expanded(
              flex: 55,
              child: Container(color: placeholderColor),
            ),
            // Bottom Details Area (~45%)
            Expanded(
              flex: 45,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Row 1: Brand + Rating
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 68,
                          height: 10,
                          decoration: BoxDecoration(
                            color: placeholderColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        Container(
                          width: 32,
                          height: 10,
                          decoration: BoxDecoration(
                            color: placeholderColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Row 2: Title (2 lines)
                    Container(
                      width: double.infinity,
                      height: 12,
                      decoration: BoxDecoration(
                        color: placeholderColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      width: 110,
                      height: 12,
                      decoration: BoxDecoration(
                        color: placeholderColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 7),
                    // Row 3: Micro-specs
                    Container(
                      width: 92,
                      height: 9,
                      decoration: BoxDecoration(
                        color: placeholderColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const Spacer(),
                    // Row 4: Price + 34x34 Action CTA
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 78,
                          height: 14,
                          decoration: BoxDecoration(
                            color: placeholderColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: placeholderColor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
