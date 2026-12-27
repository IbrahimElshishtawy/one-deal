import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/fashion_accessories/presentation/theme/fashion_dark_tokens.dart';

/// Animated Dark-Mode Shimmer box for Fashion & Accessories skeletons.
class FashionShimmerBox extends StatefulWidget {
  final double? width;
  final double height;
  final double borderRadius;
  final BoxShape shape;

  const FashionShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 12,
    this.shape = BoxShape.rectangle,
  });

  @override
  State<FashionShimmerBox> createState() => _FashionShimmerBoxState();
}

class _FashionShimmerBoxState extends State<FashionShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(
          FashionDarkTokens.shimmerBase,
          FashionDarkTokens.shimmerHighlight,
          _controller.value,
        );
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            shape: widget.shape,
            borderRadius: widget.shape == BoxShape.circle
                ? null
                : BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

/// Full-page dark shimmer skeleton matching each Fashion module's layout.
class FashionHomeShimmerSkeleton extends StatelessWidget {
  const FashionHomeShimmerSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 14),
          const Row(
            children: [
              Expanded(child: FashionShimmerBox(height: 46, borderRadius: 12)),
              SizedBox(width: 10),
              FashionShimmerBox(width: 84, height: 46, borderRadius: 12),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 4,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, _) =>
                  const FashionShimmerBox(width: 88, height: 36, borderRadius: 18),
            ),
          ),
          const SizedBox(height: 20),
          const FashionShimmerBox(width: 150, height: 18, borderRadius: 6),
          const SizedBox(height: 12),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 5,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (_, _) => const Column(
                children: [
                  FashionShimmerBox(
                    width: 62,
                    height: 62,
                    shape: BoxShape.circle,
                  ),
                  SizedBox(height: 8),
                  FashionShimmerBox(width: 52, height: 10, borderRadius: 4),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const FashionShimmerBox(width: 130, height: 18, borderRadius: 6),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 6,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 54,
            ),
            itemBuilder: (_, _) =>
                const FashionShimmerBox(height: 54, borderRadius: 14),
          ),
          const SizedBox(height: 20),
          const FashionProductsGridShimmer(),
        ],
      ),
    );
  }
}

class FashionProductsGridShimmer extends StatelessWidget {
  const FashionProductsGridShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 4,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 10,
        mainAxisExtent: 142,
      ),
      itemBuilder: (_, _) =>
          const FashionShimmerBox(height: 142, borderRadius: 16),
    );
  }
}

class FashionErrorStateView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const FashionErrorStateView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: FashionDarkTokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: FashionDarkTokens.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: FashionDarkTokens.amber.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.checkroom_rounded,
              color: FashionDarkTokens.amber,
              size: 28,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'تعذر تحميل بيانات الأزياء والإكسسوارات',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: FashionDarkTokens.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: FashionDarkTokens.textMuted,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: FashionDarkTokens.amber,
              foregroundColor: const Color(0xFF111317),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text(
              'إعادة المحاولة',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }
}

class FashionEmptyStateView extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onResetFilters;

  const FashionEmptyStateView({
    super.key,
    required this.title,
    required this.subtitle,
    this.onResetFilters,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: FashionDarkTokens.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FashionDarkTokens.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.shopping_bag_outlined,
            color: FashionDarkTokens.textMuted,
            size: 40,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: FashionDarkTokens.textPrimary,
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: FashionDarkTokens.textMuted,
              fontSize: 12,
            ),
          ),
          if (onResetFilters != null) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onResetFilters,
              style: OutlinedButton.styleFrom(
                foregroundColor: FashionDarkTokens.amber,
                side: const BorderSide(color: FashionDarkTokens.amber),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.filter_alt_off_rounded, size: 16),
              label: const Text(
                'مسح الفلاتر',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
