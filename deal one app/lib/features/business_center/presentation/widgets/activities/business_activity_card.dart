import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/features/business_center/domain/entities/business_center_entities.dart';
import 'package:market_space/features/business_center/presentation/widgets/activities/business_activity_status_badge.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';
import 'package:market_space/features/membership/domain/entities/membership_entities.dart';

class BusinessActivityCard extends StatelessWidget {
  final BusinessActivityEntity activity;

  const BusinessActivityCard({super.key, required this.activity});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final slug = activity.section.slug;

    return Container(
      key: Key('business_activity_card_$slug'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DealOneTokens.pageBgOf(context),
        borderRadius: AppRadii.md,
        border: Border.all(color: DealOneTokens.cardBorderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity.section.name(isArabic),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: DealOneTokens.textPrimaryOf(context),
                      ),
                    ),
                    if (activity.activityName(isArabic) != null)
                      Text(
                        activity.activityName(isArabic)!,
                        style: TextStyle(
                          fontSize: 12,
                          color: DealOneTokens.textSecondaryOf(context),
                        ),
                      ),
                  ],
                ),
              ),
              BusinessActivityStatusBadge(status: activity.status),
            ],
          ),
          if (activity.isApproved) ...[
            const SizedBox(height: 8),
            Text(
              isArabic
                  ? 'الإعلانات النشطة: ${activity.activeListingsCount}'
                  : 'Active listings: ${activity.activeListingsCount}',
              style: TextStyle(
                fontSize: 12,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    key: Key('activity_open_dashboard_$slug'),
                    onPressed: () {
                      final mode = slug == MapCategoryRegistry.servicesSlug
                          ? 'services'
                          : slug == MapCategoryRegistry.buildingMaterialsSlug
                          ? 'products'
                          : 'listings';
                      context.push(RouteNames.sellerManagementFor(slug, mode));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: DealOneTokens.navy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                    child: Text(isArabic ? 'لوحة القسم' : 'Dashboard'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  key: Key('activity_details_btn_$slug'),
                  onPressed: () => context.push(
                    RouteNames.businessActivityDetailsFor(activity.id),
                  ),
                  child: Text(isArabic ? 'التفاصيل' : 'Details'),
                ),
              ],
            ),
          ] else if (activity.status == SectionMembershipStatus.notApplied ||
              activity.status == SectionMembershipStatus.draft ||
              activity.status == SectionMembershipStatus.rejected ||
              activity.status ==
                  SectionMembershipStatus.needsMoreInformation) ...[
            if (activity.rejectionReason != null &&
                activity.rejectionReason!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                activity.rejectionReason!,
                style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626)),
              ),
            ],
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                key: Key('activity_apply_btn_$slug'),
                onPressed: () =>
                    context.push(RouteNames.sectionOnboardingFor(slug)),
                child: Text(
                  activity.status == SectionMembershipStatus.notApplied
                      ? activity.section.joinCta(isArabic)
                      : (isArabic
                            ? 'استكمال / إعادة التقديم'
                            : 'Continue / Resubmit'),
                ),
              ),
            ),
          ] else if (activity.status == SectionMembershipStatus.suspended &&
              activity.suspensionReason != null) ...[
            const SizedBox(height: 6),
            Text(
              activity.suspensionReason!,
              style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626)),
            ),
          ],
        ],
      ),
    );
  }
}
