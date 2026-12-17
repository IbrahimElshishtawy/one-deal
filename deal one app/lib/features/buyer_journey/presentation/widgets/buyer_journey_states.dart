import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_brand_mark.dart';
import 'package:market_space/features/buyer_journey/presentation/theme/buyer_journey_theme.dart';

/// Polished Empty State for Saved Listings, Search results, Collections, or Compare.
class BuyerEmptyStateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool showBrandMark;

  const BuyerEmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onAction,
    this.showBrandMark = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 96),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            key: const Key('buyer_journey_empty_state'),
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            padding: const EdgeInsets.all(20),
            decoration: BuyerJourneyTheme.cardDecoration(context),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: BuyerJourneyTheme.surfaceElevated(context),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: BuyerJourneyTheme.border(context),
                  ),
                ),
                child: Center(
                  child: showBrandMark
                      ? const DealOneBrandMark(size: 34)
                      : Icon(
                          icon,
                          size: 28,
                          color: BuyerJourneyTheme.accentBlue(context),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: BuyerJourneyTheme.textPrimary(context),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: BuyerJourneyTheme.textSecondary(context),
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onAction,
                  style: FilledButton.styleFrom(
                    backgroundColor: BuyerJourneyTheme.navyPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(
                    actionLabel!,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      ),
    );
  }
}

/// Dark-theme aware skeleton loading view for Buyer Journey Center.
class BuyerLoadingStateView extends StatelessWidget {
  const BuyerLoadingStateView({super.key});

  @override
  Widget build(BuildContext context) {
    final shimmerBase = BuyerJourneyTheme.surfaceElevated(context);
    return ListView(
      key: const Key('buyer_journey_loading_state'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        Row(
          children: [
            Expanded(child: _SkeletonBox(height: 92, color: shimmerBase)),
            const SizedBox(width: 12),
            Expanded(child: _SkeletonBox(height: 92, color: shimmerBase)),
          ],
        ),
        const SizedBox(height: 12),
        _SkeletonBox(height: 118, color: shimmerBase),
        const SizedBox(height: 14),
        for (int i = 0; i < 3; i++) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BuyerJourneyTheme.cardDecoration(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _SkeletonBox(width: 96, height: 22, color: shimmerBase),
                    const Spacer(),
                    _SkeletonBox(width: 78, height: 22, color: shimmerBase),
                  ],
                ),
                const SizedBox(height: 12),
                _SkeletonBox(width: 240, height: 18, color: shimmerBase),
                const SizedBox(height: 8),
                _SkeletonBox(width: 170, height: 14, color: shimmerBase),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _SkeletonBox(width: 110, height: 20, color: shimmerBase),
                    const Spacer(),
                    _SkeletonBox(width: 84, height: 30, color: shimmerBase),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final Color color;

  const _SkeletonBox({
    this.width,
    required this.height,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}

/// Resilient Error State with retry callback.
class BuyerErrorStateView extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onRetry;

  const BuyerErrorStateView({
    super.key,
    required this.title,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          key: const Key('buyer_journey_error_state'),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          padding: const EdgeInsets.all(24),
          decoration: BuyerJourneyTheme.cardDecoration(
            context,
            borderColor: const Color(0xFFEF4444).withValues(alpha: 0.4),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  color: Color(0xFFEF4444),
                  size: 28,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: BuyerJourneyTheme.textPrimary(context),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: BuyerJourneyTheme.textSecondary(context),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: BuyerJourneyTheme.navyPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.replay_rounded, size: 18),
                label: const Text(
                  'إعادة المحاولة',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
