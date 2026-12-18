import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/features/comparison/application/providers/product_comparison_provider.dart';
import 'package:market_space/features/comparison/domain/models/comparison_models.dart';

/// Executes a comparison toggle with localized user feedback for limit,
/// category compatibility, and quick navigation to `/compare`.
ComparisonActionResult handleCompareCandidateTap(
  BuildContext context,
  WidgetRef ref,
  ComparisonCandidate candidate,
) {
  HapticFeedback.selectionClick();
  final isArabic = Directionality.of(context) == TextDirection.rtl;
  final result = ref
      .read(productComparisonProvider.notifier)
      .toggleCandidate(candidate);

  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return result;
  messenger.hideCurrentSnackBar();

  switch (result.status) {
    case ComparisonActionStatus.limitReached:
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            isArabic
                ? 'يمكنك مقارنة ٣ منتجات كحد أقصى في نفس الوقت.'
                : 'You can compare up to 3 products at a time.',
          ),
          action: SnackBarAction(
            label: isArabic ? 'عرض المقارنة' : 'Compare',
            onPressed: () => GoRouter.maybeOf(context)?.push(RouteNames.compare),
          ),
        ),
      );
    case ComparisonActionStatus.incompatibleCategory:
      final groupLabel =
          result.activeGroup?.label(isArabic: isArabic) ??
          (isArabic ? 'نفس الفئة' : 'the same category');
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            isArabic
                ? 'لا يمكن مقارنة منتجات من فئات مختلفة. القائمة الحالية مخصصة لـ ($groupLabel).'
                : 'Cannot compare incompatible categories. Current list is for $groupLabel.',
          ),
          action: SnackBarAction(
            label: isArabic ? 'مسح القائمة' : 'Clear',
            onPressed: () =>
                ref.read(productComparisonProvider.notifier).clear(),
          ),
        ),
      );
    case ComparisonActionStatus.added:
      final ready = result.count >= kMinComparisonItems;
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          content: Text(
            ready
                ? (isArabic
                      ? 'تمت الإضافة للمقارنة (${result.count}/$kMaxComparisonItems) — جاهز للمقارنة'
                      : 'Added to compare (${result.count}/$kMaxComparisonItems) — ready')
                : (isArabic
                      ? 'تمت الإضافة للمقارنة (1/$kMaxComparisonItems) — اختر منتجاً آخر من نفس الفئة'
                      : 'Added to compare (1/$kMaxComparisonItems) — pick 1 more compatible item'),
          ),
          action: ready
              ? SnackBarAction(
                  label: isArabic ? 'قارن الآن' : 'Compare Now',
                  onPressed: () =>
                      GoRouter.maybeOf(context)?.push(RouteNames.compare),
                )
              : null,
        ),
      );
    case ComparisonActionStatus.removed:
    case ComparisonActionStatus.alreadySelected:
      break;
  }

  return result;
}

/// Compact circular compare toggle button designed to sit cleanly alongside
/// [FavoriteHeartButton] on product cards without increasing card height.
class CompareToggleButton extends ConsumerWidget {
  final ComparisonCandidate candidate;
  final double size;
  final double iconSize;
  final Color? activeColor;
  final Color? inactiveColor;
  final Color? backgroundColor;
  final bool showBorder;

  const CompareToggleButton({
    super.key,
    required this.candidate,
    this.size = 34,
    this.iconSize = 17,
    this.activeColor,
    this.inactiveColor,
    this.backgroundColor,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSelected = ref.watch(
      productComparisonProvider.select((s) => s.contains(candidate.id)),
    );
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final resolvedActive = activeColor ?? const Color(0xFF3B82F6);
    final resolvedInactive =
        inactiveColor ??
        (isDark ? Colors.white.withValues(alpha: 0.9) : AppColors.textSecondary);
    final resolvedBg =
        backgroundColor ??
        (isSelected
            ? resolvedActive.withValues(alpha: isDark ? 0.28 : 0.14)
            : (isDark
                  ? const Color(0xFF0F172A).withValues(alpha: 0.80)
                  : Colors.white.withValues(alpha: 0.92)));

    return Semantics(
      button: true,
      toggled: isSelected,
      label: isSelected
          ? (isArabic ? 'إزالة من المقارنة' : 'Remove from comparison')
          : (isArabic ? 'إضافة للمقارنة' : 'Add to comparison'),
      child: Material(
        color: resolvedBg,
        shape: CircleBorder(
          side: showBorder
              ? BorderSide(
                  color: isSelected
                      ? resolvedActive
                      : (isDark
                            ? Colors.white.withValues(alpha: 0.14)
                            : Colors.black.withValues(alpha: 0.08)),
                )
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('compare_toggle_${candidate.id}'),
          onTap: () => handleCompareCandidateTap(context, ref, candidate),
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: size,
            height: size,
            child: Center(
              child: Icon(
                isSelected
                    ? Icons.compare_arrows_rounded
                    : Icons.compare_arrows_outlined,
                size: iconSize,
                color: isSelected ? resolvedActive : resolvedInactive,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
