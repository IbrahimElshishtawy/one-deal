import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/features/business_center/presentation/providers/business_center_overview_provider.dart';

class BusinessCenterHeader extends ConsumerWidget {
  const BusinessCenterHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final overviewAsync = ref.watch(businessCenterOverviewProvider);

    return Container(
      key: const Key('business_center_header'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1D3557), Color(0xFF284B7A)],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: AppRadii.lg,
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: AppRadii.md,
            ),
            child: const Icon(
              Icons.business_center_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: overviewAsync.when(
              loading: () => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isArabic
                        ? 'مركز الأنشطة التجارية'
                        : 'Business Activity Center',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isArabic
                        ? 'جاري تحميل بيانات نشاطك...'
                        : 'Loading business identity...',
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              ),
              error: (_, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isArabic
                        ? 'مركز الأنشطة التجارية'
                        : 'Business Activity Center',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isArabic
                        ? 'تعذر تحميل ملخص النشاط'
                        : 'Unable to load summary',
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              ),
              data: (overview) {
                final identityName = overview.businessIdentity?.displayName;
                final count = overview.approvedActivitiesCount;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic
                          ? 'مركز الأنشطة التجارية'
                          : 'Business Activity Center',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    if (identityName != null && identityName.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        identityName,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      isArabic
                          ? 'الأنشطة المعتمدة: $count'
                          : 'Approved Activities: $count',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          IconButton(
            key: const Key('business_center_header_settings_btn'),
            tooltip: isArabic ? 'إعدادات النشاط' : 'Business Settings',
            icon: const Icon(Icons.settings_outlined, color: Colors.white),
            onPressed: () => context.push(RouteNames.sellerSettings),
          ),
        ],
      ),
    );
  }
}
