import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/loading/loading.dart';
import 'package:market_space/features/universal_listing/domain/repositories/universal_listing_repository.dart';

class UleLoadingState extends StatelessWidget {
  const UleLoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProductDetailSkeleton();
  }
}

class UleErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const UleErrorState({
    super.key,
    required this.error,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    UleErrorKind kind = UleErrorKind.unknown;
    String message = isArabic
        ? 'تعذر تحميل تفاصيل العنصر.'
        : 'Unable to load listing details.';

    if (error is UleException) {
      final ex = error as UleException;
      kind = ex.kind;
      message = ex.message;
    }

    final icon = switch (kind) {
      UleErrorKind.notFound => Icons.search_off_rounded,
      UleErrorKind.unauthorized => Icons.lock_outline_rounded,
      UleErrorKind.network => Icons.wifi_off_rounded,
      UleErrorKind.server => Icons.cloud_off_rounded,
      UleErrorKind.unknown => Icons.error_outline_rounded,
    };

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            if (kind != UleErrorKind.notFound &&
                kind != UleErrorKind.unauthorized) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
