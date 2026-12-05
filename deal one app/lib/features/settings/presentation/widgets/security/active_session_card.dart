import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/settings/domain/entities/user_settings_entities.dart';

/// Displays an individual active session with human-readable device info,
/// current-session indicator, timestamps, and revoke action.
class ActiveSessionCard extends StatelessWidget {
  final UserActiveSessionEntity session;
  final bool isRevoking;
  final VoidCallback? onRevoke;

  const ActiveSessionCard({
    super.key,
    required this.session,
    this.isRevoking = false,
    this.onRevoke,
  });

  (String, IconData) _parseDevice(String? ua, bool isArabic) {
    final raw = (ua ?? '').trim();
    if (raw.isEmpty) {
      return (
        isArabic ? 'جهاز غير معروف' : 'Unknown Device',
        Icons.devices_rounded,
      );
    }
    final lower = raw.toLowerCase();
    if (lower.contains('android')) {
      return ('Android', Icons.phone_android_rounded);
    }
    if (lower.contains('iphone') || lower.contains('ios')) {
      return ('iPhone / iOS', Icons.phone_iphone_rounded);
    }
    if (lower.contains('ipad')) {
      return ('iPad', Icons.tablet_mac_rounded);
    }
    if (lower.contains('mac os') || lower.contains('macintosh')) {
      return ('macOS', Icons.laptop_mac_rounded);
    }
    if (lower.contains('windows')) {
      return ('Windows', Icons.desktop_windows_rounded);
    }
    if (lower.contains('linux')) {
      return ('Linux', Icons.computer_rounded);
    }
    if (lower.contains('dart') || lower.contains('flutter')) {
      return (
        isArabic ? 'تطبيق Deal One' : 'Deal One Mobile App',
        Icons.smartphone_rounded,
      );
    }
    return (
      raw.length > 42 ? '${raw.substring(0, 42)}…' : raw,
      Icons.devices_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final (deviceLabel, icon) = _parseDevice(session.userAgent, isArabic);
    final dateFmt = DateFormat('yyyy-MM-dd HH:mm');
    final lastUsed = dateFmt.format(session.lastUsedAt.toLocal());
    final expires = DateFormat('yyyy-MM-dd')
        .format(session.expiresAt.toLocal());

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: DealOneTokens.cardDecoration(context).copyWith(
        border: session.isCurrent
            ? Border.all(
                color: DealOneTokens.successGreen.withValues(alpha: 0.5),
                width: 1.4,
              )
            : Border.all(color: DealOneTokens.cardBorderOf(context)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: session.isCurrent
                  ? DealOneTokens.successGreen.withValues(alpha: 0.12)
                  : DealOneTokens.softTileBgOf(context),
              borderRadius: AppRadii.md,
            ),
            child: Icon(
              icon,
              size: 22,
              color: session.isCurrent
                  ? DealOneTokens.successGreen
                  : DealOneTokens.textPrimaryOf(context),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        deviceLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: DealOneTokens.textPrimaryOf(context),
                        ),
                      ),
                    ),
                    if (session.isCurrent)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: DealOneTokens.successGreen.withValues(
                            alpha: 0.12,
                          ),
                          borderRadius: AppRadii.full,
                        ),
                        child: Text(
                          isArabic ? 'الجهاز الحالي' : 'Current Device',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: DealOneTokens.successGreen,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'IP: ${session.ipAddress}',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isArabic
                      ? 'آخر نشاط: $lastUsed • تنتهي: $expires'
                      : 'Last active: $lastUsed • Expires: $expires',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ),
                if (!session.isCurrent && onRevoke != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: DealOneTokens.dangerRed,
                        side: BorderSide(
                          color: DealOneTokens.dangerRed.withValues(
                            alpha: 0.45,
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        minimumSize: const Size(0, 34),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadii.sm,
                        ),
                      ),
                      onPressed: isRevoking ? null : onRevoke,
                      icon: isRevoking
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: DealOneTokens.dangerRed,
                              ),
                            )
                          : const Icon(Icons.logout_rounded, size: 15),
                      label: Text(
                        isArabic ? 'إنهاء الجلسة' : 'Revoke Session',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
