import 'package:flutter/material.dart';

import 'package:market_space/core/update/app_update_policy.dart';
import 'package:market_space/core/update/app_update_service.dart';

class MandatoryUpdateScreen extends StatelessWidget {
  final AppUpdatePolicy policy;
  final AppVersion? installedVersion;
  final bool isMaintenance;
  final bool isUpdating;
  final UpdateFlowResult? lastFlowResult;
  final Future<UpdateFlowResult> Function() onUpdateNow;
  final Future<void> Function() onRecheck;

  const MandatoryUpdateScreen({
    super.key,
    required this.policy,
    this.installedVersion,
    this.isMaintenance = false,
    this.isUpdating = false,
    this.lastFlowResult,
    required this.onUpdateNow,
    required this.onRecheck,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final title = isMaintenance
        ? (isArabic ? 'صيانة مجدولة' : 'Scheduled Maintenance')
        : policy.updateTitle;

    final message = isMaintenance
        ? policy.maintenanceMessage
        : policy.updateMessage;

    String? flowFeedback;
    if (!isMaintenance && lastFlowResult != null) {
      switch (lastFlowResult!) {
        case UpdateFlowResult.storeUrlUnavailable:
          flowFeedback = isArabic
              ? 'رابط المتجر غير متاح حالياً. يرجى التحديث من المتجر مباشرة.'
              : 'Store link is unavailable. Please update directly from the store.';
        case UpdateFlowResult.cancelled:
          flowFeedback = isArabic
              ? 'هذا التحديث إلزامي للمتابعة.'
              : 'This update is required to continue using Deal One.';
        case UpdateFlowResult.failed:
          flowFeedback = isArabic
              ? 'تعذر إتمام التحديث. يرجى المحاولة مرة أخرى.'
              : 'Could not start the update. Please try again.';
        case UpdateFlowResult.completed:
        case UpdateFlowResult.storeOpened:
          flowFeedback = null;
      }
    }

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: (isMaintenance
                                ? colorScheme.tertiary
                                : colorScheme.primary)
                            .withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isMaintenance
                            ? Icons.build_circle_outlined
                            : Icons.system_security_update_rounded,
                        size: 56,
                        color: isMaintenance
                            ? colorScheme.tertiary
                            : colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (!isMaintenance && installedVersion != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'v${installedVersion!.semanticString} (${installedVersion!.buildNumber}) → v${policy.latestVersion} (${policy.latestBuildNumber})',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    if (!isMaintenance && policy.releaseNotes.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest.withValues(
                            alpha: 0.5,
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          policy.releaseNotes,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                    if (flowFeedback != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        flowFeedback,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.error,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    if (!isMaintenance)
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: isUpdating ? null : onUpdateNow,
                          child: isUpdating
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  isArabic ? 'تحديث الآن' : 'Update Now',
                                ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: OutlinedButton(
                        onPressed: isUpdating ? null : onRecheck,
                        child: Text(
                          isArabic ? 'إعادة التحقق' : 'Check Again',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
