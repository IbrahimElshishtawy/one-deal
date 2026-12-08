import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/live_viewings/application/providers/live_viewings_providers.dart';
import 'package:market_space/features/live_viewings/domain/models/property_viewing_models.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_date_time_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_empty_state_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_error_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_location_widget.dart';

class MyViewingBookingsPage extends ConsumerWidget {
  const MyViewingBookingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final bookingsAsync = ref.watch(myBookedViewingsProvider);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        elevation: 0,
        title: Text(
          isArabic ? 'حجوزاتي في المعاينات' : 'My Viewing Bookings',
          style: TextStyle(
            color: DealOneTokens.textPrimaryOf(context),
            fontWeight: FontWeight.w800,
            fontSize: 16.5,
          ),
        ),
      ),
      body: bookingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => ViewingErrorWidget(
          isArabic: isArabic,
          message: ErrorPresenter.present(err, isArabic: isArabic).message,
          onRetry: () => ref.invalidate(myBookedViewingsProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return ViewingEmptyStateWidget(
              isArabic: isArabic,
              title: isArabic
                  ? 'لا توجد حجوزات معاينات بعد'
                  : 'No viewing bookings yet',
              subtitle: isArabic
                  ? 'تصفح المعاينات الحية واحجز مقعدك في العقار المناسب لك.'
                  : 'Browse live property viewings and reserve your slot.',
              actionLabel: isArabic ? 'تصفح المعاينات' : 'Browse Viewings',
              onAction: () => context.push(RouteNames.liveViewings),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(myBookedViewingsProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final booking = items[index];
                final v = booking.viewing;
                final isConfirmed =
                    booking.status == ViewingBookingStatus.confirmed;

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: DealOneTokens.cardDecoration(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              v.title,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: DealOneTokens.textPrimaryOf(context),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isConfirmed
                                  ? DealOneTokens.successSoftBg
                                  : DealOneTokens.dangerSoftBg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              booking.status.label(isArabic: isArabic),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: isConfirmed
                                    ? DealOneTokens.successGreen
                                    : DealOneTokens.dangerRed,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        v.property.title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: DealOneTokens.primaryAccentOf(context),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ViewingDateTimeWidget(
                        scheduledDate: v.scheduledDate,
                        startTime: v.startTime,
                        endTime: v.endTime,
                        compact: true,
                      ),
                      const SizedBox(height: 6),
                      ViewingLocationWidget(location: v.location),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => context.push(
                                RouteNames.listingDetailFor(v.propertyId),
                              ),
                              child: Text(
                                isArabic ? 'عرض العقار' : 'Property',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => context.push(
                                RouteNames.liveViewingDetailFor(v.id),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: DealOneTokens.navy,
                                foregroundColor: Colors.white,
                              ),
                              child: Text(
                                isArabic ? 'تفاصيل المعاينة' : 'Details',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
