import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/features/business_center/presentation/providers/business_inquiries_provider.dart';
import 'package:market_space/features/business_center/presentation/widgets/common/business_center_state_widgets.dart';

class BusinessInquiriesWidget extends ConsumerWidget {
  const BusinessInquiriesWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final inquiriesAsync = ref.watch(businessInquiriesProvider);

    return BusinessCenterSectionShell(
      key: const Key('business_inquiries_widget'),
      title: isArabic ? 'استفسارات وطلبات العملاء' : 'Customer Inquiries',
      icon: Icons.support_agent_rounded,
      child: inquiriesAsync.when(
        loading: () => const BusinessCenterLoadingWidget(),
        error: (_, _) => BusinessCenterErrorWidget(
          message: isArabic
              ? 'فشل تحميل استفسارات العملاء'
              : 'Failed to load customer inquiries',
          onRetry: () => ref.invalidate(businessInquiriesProvider),
        ),
        data: (data) {
          if (data.total == 0) {
            return BusinessCenterEmptyWidget(
              icon: Icons.inbox_outlined,
              title: isArabic ? 'لا توجد استفسارات حالياً' : 'No inquiries yet',
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      '${isArabic ? 'جديد' : 'New'}: ${data.newCount}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      '${isArabic ? 'قيد المتابعة' : 'Pending'}: ${data.pending}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      '${isArabic ? 'تم الرد' : 'Responded'}: ${data.responded}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      '${isArabic ? 'مغلق' : 'Closed'}: ${data.closed}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...data.items
                  .take(3)
                  .map(
                    (inq) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        inq.relatedTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: DealOneTokens.textPrimaryOf(context),
                        ),
                      ),
                      subtitle: Text(
                        '${inq.customerName} • ${inq.sectionSlug}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: DealOneTokens.textSecondaryOf(context),
                        ),
                      ),
                      trailing: Text(
                        inq.status.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
