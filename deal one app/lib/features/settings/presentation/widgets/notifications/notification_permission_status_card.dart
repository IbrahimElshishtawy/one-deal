import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';

/// Displays sync state and device push notification permission guidance.
class NotificationPermissionStatusCard extends StatelessWidget {
  final bool pushEnabled;
  final bool isSaving;

  const NotificationPermissionStatusCard({
    super.key,
    required this.pushEnabled,
    this.isSaving = false,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final color = pushEnabled
        ? DealOneTokens.primaryAccentOf(context)
        : DealOneTokens.amber;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: AppRadii.lg,
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            pushEnabled
                ? Icons.notifications_active_outlined
                : Icons.notifications_off_outlined,
            size: 20,
            color: color,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pushEnabled
                      ? (isArabic
                            ? 'إشعارات الجهاز مفعّلة في حسابك'
                            : 'Push notifications enabled for your account')
                      : (isArabic
                            ? 'إشعارات الجهاز متوقفة مؤقتاً'
                            : 'Push notifications are paused'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isArabic
                      ? 'تُحفظ تفضيلاتك تلقائياً وتتم مزامنتها عبر جميع أجهزتك. لاستلام التنبيهات الفورية، تأكد من السماح للإشعارات من إعدادات النظام.'
                      : 'Preferences are synced automatically across all your devices. Ensure system notifications are allowed in device settings to receive push alerts.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ),
              ],
            ),
          ),
          if (isSaving) ...[
            const SizedBox(width: 8),
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ],
        ],
      ),
    );
  }
}
