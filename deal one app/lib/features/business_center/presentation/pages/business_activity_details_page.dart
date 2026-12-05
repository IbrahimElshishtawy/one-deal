import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/business_center/presentation/providers/business_activities_provider.dart';
import 'package:market_space/features/business_center/presentation/widgets/activities/business_activity_status_badge.dart';
import 'package:market_space/features/business_center/presentation/widgets/common/business_center_state_widgets.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';

class BusinessActivityDetailsPage extends ConsumerWidget {
  final String activityId;

  const BusinessActivityDetailsPage({super.key, required this.activityId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final detailsAsync = ref.watch(businessActivityDetailsProvider(activityId));

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        title: Text(isArabic ? 'تفاصيل النشاط التجاري' : 'Activity Details'),
      ),
      body: detailsAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator.adaptive()),
        error: (_, _) => Padding(
          padding: EdgeInsets.all(hPad),
          child: BusinessCenterErrorWidget(
            message: isArabic
                ? 'تعذر تحميل تفاصيل النشاط'
                : 'Failed to load activity details',
            onRetry: () =>
                ref.invalidate(businessActivityDetailsProvider(activityId)),
          ),
        ),
        data: (activity) {
          final slug = activity.section.slug;
          return ListView(
            padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 32),
            children: [
              BusinessCenterSectionShell(
                title: activity.section.name(isArabic),
                icon: Icons.storefront_rounded,
                trailing: BusinessActivityStatusBadge(status: activity.status),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (activity.activityName(isArabic) != null) ...[
                      Text(
                        activity.activityName(isArabic)!,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: DealOneTokens.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                    Text(
                      isArabic
                          ? 'الإعلانات النشطة: ${activity.activeListingsCount}'
                          : 'Active listings: ${activity.activeListingsCount}',
                      style: TextStyle(
                        fontSize: 13,
                        color: DealOneTokens.textSecondaryOf(context),
                      ),
                    ),
                    if (activity.permissions.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        isArabic ? 'الصلاحيات المفعّلة' : 'Enabled Permissions',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: DealOneTokens.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: activity.permissions
                            .map(
                              (p) => Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  p,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (activity.isApproved)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            final mode =
                                slug == MapCategoryRegistry.servicesSlug
                                ? 'services'
                                : slug ==
                                      MapCategoryRegistry.buildingMaterialsSlug
                                ? 'products'
                                : 'listings';
                            context.push(
                              RouteNames.sellerManagementFor(slug, mode),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: DealOneTokens.navy,
                            foregroundColor: Colors.white,
                          ),
                          child: Text(
                            isArabic
                                ? 'فتح لوحة إدارة القسم'
                                : 'Open Section Dashboard',
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () => context.push(
                            RouteNames.sectionOnboardingFor(slug),
                          ),
                          child: Text(activity.section.joinCta(isArabic)),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
