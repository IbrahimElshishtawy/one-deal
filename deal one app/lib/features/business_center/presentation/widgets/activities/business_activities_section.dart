import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/business_center/presentation/providers/business_activities_provider.dart';
import 'package:market_space/features/business_center/presentation/widgets/activities/business_activity_card.dart';
import 'package:market_space/features/business_center/presentation/widgets/activities/business_activity_switcher.dart';
import 'package:market_space/features/business_center/presentation/widgets/common/business_center_state_widgets.dart';

class BusinessActivitiesSection extends ConsumerWidget {
  const BusinessActivitiesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final activitiesAsync = ref.watch(businessActivitiesProvider);

    return BusinessCenterSectionShell(
      key: const Key('business_activities_section'),
      title: isArabic ? 'أنشطتي التجارية بالأقسام' : 'Business Activities',
      icon: Icons.storefront_rounded,
      child: activitiesAsync.when(
        loading: () => BusinessCenterLoadingWidget(
          label: isArabic ? 'جاري تحميل الأنشطة...' : 'Loading activities...',
        ),
        error: (_, _) => BusinessCenterErrorWidget(
          message: isArabic
              ? 'فشل تحميل قائمة الأنشطة'
              : 'Failed to load business activities',
          onRetry: () => ref.invalidate(businessActivitiesProvider),
        ),
        data: (activities) {
          if (activities.isEmpty) {
            return BusinessCenterEmptyWidget(
              icon: Icons.storefront_outlined,
              title: isArabic ? 'لا توجد أقسام متاحة' : 'No sections available',
            );
          }

          final approved = activities.where((a) => a.isApproved).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (approved.length > 1) ...[
                BusinessActivitySwitcher(approvedActivities: approved),
                const SizedBox(height: 12),
              ],
              ...activities.map(
                (act) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: BusinessActivityCard(activity: act),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
