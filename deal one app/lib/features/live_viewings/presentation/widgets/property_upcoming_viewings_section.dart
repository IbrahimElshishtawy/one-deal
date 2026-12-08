import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/live_viewings/application/providers/live_viewings_providers.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_date_time_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_status_badge_widget.dart';

class PropertyUpcomingViewingsSection extends ConsumerWidget {
  final String propertyId;

  const PropertyUpcomingViewingsSection({
    super.key,
    required this.propertyId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final viewingsAsync = ref.watch(propertyUpcomingViewingsProvider(propertyId));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: DealOneTokens.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.live_tv_rounded,
                color: DealOneTokens.amber,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isArabic ? 'المعاينات الحية القادمة' : 'Upcoming Live Viewings',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.push(
                  '${RouteNames.liveViewings}?propertyId=$propertyId',
                ),
                child: Text(
                  isArabic ? 'مشاهدة الكل' : 'View All',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          viewingsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
            error: (_, __) => Text(
              isArabic
                  ? 'تعذر تحميل المعاينات القادمة لهذا العقار.'
                  : 'Unable to load upcoming viewings for this property.',
              style: TextStyle(
                fontSize: 12.5,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
            data: (viewings) {
              if (viewings.isEmpty) {
                return Row(
                  children: [
                    Expanded(
                      child: Text(
                        isArabic
                            ? 'لا توجد معاينات حية مجدولة حالياً لهذا العقار.'
                            : 'No live viewings scheduled for this property yet.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: DealOneTokens.textSecondaryOf(context),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.push(RouteNames.liveViewings),
                      child: Text(isArabic ? 'تصفح المعاينات' : 'Explore'),
                    ),
                  ],
                );
              }

              return Column(
                children: viewings.take(3).map((v) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      onTap: () => context.push(
                        RouteNames.liveViewingDetailFor(v.id),
                      ),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: DealOneTokens.softTileBgOf(context),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: DealOneTokens.cardBorderOf(context),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    v.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: DealOneTokens.textPrimaryOf(context),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ViewingStatusBadgeWidget(
                                  status: v.status,
                                  isArabic: isArabic,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ViewingDateTimeWidget(
                              scheduledDate: v.scheduledDate,
                              startTime: v.startTime,
                              endTime: v.endTime,
                              compact: true,
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  v.viewingType.label(isArabic: isArabic),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: DealOneTokens.primaryAccentOf(context),
                                  ),
                                ),
                                Text(
                                  v.isFull
                                      ? (isArabic ? 'مكتمل' : 'Full')
                                      : (isArabic
                                          ? 'متبقي ${v.availableSlots} مقاعد'
                                          : '${v.availableSlots} slots left'),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: v.isFull
                                        ? DealOneTokens.dangerRed
                                        : DealOneTokens.successGreen,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
