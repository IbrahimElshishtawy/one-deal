import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/main_hub/presentation/theme/main_home_dark_tokens.dart';

/// Animated Dark-Mode Shimmer box for Main Home skeletons.
class MainHomeShimmerBox extends StatefulWidget {
  final double? width;
  final double height;
  final double borderRadius;

  const MainHomeShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 12,
  });

  @override
  State<MainHomeShimmerBox> createState() => _MainHomeShimmerBoxState();
}

class _MainHomeShimmerBoxState extends State<MainHomeShimmerBox>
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
          MainHomeDarkTokens.shimmerBase,
          MainHomeDarkTokens.shimmerHighlight,
          _controller.value,
        );
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

/// Full-page dark shimmer skeleton matching each Main Home module's geometry.
class MainHomeShimmerSkeleton extends StatelessWidget {
  const MainHomeShimmerSkeleton({super.key});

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
              Expanded(child: MainHomeShimmerBox(height: 46, borderRadius: 12)),
              SizedBox(width: 10),
              MainHomeShimmerBox(width: 84, height: 46, borderRadius: 12),
            ],
          ),
          const SizedBox(height: 20),
          const MainHomeShimmerBox(width: 140, height: 18, borderRadius: 6),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 6,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 58,
            ),
            itemBuilder: (_, _) =>
                const MainHomeShimmerBox(height: 58, borderRadius: 16),
          ),
          const SizedBox(height: 18),
          const MainHomeShimmerBox(height: 92, borderRadius: 16),
          const SizedBox(height: 20),
          const MainHomeShimmerBox(width: 130, height: 18, borderRadius: 6),
          const SizedBox(height: 12),
          const GlobalListingsGridShimmer(),
        ],
      ),
    );
  }
}

class GlobalListingsGridShimmer extends StatelessWidget {
  const GlobalListingsGridShimmer({super.key});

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
        mainAxisExtent: 152,
      ),
      itemBuilder: (_, _) =>
          const MainHomeShimmerBox(height: 152, borderRadius: 16),
    );
  }
}

class MainHomeErrorStateView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const MainHomeErrorStateView({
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
        color: MainHomeDarkTokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MainHomeDarkTokens.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: MainHomeDarkTokens.amber.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.wifi_off_rounded,
              color: MainHomeDarkTokens.amber,
              size: 28,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'تعذر تحميل الصفحة الرئيسية',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: MainHomeDarkTokens.textPrimary,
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
              color: MainHomeDarkTokens.textMuted,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: MainHomeDarkTokens.amber,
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

class MainHomeEmptyStateView extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onResetFilters;

  const MainHomeEmptyStateView({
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
        color: MainHomeDarkTokens.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MainHomeDarkTokens.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.search_off_rounded,
            color: MainHomeDarkTokens.textMuted,
            size: 40,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: MainHomeDarkTokens.textPrimary,
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: MainHomeDarkTokens.textMuted,
              fontSize: 12,
            ),
          ),
          if (onResetFilters != null) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onResetFilters,
              style: OutlinedButton.styleFrom(
                foregroundColor: MainHomeDarkTokens.amber,
                side: const BorderSide(color: MainHomeDarkTokens.amber),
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
