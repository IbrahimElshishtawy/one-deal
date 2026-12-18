import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';

/// Shared, synchronized favorite heart button for all product cards,
/// listing details, and comparison screens.
///
/// - Watches [favoriteIdsProvider] with `.select()` for O(1) minimal rebuilds.
/// - Performs immediate optimistic UI updates with automatic rollback on failure.
/// - Handles guest users by preserving the intended favorite action and routing to login.
/// - Includes a subtle scale + icon crossfade micro-interaction.
class FavoriteHeartButton extends ConsumerStatefulWidget {
  final String listingId;
  final ListingItem? listing;
  final double size;
  final double iconSize;
  final Color? activeColor;
  final Color? inactiveColor;
  final Color? backgroundColor;
  final bool showBorder;
  final VoidCallback? onAuthRequired;

  const FavoriteHeartButton({
    super.key,
    required this.listingId,
    this.listing,
    this.size = 34,
    this.iconSize = 18,
    this.activeColor,
    this.inactiveColor,
    this.backgroundColor,
    this.showBorder = true,
    this.onAuthRequired,
  });

  @override
  ConsumerState<FavoriteHeartButton> createState() =>
      _FavoriteHeartButtonState();
}

class _FavoriteHeartButtonState extends ConsumerState<FavoriteHeartButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.24)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.24, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 55,
      ),
    ]).animate(_pulseController);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    HapticFeedback.selectionClick();
    final isAuthenticated = ref.read(sessionProvider).isAuthenticated;
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    if (!isAuthenticated) {
      ref.read(pendingFavoriteListingIdProvider.notifier).state =
          widget.listingId;
      if (widget.onAuthRequired != null) {
        widget.onAuthRequired!();
        return;
      }
      if (!mounted) return;
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        final currentUri = GoRouterState.of(context).uri.toString();
        final encoded = Uri.encodeComponent(currentUri);
        router.push('${RouteNames.login}?redirect=$encoded');
      } else {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              isArabic
                  ? 'يرجى تسجيل الدخول لحفظ الإعلان في المفضلة.'
                  : 'Please sign in to save this listing to favorites.',
            ),
          ),
        );
      }
      return;
    }

    _pulseController.forward(from: 0);

    final result = await ref
        .read(favoritesProvider.notifier)
        .toggleFavoriteWithResult(widget.listingId, listing: widget.listing);

    if (!mounted) return;
    if (result.rolledBack) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            isArabic
                ? 'تعذر تحديث المفضلة. تم استعادة الحالة السابقة.'
                : 'Could not update favorite. Previous state restored.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFav = ref.watch(
      favoriteIdsProvider.select((ids) => ids.contains(widget.listingId)),
    );
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final resolvedActive = widget.activeColor ?? const Color(0xFFEF4444);
    final resolvedInactive =
        widget.inactiveColor ??
        (isDark ? Colors.white.withValues(alpha: 0.9) : AppColors.textSecondary);
    final resolvedBg =
        widget.backgroundColor ??
        (isDark
            ? const Color(0xFF0F172A).withValues(alpha: 0.80)
            : Colors.white.withValues(alpha: 0.92));

    return Semantics(
      button: true,
      toggled: isFav,
      label: isFav
          ? (isArabic ? 'إزالة من المفضلة' : 'Remove from favorites')
          : (isArabic ? 'إضافة إلى المفضلة' : 'Add to favorites'),
      child: Material(
        color: resolvedBg,
        shape: CircleBorder(
          side: widget.showBorder
              ? BorderSide(
                  color: isFav
                      ? resolvedActive.withValues(alpha: 0.55)
                      : (isDark
                            ? Colors.white.withValues(alpha: 0.14)
                            : Colors.black.withValues(alpha: 0.08)),
                )
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('favorite_heart_${widget.listingId}'),
          onTap: _handleTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: Center(
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (child, anim) =>
                      FadeTransition(opacity: anim, child: child),
                  child: Icon(
                    isFav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    key: ValueKey<bool>(isFav),
                    size: widget.iconSize,
                    color: isFav ? resolvedActive : resolvedInactive,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
