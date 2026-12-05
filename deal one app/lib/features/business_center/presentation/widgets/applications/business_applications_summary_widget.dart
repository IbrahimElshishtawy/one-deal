import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/business_center/presentation/providers/business_applications_provider.dart';
import 'package:market_space/features/business_center/presentation/widgets/activities/business_activity_status_badge.dart';
import 'package:market_space/features/business_center/presentation/widgets/common/business_center_state_widgets.dart';

class BusinessApplicationsSummaryWidget extends ConsumerWidget {
  const BusinessApplicationsSummaryWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final appsAsync = ref.watch(businessApplicationsProvider);

    return BusinessCenterSectionShell(
      key: const Key('business_applications_summary_widget'),
      title: isArabic
          ? 'طلبات الانضمام والتوثيق'
          : 'Applications & Verification',
      icon: Icons.verified_user_outlined,
      trailing: TextButton(
        onPressed: () => context.push(RouteNames.myMemberships),
        child: Text(isArabic ? 'عرض الكل' : 'View All'),
      ),
      child: appsAsync.when(
        loading: () => const BusinessCenterLoadingWidget(),
        error: (_, _) => BusinessCenterErrorWidget(
          message: isArabic
              ? 'فشل تحميل طلبات الانضمام'
              : 'Failed to load applications',
          onRetry: () => ref.invalidate(businessApplicationsProvider),
        ),
        data: (apps) {
          if (apps.isEmpty) {
            return BusinessCenterEmptyWidget(
              icon: Icons.assignment_outlined,
              title: isArabic
                  ? 'لا توجد طلبات انضمام مقدمة بعد'
                  : 'No membership applications yet',
              actionLabel: isArabic ? 'تقديم طلب جديد' : 'Start Application',
              onAction: () => context.push(RouteNames.myMemberships),
            );
          }

          return Column(
            children: apps.take(4).map((app) {
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  (app.applicationData['businessName'] ?? app.id).toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
                subtitle: app.rejectionReason != null
                    ? Text(
                        app.rejectionReason!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFFDC2626),
                        ),
                      )
                    : null,
                trailing: BusinessActivityStatusBadge(status: app.status),
                onTap: () => context.push(RouteNames.myMemberships),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
