import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class OtaRestartBanner extends StatelessWidget {
  final int? nextPatchNumber;
  final VoidCallback onDismiss;
  final VoidCallback? onCloseToApply;

  const OtaRestartBanner({
    super.key,
    this.nextPatchNumber,
    required this.onDismiss,
    this.onCloseToApply,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Material(
            elevation: 6,
            borderRadius: BorderRadius.circular(14),
            color: colorScheme.inverseSurface,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    Icons.system_update_alt_rounded,
                    color: colorScheme.inversePrimary,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isArabic
                              ? 'تحديث جاهز للتطبيق'
                              : 'Update ready to apply',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colorScheme.onInverseSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isArabic
                              ? 'سيتم تفعيل التحديث تلقائياً عند إعادة تشغيل التطبيق.'
                              : 'Restart the app to apply the latest improvements.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onInverseSurface.withValues(
                              alpha: 0.85,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: onDismiss,
                    child: Text(
                      isArabic ? 'لاحقاً' : 'Later',
                      style: TextStyle(color: colorScheme.onInverseSurface),
                    ),
                  ),
                  if (onCloseToApply != null)
                    TextButton(
                      onPressed: () {
                        onCloseToApply!.call();
                      },
                      child: Text(
                        isArabic ? 'إغلاق' : 'Restart',
                        style: TextStyle(
                          color: colorScheme.inversePrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static void closeAppForRestart() {
    SystemNavigator.pop();
  }
}
