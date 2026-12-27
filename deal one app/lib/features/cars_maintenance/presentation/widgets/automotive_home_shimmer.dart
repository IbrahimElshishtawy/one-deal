import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';

/// Animated Dark-Mode Shimmer box for Cars & Maintenance skeletons.
class AutomotiveShimmerBox extends StatefulWidget {
  final double? width;
  final double height;
  final double borderRadius;
  final BoxShape shape;

  const AutomotiveShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 12,
    this.shape = BoxShape.rectangle,
  });

  @override
  State<AutomotiveShimmerBox> createState() => _AutomotiveShimmerBoxState();
}

class _AutomotiveShimmerBoxState extends State<AutomotiveShimmerBox>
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
          AutomotiveDarkTokens.shimmerBase,
          AutomotiveDarkTokens.shimmerHighlight,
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

/// Full-page dark shimmer skeleton matching each automotive module's geometry.
class AutomotiveHomeShimmerSkeleton extends StatelessWidget {
  const AutomotiveHomeShimmerSkeleton({super.key});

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
              Expanded(child: AutomotiveShimmerBox(height: 46, borderRadius: 12)),
              SizedBox(width: 10),
              AutomotiveShimmerBox(width: 84, height: 46, borderRadius: 12),
            ],
          ),
          const SizedBox(height: 14),
          const AutomotiveShimmerBox(height: 92, borderRadius: 14),
          const SizedBox(height: 20),
          const AutomotiveShimmerBox(width: 140, height: 18, borderRadius: 6),
          const SizedBox(height: 12),
          SizedBox(
            height: 86,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 6,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, _) => const Column(
                children: [
                  AutomotiveShimmerBox(
                    width: 58,
                    height: 58,
                    shape: BoxShape.circle,
                  ),
                  SizedBox(height: 8),
                  AutomotiveShimmerBox(width: 44, height: 10, borderRadius: 4),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const AutomotiveShimmerBox(width: 170, height: 18, borderRadius: 6),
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
                const AutomotiveShimmerBox(height: 54, borderRadius: 14),
          ),
          const SizedBox(height: 20),
          const AutomotiveCarsGridShimmer(),
        ],
      ),
    );
  }
}

class AutomotiveCarsGridShimmer extends StatelessWidget {
  const AutomotiveCarsGridShimmer({super.key});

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
        mainAxisExtent: 260,
      ),
      itemBuilder: (_, _) =>
          const AutomotiveShimmerBox(height: 260, borderRadius: 16),
    );
  }
}

class AutomotiveErrorStateView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const AutomotiveErrorStateView({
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
        color: AutomotiveDarkTokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AutomotiveDarkTokens.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: AutomotiveDarkTokens.amber.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.directions_car_outlined,
              color: AutomotiveDarkTokens.amber,
              size: 28,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'تعذر تحميل بيانات السيارات والصيانة',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AutomotiveDarkTokens.textPrimary,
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
              color: AutomotiveDarkTokens.textMuted,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: AutomotiveDarkTokens.amber,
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

class AutomotiveEmptyStateView extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onResetFilters;

  const AutomotiveEmptyStateView({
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
        color: AutomotiveDarkTokens.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AutomotiveDarkTokens.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.no_crash_outlined,
            color: AutomotiveDarkTokens.textMuted,
            size: 40,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AutomotiveDarkTokens.textPrimary,
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AutomotiveDarkTokens.textMuted,
              fontSize: 12,
            ),
          ),
          if (onResetFilters != null) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onResetFilters,
              style: OutlinedButton.styleFrom(
                foregroundColor: AutomotiveDarkTokens.amber,
                side: const BorderSide(color: AutomotiveDarkTokens.amber),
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
