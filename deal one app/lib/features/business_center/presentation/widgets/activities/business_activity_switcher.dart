import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/business_center/domain/entities/business_center_entities.dart';
import 'package:market_space/features/business_center/presentation/providers/business_center_overview_provider.dart';

class BusinessActivitySwitcher extends ConsumerWidget {
  final List<BusinessActivityEntity> approvedActivities;

  const BusinessActivitySwitcher({super.key, required this.approvedActivities});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (approvedActivities.length <= 1) {
      return const SizedBox.shrink();
    }
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final selected = ref.watch(businessCenterSelectedSectionProvider);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: ChoiceChip(
              label: Text(isArabic ? 'كل الأنشطة' : 'All Activities'),
              selected: selected == null,
              onSelected: (_) =>
                  ref
                          .read(businessCenterSelectedSectionProvider.notifier)
                          .state =
                      null,
            ),
          ),
          ...approvedActivities.map((act) {
            final slug = act.section.slug;
            return Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                key: Key('activity_switcher_$slug'),
                label: Text(act.section.name(isArabic)),
                selected: selected == slug,
                onSelected: (_) =>
                    ref
                            .read(
                              businessCenterSelectedSectionProvider.notifier,
                            )
                            .state =
                        slug,
              ),
            );
          }),
        ],
      ),
    );
  }
}
