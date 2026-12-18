import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/loading/deal_one_shimmer.dart';

/// Layout-matched skeleton card for product/listing cards.
class ProductCardSkeleton extends StatelessWidget {
  final double? imageHeight;
  final bool compact;

  const ProductCardSkeleton({
    super.key,
    this.imageHeight,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Container(
      decoration: BoxDecoration(
        color: DealOneTokens.cardSurfaceOf(context),
        borderRadius: radius,
        border: Border.all(
          color: DealOneTokens.cardBorderOf(context).withValues(alpha: 0.6),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          DealOneShimmerBox(
            width: double.infinity,
            height: imageHeight ?? (compact ? 118 : 148),
            borderRadius: BorderRadius.zero,
          ),
          Padding(
            padding: EdgeInsets.all(compact ? 8 : 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const DealOneShimmerBox(width: 96, height: 15),
                const SizedBox(height: 8),
                const DealOneShimmerBox(width: double.infinity, height: 13),
                const SizedBox(height: 6),
                const DealOneShimmerBox(width: 130, height: 11),
                if (!compact) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: const [
                      DealOneShimmerBox(width: 64, height: 10),
                      Spacer(),
                      DealOneShimmerBox(width: 48, height: 10),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 2-column (or configurable) product grid skeleton.
class ProductGridSkeleton extends StatelessWidget {
  final int itemCount;
  final int crossAxisCount;
  final double childAspectRatio;
  final EdgeInsetsGeometry padding;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  const ProductGridSkeleton({
    super.key,
    this.itemCount = 6,
    this.crossAxisCount = 2,
    this.childAspectRatio = 0.72,
    this.padding = const EdgeInsets.all(16),
    this.shrinkWrap = false,
    this.physics,
  });

  @override
  Widget build(BuildContext context) {
    return DealOneShimmer(
      child: GridView.builder(
        shrinkWrap: shrinkWrap,
        physics: physics ?? (shrinkWrap ? const NeverScrollableScrollPhysics() : null),
        padding: padding,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: childAspectRatio,
        ),
        itemCount: itemCount,
        itemBuilder: (_, _) => const ProductCardSkeleton(compact: true),
      ),
    );
  }
}

/// Full product detail screen skeleton (gallery + price + specs + seller card).
class ProductDetailSkeleton extends StatelessWidget {
  const ProductDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return DealOneShimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DealOneShimmerBox(
              width: double.infinity,
              height: 290,
              borderRadius: BorderRadius.zero,
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DealOneShimmerBox(width: 140, height: 22),
                  const SizedBox(height: 10),
                  const DealOneShimmerBox(width: double.infinity, height: 18),
                  const SizedBox(height: 6),
                  const DealOneShimmerBox(width: 210, height: 14),
                  const SizedBox(height: 18),
                  Row(
                    children: const [
                      Expanded(child: DealOneShimmerBox(height: 56)),
                      SizedBox(width: 10),
                      Expanded(child: DealOneShimmerBox(height: 56)),
                      SizedBox(width: 10),
                      Expanded(child: DealOneShimmerBox(height: 56)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const DealOneShimmerBox(width: 120, height: 15),
                  const SizedBox(height: 10),
                  const DealOneShimmerBox(width: double.infinity, height: 12),
                  const SizedBox(height: 6),
                  const DealOneShimmerBox(width: double.infinity, height: 12),
                  const SizedBox(height: 6),
                  const DealOneShimmerBox(width: 220, height: 12),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: DealOneTokens.cardSurfaceOf(context),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const DealOneShimmerBox(
                          width: 48,
                          height: 48,
                          shape: BoxShape.circle,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              DealOneShimmerBox(width: 130, height: 14),
                              SizedBox(height: 6),
                              DealOneShimmerBox(width: 90, height: 11),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Horizontal or vertical category list skeleton.
class CategoryListSkeleton extends StatelessWidget {
  final Axis scrollDirection;
  final int itemCount;

  const CategoryListSkeleton({
    super.key,
    this.scrollDirection = Axis.vertical,
    this.itemCount = 8,
  });

  @override
  Widget build(BuildContext context) {
    if (scrollDirection == Axis.horizontal) {
      return DealOneShimmer(
        child: SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: itemCount,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                DealOneShimmerBox(
                  width: 58,
                  height: 58,
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                ),
                SizedBox(height: 8),
                DealOneShimmerBox(width: 56, height: 10),
              ],
            ),
          ),
        ),
      );
    }

    return DealOneShimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, _) => Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: DealOneTokens.cardSurfaceOf(context),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: const [
              DealOneShimmerBox(
                width: 48,
                height: 48,
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DealOneShimmerBox(width: 140, height: 14),
                    SizedBox(height: 6),
                    DealOneShimmerBox(width: 90, height: 11),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Home dashboard skeleton (header + banner + shortcuts + featured grid).
class HomeDashboardSkeleton extends StatelessWidget {
  const HomeDashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return DealOneShimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DealOneShimmerBox(
              width: double.infinity,
              height: 46,
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
            const SizedBox(height: 16),
            const DealOneShimmerBox(
              width: double.infinity,
              height: 156,
              borderRadius: BorderRadius.all(Radius.circular(16)),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(
                4,
                (_) => Column(
                  children: const [
                    DealOneShimmerBox(
                      width: 60,
                      height: 60,
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                    ),
                    SizedBox(height: 6),
                    DealOneShimmerBox(width: 52, height: 10),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            const DealOneShimmerBox(width: 130, height: 16),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.74,
              ),
              itemCount: 4,
              itemBuilder: (_, _) => const ProductCardSkeleton(compact: true),
            ),
          ],
        ),
      ),
    );
  }
}

/// Welcome screen skeleton matching hero banner + promo cards + CTA slots.
class WelcomeScreenSkeleton extends StatelessWidget {
  const WelcomeScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return DealOneShimmer(
      baseColor: const Color(0xFF141C2E),
      highlightColor: const Color(0xFF222E47),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: const [
                    DealOneShimmerBox(
                      width: 44,
                      height: 44,
                      shape: BoxShape.circle,
                      color: Color(0xFF141C2E),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DealOneShimmerBox(
                            width: 140,
                            height: 15,
                            color: Color(0xFF141C2E),
                          ),
                          SizedBox(height: 6),
                          DealOneShimmerBox(
                            width: 96,
                            height: 11,
                            color: Color(0xFF141C2E),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const DealOneShimmerBox(
                  width: double.infinity,
                  height: 210,
                  borderRadius: BorderRadius.all(Radius.circular(20)),
                  color: Color(0xFF141C2E),
                ),
                const SizedBox(height: 16),
                Row(
                  children: const [
                    Expanded(
                      child: DealOneShimmerBox(
                        height: 120,
                        borderRadius: BorderRadius.all(Radius.circular(16)),
                        color: Color(0xFF141C2E),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: DealOneShimmerBox(
                        height: 120,
                        borderRadius: BorderRadius.all(Radius.circular(16)),
                        color: Color(0xFF141C2E),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const DealOneShimmerBox(
                  width: double.infinity,
                  height: 52,
                  borderRadius: BorderRadius.all(Radius.circular(14)),
                  color: Color(0xFF141C2E),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Seller profile / business center skeleton.
class SellerProfileSkeleton extends StatelessWidget {
  const SellerProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return DealOneShimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const DealOneShimmerBox(
              width: double.infinity,
              height: 132,
              borderRadius: BorderRadius.all(Radius.circular(16)),
            ),
            const SizedBox(height: 14),
            Row(
              children: const [
                DealOneShimmerBox(width: 64, height: 64, shape: BoxShape.circle),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DealOneShimmerBox(width: 150, height: 16),
                      SizedBox(height: 6),
                      DealOneShimmerBox(width: 110, height: 12),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: const [
                Expanded(child: DealOneShimmerBox(height: 74)),
                SizedBox(width: 10),
                Expanded(child: DealOneShimmerBox(height: 74)),
                SizedBox(width: 10),
                Expanded(child: DealOneShimmerBox(height: 74)),
              ],
            ),
            const SizedBox(height: 18),
            const ProductGridSkeleton(
              itemCount: 4,
              shrinkWrap: true,
              padding: EdgeInsets.zero,
            ),
          ],
        ),
      ),
    );
  }
}

/// Favorites list/grid skeleton.
class FavoritesSkeleton extends StatelessWidget {
  const FavoritesSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProductGridSkeleton(itemCount: 6, padding: EdgeInsets.all(16));
  }
}

/// Comparison screen side-by-side column skeleton.
class ComparisonSkeleton extends StatelessWidget {
  const ComparisonSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return DealOneShimmer(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: const [
                Expanded(child: ProductCardSkeleton(compact: true, imageHeight: 110)),
                SizedBox(width: 12),
                Expanded(child: ProductCardSkeleton(compact: true, imageHeight: 110)),
              ],
            ),
            const SizedBox(height: 16),
            ...List.generate(
              5,
              (_) => const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: DealOneShimmerBox(width: double.infinity, height: 42),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Orders / purchases list skeleton.
class OrdersSkeleton extends StatelessWidget {
  final int itemCount;

  const OrdersSkeleton({super.key, this.itemCount = 5});

  @override
  Widget build(BuildContext context) {
    return DealOneShimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: DealOneTokens.cardSurfaceOf(context),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  DealOneShimmerBox(width: 110, height: 13),
                  Spacer(),
                  DealOneShimmerBox(width: 68, height: 22),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: const [
                  DealOneShimmerBox(
                    width: 62,
                    height: 62,
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DealOneShimmerBox(width: double.infinity, height: 13),
                        SizedBox(height: 8),
                        DealOneShimmerBox(width: 100, height: 12),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Activity hub skeleton (filter chips + activity timeline cards).
class ActivityHubSkeleton extends StatelessWidget {
  const ActivityHubSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return DealOneShimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: const [
                DealOneShimmerBox(width: 78, height: 34),
                SizedBox(width: 8),
                DealOneShimmerBox(width: 92, height: 34),
                SizedBox(width: 8),
                DealOneShimmerBox(width: 84, height: 34),
              ],
            ),
            const SizedBox(height: 16),
            ...List.generate(
              5,
              (_) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: DealOneTokens.cardSurfaceOf(context),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: const [
                      DealOneShimmerBox(width: 44, height: 44, shape: BoxShape.circle),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DealOneShimmerBox(width: double.infinity, height: 13),
                            SizedBox(height: 8),
                            DealOneShimmerBox(width: 140, height: 11),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Search results skeleton.
class SearchResultsSkeleton extends StatelessWidget {
  final int itemCount;

  const SearchResultsSkeleton({super.key, this.itemCount = 6});

  @override
  Widget build(BuildContext context) {
    return DealOneShimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: DealOneTokens.cardSurfaceOf(context),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: const [
              DealOneShimmerBox(
                width: 92,
                height: 86,
                borderRadius: BorderRadius.all(Radius.circular(10)),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DealOneShimmerBox(width: 90, height: 15),
                    SizedBox(height: 8),
                    DealOneShimmerBox(width: double.infinity, height: 13),
                    SizedBox(height: 8),
                    DealOneShimmerBox(width: 120, height: 11),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Notifications list skeleton.
class NotificationsSkeleton extends StatelessWidget {
  final int itemCount;

  const NotificationsSkeleton({super.key, this.itemCount = 7});

  @override
  Widget build(BuildContext context) {
    return DealOneShimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, _) => Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: DealOneTokens.cardSurfaceOf(context),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              DealOneShimmerBox(width: 40, height: 40, shape: BoxShape.circle),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DealOneShimmerBox(width: 170, height: 13),
                    SizedBox(height: 6),
                    DealOneShimmerBox(width: double.infinity, height: 11),
                    SizedBox(height: 6),
                    DealOneShimmerBox(width: 72, height: 10),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Conversations / messages list skeleton.
class ConversationListSkeleton extends StatelessWidget {
  final int itemCount;

  const ConversationListSkeleton({super.key, this.itemCount = 7});

  @override
  Widget build(BuildContext context) {
    return NotificationsSkeleton(itemCount: itemCount);
  }
}

/// Profile & account settings skeleton.
class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return DealOneShimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const DealOneShimmerBox(width: 84, height: 84, shape: BoxShape.circle),
            const SizedBox(height: 12),
            const DealOneShimmerBox(width: 160, height: 16),
            const SizedBox(height: 6),
            const DealOneShimmerBox(width: 120, height: 12),
            const SizedBox(height: 22),
            ...List.generate(
              5,
              (_) => const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: DealOneShimmerBox(
                  width: double.infinity,
                  height: 54,
                  borderRadius: BorderRadius.all(Radius.circular(14)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
