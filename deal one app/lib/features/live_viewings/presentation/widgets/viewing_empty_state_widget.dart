import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';

class ViewingEmptyStateWidget extends StatelessWidget {
  final bool isArabic;
  final String? title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const ViewingEmptyStateWidget({
    super.key,
    required this.isArabic,
    this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: DealOneTokens.softTileBgOf(context),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.event_busy_rounded,
                size: 34,
                color: DealOneTokens.primaryAccentOf(context),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title ??
                  (isArabic
                      ? 'لا توجد معاينات مطابقة حالياً'
                      : 'No property viewings found'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: DealOneTokens.textPrimaryOf(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle ??
                  (isArabic
                      ? 'جرّب تغيير الفلاتر أو استعراض المعاينات القادمة.'
                      : 'Try adjusting your filters or check upcoming viewings.'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: DealOneTokens.navy,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
