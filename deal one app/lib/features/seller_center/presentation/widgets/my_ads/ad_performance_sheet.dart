import 'package:flutter/material.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';

/// Bottom sheet displaying real, backend-sourced performance metrics for an ad.
/// Never invents 7-day or 30-day time-series numbers when the backend does not
/// expose per-listing time-series analytics.
class AdPerformanceSheet extends StatelessWidget {
  final SellerListingItemEntity ad;

  const AdPerformanceSheet({super.key, required this.ad});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: DealOneTokens.cardBorderOf(context),
                  borderRadius: AppRadii.full,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              isArabic ? 'تفاصيل أداء الإعلان' : 'Advertisement Performance',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: DealOneTokens.textPrimaryOf(context),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              ad.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.9,
              children: [
                _MetricCard(
                  icon: Icons.visibility_outlined,
                  label: isArabic ? 'إجمالي المشاهدات' : 'Total Views',
                  value: '${ad.viewsCount}',
                  accent: AppColors.info,
                ),
                _MetricCard(
                  icon: Icons.favorite_border_rounded,
                  label: isArabic ? 'الإضافة للمفضلة' : 'Favorites',
                  value: '${ad.favoritesCount}',
                  accent: DealOneTokens.dangerRed,
                ),
                _MetricCard(
                  icon: Icons.chat_bubble_outline_rounded,
                  label: isArabic ? 'الرسائل والاستفسارات' : 'Inquiries',
                  value: '${ad.inquiriesCount}',
                  accent: DealOneTokens.successGreen,
                ),
                _MetricCard(
                  icon: Icons.phone_in_talk_outlined,
                  label: isArabic ? 'كشف رقم التواصل' : 'Contact Reveals',
                  value: '${ad.contactRevealsCount}',
                  accent: DealOneTokens.amberWarm,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: DealOneTokens.softTileBgOf(context),
                borderRadius: AppRadii.md,
                border: Border.all(
                  color: DealOneTokens.cardBorderOf(context),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.insights_outlined,
                    size: 18,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isArabic
                          ? 'توزيع المشاهدات الزمني (آخر 7 أيام / 30 يوماً) لكل إعلان غير متاح حالياً من الخادم؛ يتم عرض الإحصائيات الفعلية المسجّلة فقط.'
                          : 'Per-listing 7-day / 30-day time-series views are not yet exposed by the backend; only real recorded metrics are shown.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: DealOneTokens.textSecondaryOf(context),
                      ),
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

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DealOneTokens.cardSurfaceOf(context),
        borderRadius: AppRadii.md,
        border: Border.all(color: DealOneTokens.cardBorderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: DealOneTokens.textPrimaryOf(context),
            ),
          ),
        ],
      ),
    );
  }
}
