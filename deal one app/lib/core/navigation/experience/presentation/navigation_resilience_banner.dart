import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/navigation/experience/domain/navigation_experience_models.dart';
import 'package:market_space/core/navigation/experience/state/navigation_experience_providers.dart';

/// Displays a non-blocking resilience banner when the app is offline or using
/// stale/fallback navigation configuration, with a one-tap Retry action.
class NavigationResilienceBanner extends ConsumerWidget {
  final String? sectionSlug;

  const NavigationResilienceBanner({super.key, this.sectionSlug});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(navigationExperienceControllerProvider);
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    if (!state.isStale &&
        state.status != NavigationLoadStatus.error &&
        state.status != NavigationLoadStatus.offlineDefaults) {
      return const SizedBox.shrink();
    }

    final message = state.errorMessage ??
        (isArabic
            ? 'قد لا تكون بعض بيانات التنقل محدثة — يتم استخدام الإعدادات المحلية الآمنة.'
            : 'Navigation settings may be outdated — using safe local defaults.');

    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surfaceContainerHighest,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Theme.of(context).dividerColor),
          ),
        ),
        child: Row(
          children: [
            Icon(
              state.status == NavigationLoadStatus.offlineDefaults ||
                      state.status == NavigationLoadStatus.offlineCached
                  ? Icons.wifi_off_rounded
                  : Icons.info_outline_rounded,
              size: 18,
              color: colorScheme.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: state.status == NavigationLoadStatus.loading
                  ? null
                  : () => ref
                      .read(navigationExperienceControllerProvider.notifier)
                      .refresh(force: true, sectionSlug: sectionSlug),
              child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Section-scoped or Global Maintenance Mode overlay that preserves Deal One's
/// Premium Dark Material 3 theme and allows users to return to Global Home
/// when only a single section is under maintenance.
class SectionMaintenanceView extends StatelessWidget {
  final MaintenanceRule rule;
  final VoidCallback? onGoHome;
  final VoidCallback? onRetry;

  const SectionMaintenanceView({
    super.key,
    required this.rule,
    this.onGoHome,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return _buildBody(context);
  }

  Widget _buildBody(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final message = isArabic ? rule.messageAr : rule.messageEn;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.construction_rounded,
                size: 40,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isArabic ? 'صيانة مؤقتة' : 'Temporary Maintenance',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                if (onRetry != null)
                  OutlinedButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(isArabic ? 'تحديث' : 'Refresh'),
                  ),
                if (onGoHome != null && rule.scope != 'global')
                  FilledButton.icon(
                    onPressed: onGoHome,
                    icon: const Icon(Icons.home_rounded, size: 18),
                    label: Text(isArabic ? 'العودة للرئيسية' : 'Back to Home'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
