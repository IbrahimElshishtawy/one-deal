import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';

/// Header for the My Ads management hub: title, real total count,
/// bulk selection toggle, and "Create Ad" CTA opening the existing flow.
class MyAdsHeader extends StatelessWidget {
  final int totalAds;
  final bool isLoadingCounts;
  final bool isSelectionMode;
  final VoidCallback onCreateAd;
  final VoidCallback onToggleSelectionMode;

  const MyAdsHeader({
    super.key,
    required this.totalAds,
    required this.isLoadingCounts,
    required this.isSelectionMode,
    required this.onCreateAd,
    required this.onToggleSelectionMode,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      isArabic ? 'إعلاناتي' : 'My Ads',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: DealOneTokens.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      key: const Key('my_ads_total_badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: DealOneTokens.navy.withValues(alpha: 0.12),
                        borderRadius: AppRadii.full,
                      ),
                      child: Text(
                        isLoadingCounts ? '...' : '$totalAds',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.isDark(context)
                              ? DealOneTokens.amberWarm
                              : DealOneTokens.navy,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  isArabic
                      ? 'إدارة إعلاناتك ومتابعة حالتها وأدائها'
                      : 'Manage your listings, statuses, and performance',
                  style: TextStyle(
                    fontSize: 12,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const Key('my_ads_toggle_selection_button'),
            tooltip: isSelectionMode
                ? (isArabic ? 'إلغاء التحديد' : 'Cancel selection')
                : (isArabic ? 'تحديد متعدد' : 'Bulk select'),
            style: IconButton.styleFrom(
              backgroundColor: isSelectionMode
                  ? DealOneTokens.amberWarm.withValues(alpha: 0.18)
                  : DealOneTokens.softTileBgOf(context),
              foregroundColor: isSelectionMode
                  ? DealOneTokens.amberWarm
                  : DealOneTokens.textPrimaryOf(context),
            ),
            onPressed: onToggleSelectionMode,
            icon: Icon(
              isSelectionMode ? Icons.close_rounded : Icons.checklist_rounded,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          FilledButton.icon(
            key: const Key('my_ads_create_button'),
            style: FilledButton.styleFrom(
              backgroundColor: DealOneTokens.navy,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              shape: const RoundedRectangleBorder(borderRadius: AppRadii.md),
            ),
            onPressed: onCreateAd,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(
              isArabic ? 'إعلان جديد' : 'New Ad',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
