import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';

class ViewingHeaderWidget extends StatelessWidget {
  final bool isArabic;
  final int totalCount;
  final VoidCallback onAddViewingTap;
  final VoidCallback onMyBookingsTap;
  final bool isAuthenticated;

  const ViewingHeaderWidget({
    super.key,
    required this.isArabic,
    required this.totalCount,
    required this.onAddViewingTap,
    required this.onMyBookingsTap,
    required this.isAuthenticated,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [DealOneTokens.navy, DealOneTokens.navyDeep],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.live_tv_rounded,
                  color: DealOneTokens.amberWarm,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic
                          ? 'المعاينات الحية للعقارات'
                          : 'Live Property Viewings',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isArabic
                          ? 'احجز مقعدك في معاينة فعلية أو فيديو مباشر لعقارات موثقة ($totalCount)'
                          : 'Reserve your spot in verified physical or video viewings ($totalCount)',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: onAddViewingTap,
                icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                label: Text(isArabic ? 'إضافة معاينة' : 'Add Viewing'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: DealOneTokens.amber,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (isAuthenticated)
                OutlinedButton.icon(
                  onPressed: onMyBookingsTap,
                  icon: const Icon(Icons.bookmark_added_outlined, size: 17),
                  label: Text(isArabic ? 'حجوزاتي' : 'My Bookings'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
