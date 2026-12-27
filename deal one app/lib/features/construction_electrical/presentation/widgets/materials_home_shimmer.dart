import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Animated Dark-Mode Shimmer box without external package dependencies.
class MaterialsShimmerBox extends StatefulWidget {
  final double? width;
  final double height;
  final double borderRadius;
  final BoxShape shape;

  const MaterialsShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 12,
    this.shape = BoxShape.rectangle,
  });

  @override
  State<MaterialsShimmerBox> createState() => _MaterialsShimmerBoxState();
}

class _MaterialsShimmerBoxState extends State<MaterialsShimmerBox>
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
          MaterialsDarkTokens.shimmerBase,
          MaterialsDarkTokens.shimmerHighlight,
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

/// Full-page dark shimmer skeleton matching each module's exact geometry.
class MaterialsHomeShimmerSkeleton extends StatelessWidget {
  const MaterialsHomeShimmerSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 14),
          // Search & Filter Row skeleton
          const Row(
            children: [
              Expanded(child: MaterialsShimmerBox(height: 46, borderRadius: 12)),
              SizedBox(width: 10),
              MaterialsShimmerBox(width: 84, height: 46, borderRadius: 12),
            ],
          ),
          const SizedBox(height: 14),
          // RFQ Banner skeleton
          const MaterialsShimmerBox(height: 82, borderRadius: 14),
          const SizedBox(height: 20),
          // Categories header + 2x3 grid skeleton
          const MaterialsShimmerBox(width: 160, height: 18, borderRadius: 6),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 6,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 56,
            ),
            itemBuilder: (_, _) =>
                const MaterialsShimmerBox(height: 56, borderRadius: 14),
          ),
          const SizedBox(height: 20),
          // Suppliers rail skeleton
          const MaterialsShimmerBox(width: 150, height: 18, borderRadius: 6),
          const SizedBox(height: 12),
          SizedBox(
            height: 88,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 5,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (_, _) => const Column(
                children: [
                  MaterialsShimmerBox(
                    width: 62,
                    height: 62,
                    shape: BoxShape.circle,
                  ),
                  SizedBox(height: 8),
                  MaterialsShimmerBox(width: 54, height: 10, borderRadius: 4),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          // Products grid skeleton
          const MaterialsShimmerBox(width: 140, height: 18, borderRadius: 6),
          const SizedBox(height: 12),
          const MaterialsProductsGridShimmer(),
        ],
      ),
    );
  }
}

/// Products-only shimmer skeleton for filter changes.
class MaterialsProductsGridShimmer extends StatelessWidget {
  const MaterialsProductsGridShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 4,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: 148,
      ),
      itemBuilder: (_, _) =>
          const MaterialsShimmerBox(height: 148, borderRadius: 16),
    );
  }
}

/// Friendly dark-mode error card with retry action.
class MaterialsErrorStateView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const MaterialsErrorStateView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: MaterialsDarkTokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MaterialsDarkTokens.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: MaterialsDarkTokens.amber.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.wifi_off_rounded,
              color: MaterialsDarkTokens.amber,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'تعذر تحميل بيانات مواد البناء',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: MaterialsDarkTokens.textPrimary,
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
              color: MaterialsDarkTokens.textMuted,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: MaterialsDarkTokens.amber,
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

/// Clean dark-mode empty state with optional reset-filters CTA.
class MaterialsEmptyStateView extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onResetFilters;

  const MaterialsEmptyStateView({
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
        color: MaterialsDarkTokens.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MaterialsDarkTokens.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.inventory_2_outlined,
            color: MaterialsDarkTokens.textMuted,
            size: 40,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: MaterialsDarkTokens.textPrimary,
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: MaterialsDarkTokens.textMuted,
              fontSize: 12,
            ),
          ),
          if (onResetFilters != null) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onResetFilters,
              style: OutlinedButton.styleFrom(
                foregroundColor: MaterialsDarkTokens.amber,
                side: const BorderSide(color: MaterialsDarkTokens.amber),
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
