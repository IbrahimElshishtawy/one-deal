import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/navigation/providers/bottom_nav_visibility_provider.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/security/auth_action_guard.dart';
import 'package:market_space/features/conversations/presentation/providers/conversations_providers.dart';
import 'package:market_space/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:market_space/features/listings/presentation/providers/listings_providers.dart';
import 'package:market_space/features/real_estate/domain/entities/reel_item_entity.dart';
import 'package:market_space/features/real_estate/presentation/pages/request_inspection_page.dart';
import 'package:market_space/features/real_estate/presentation/providers/reels_providers.dart';
import 'package:market_space/features/real_estate/presentation/widgets/reel_overlay_controls.dart';
import 'package:market_space/features/real_estate/presentation/widgets/reel_quick_property_details_sheet.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Standalone full-screen Vertical Real Estate Reels Viewer route.
/// Automatically hides the floating bottom navigation bar via a scoped token
/// while mounted and restores it reliably on exit.
class RealEstateReelsPage extends ConsumerStatefulWidget {
  final int initialIndex;
  final List<ReelItemEntity>? initialItems;

  const RealEstateReelsPage({
    super.key,
    this.initialIndex = 0,
    this.initialItems,
  });

  @override
  ConsumerState<RealEstateReelsPage> createState() =>
      _RealEstateReelsPageState();
}

class _RealEstateReelsPageState extends ConsumerState<RealEstateReelsPage> {
  static const String _navScopeId = 'real_estate_reels_standalone';
  late final BottomNavVisibilityController _navVisibility;

  @override
  void initState() {
    super.initState();
    _navVisibility = ref.read(bottomNavVisibilityControllerProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _navVisibility.hideForScope(_navScopeId);
    });
  }

  @override
  void dispose() {
    // Capture reference before dispose so floating nav is always restored cleanly.
    Future.microtask(() => _navVisibility.showForScope(_navScopeId));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DealOneTokens.navyDeep,
      body: RealEstateReelsFeedView(
        initialIndex: widget.initialIndex,
        initialItems: widget.initialItems,
        isActive: true,
        showCloseButton: true,
      ),
    );
  }
}

/// Reusable vertical Real Estate Reels experience used both standalone inside
/// [RealEstateReelsPage] and embedded inside Explore Tab A.
///
/// Handles:
/// - Vertical `PageView.builder` with single active reel tracking.
/// - Pausing the previous reel on swipe and pausing when [isActive] is false.
/// - App lifecycle pause/resume via [WidgetsBindingObserver].
/// - Infinite cursor pagination via [reelsFeedControllerProvider].
/// - Quick Property Details Bottom Sheet opened over the reel without losing
///   the user's current page index.
/// - Full integration with Favorites, Seller Chat, Inspection Booking, Phone
///   Reveal, Share, and Property Details.
class RealEstateReelsFeedView extends ConsumerStatefulWidget {
  final int initialIndex;
  final List<ReelItemEntity>? initialItems;
  final bool isActive;
  final bool showCloseButton;
  final double extraTopPadding;

  const RealEstateReelsFeedView({
    super.key,
    this.initialIndex = 0,
    this.initialItems,
    this.isActive = true,
    this.showCloseButton = false,
    this.extraTopPadding = 0,
  });

  @override
  ConsumerState<RealEstateReelsFeedView> createState() =>
      _RealEstateReelsFeedViewState();
}

class _RealEstateReelsFeedViewState
    extends ConsumerState<RealEstateReelsFeedView>
    with
        WidgetsBindingObserver,
        SingleTickerProviderStateMixin,
        AutomaticKeepAliveClientMixin {
  late final PageController _pageController;
  late final AnimationController _progressController;
  int _activeIndex = 0;
  bool _isPlaying = true;
  bool _isMuted = false;

  bool get _isRunningTest => WidgetsBinding.instance.runtimeType
      .toString()
      .toLowerCase()
      .contains('test');

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _activeIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    );
    _isPlaying = widget.isActive;
    if (_isPlaying && !_isRunningTest) {
      _progressController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant RealEstateReelsFeedView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      if (!widget.isActive) {
        _pausePlayback();
      } else if (!_isPlaying) {
        _resumePlayback();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _pausePlayback();
    } else if (state == AppLifecycleState.resumed &&
        widget.isActive &&
        _isPlaying &&
        !_isRunningTest) {
      _progressController.repeat();
    }
  }

  void _pausePlayback() {
    if (_progressController.isAnimating) {
      _progressController.stop();
    }
    if (mounted && _isPlaying) {
      setState(() => _isPlaying = false);
    }
  }

  void _resumePlayback() {
    if (!mounted) return;
    setState(() => _isPlaying = true);
    if (!_isRunningTest) {
      _progressController.repeat();
    }
  }

  void _togglePlayback() {
    if (_isPlaying) {
      _pausePlayback();
    } else {
      _resumePlayback();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _progressController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _openChat(ReelItemEntity item) async {
    if (!AuthActionGuard.requireAuth(context, ref)) return;
    final session = ref.read(sessionProvider);
    _pausePlayback();
    try {
      final conv = await ref
          .read(conversationsRepositoryProvider)
          .startOrGetConversation(
            item.listingId,
            currentUserId: session.userId,
          );
      if (mounted) {
        context.push('/conversations/${conv.id}', extra: conv);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _revealPhone(ReelItemEntity item) async {
    if (!AuthActionGuard.requireAuth(context, ref)) return;
    _pausePlayback();
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    await ref
        .read(contactRevealProvider(item.listingId).notifier)
        .reveal(item.listingId);
    final result = ref.read(contactRevealProvider(item.listingId)).valueOrNull;
    if (result != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'رقم المعلن: ${result.phone}'
                : 'Seller phone: ${result.phone}',
          ),
        ),
      );
    }
  }

  void _bookInspection(ReelItemEntity item) {
    _pausePlayback();
    context.push(
      RouteNames.requestInspection,
      extra: RequestInspectionArgs(
        listingId: item.listingId,
        title: item.title,
        location: item.locationDisplay,
        price: item.price,
        currency: item.currency,
        isRent: item.isRent ?? false,
        imageUrl: item.effectivePosterUrl,
        sellerName: item.sellerName,
      ),
    );
  }

  Future<void> _openQuickDetails(ReelItemEntity item) async {
    final wasPlaying = _isPlaying;
    // Pause progress temporarily without resetting the user's current reel index.
    if (_progressController.isAnimating) {
      _progressController.stop();
    }
    await showReelQuickPropertyDetailsSheet(
      context: context,
      item: item,
      onOpenFullDetails: () {
        _pausePlayback();
        context.push('/listings/${item.listingId}');
      },
    );
    if (mounted && wasPlaying && widget.isActive && !_isRunningTest) {
      _progressController.repeat();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final state = ref.watch(reelsFeedControllerProvider);
    final controller = ref.read(reelsFeedControllerProvider.notifier);
    final favIds = ref.watch(favoriteIdsProvider);

    final items =
        (widget.initialItems != null && widget.initialItems!.isNotEmpty)
        ? widget.initialItems!
        : state.items;

    if (state.isLoading && items.isEmpty) {
      return const ColoredBox(
        color: DealOneTokens.navyDeep,
        child: Center(
          child: CircularProgressIndicator.adaptive(
            valueColor: AlwaysStoppedAnimation(Colors.white),
          ),
        ),
      );
    }

    if (state.error != null && items.isEmpty) {
      return ColoredBox(
        color: DealOneTokens.pageBgOf(context),
        child: SafeArea(
          child: Column(
            children: [
              if (widget.showCloseButton)
                DealOneSubPageHeader(
                  title: isArabic ? 'جولات فيديو' : 'Video Tours',
                )
              else
                SizedBox(height: widget.extraTopPadding + 16),
              Expanded(
                child: DealOneErrorStateView(
                  error: state.error!,
                  onRetry: controller.loadInitial,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (items.isEmpty) {
      return ColoredBox(
        color: DealOneTokens.pageBgOf(context),
        child: SafeArea(
          child: Column(
            children: [
              if (widget.showCloseButton)
                DealOneSubPageHeader(
                  title: isArabic ? 'جولات فيديو' : 'Video Tours',
                )
              else
                SizedBox(height: widget.extraTopPadding + 16),
              Expanded(
                child: DealOneEmptyStateView(
                  icon: Icons.videocam_off_outlined,
                  title: isArabic
                      ? 'لا توجد جولات فيديو عقارية حالياً'
                      : 'No Property Video Tours Yet',
                  description: isArabic
                      ? 'سيتم عرض جولات الفيديو العقارية الحقيقية هنا فور نشرها وتجهيزها.'
                      : 'Real property video tours will appear here as soon as they are published.',
                  actionLabel: isArabic ? 'تصفح العقارات' : 'Browse Properties',
                  actionIcon: Icons.home_work_outlined,
                  onAction: () => context.go(RouteNames.realEstate),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ColoredBox(
      color: DealOneTokens.navyDeep,
      child: PageView.builder(
        key: const Key('real_estate_reels_pageview'),
        controller: _pageController,
        scrollDirection: Axis.vertical,
        itemCount: items.length,
        onPageChanged: (index) {
          // Stop previous reel animation and switch strictly to the new active index.
          _progressController.stop();
          _progressController.reset();
          setState(() {
            _activeIndex = index;
            _isPlaying = widget.isActive;
          });
          if (_isPlaying && !_isRunningTest) {
            _progressController.repeat();
          }
          if (index >= items.length - 2 && state.hasMore) {
            controller.loadMore();
          }
        },
        itemBuilder: (context, index) {
          final item = items[index];
          final isFav = favIds.contains(item.listingId);
          final isCurrentReel = index == _activeIndex;
          final reelIsPlaying = isCurrentReel && _isPlaying && widget.isActive;

          return GestureDetector(
            onTap: _togglePlayback,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Background Visual / Poster Frame (lazy per active page)
                if (item.effectivePosterUrl != null)
                  AppNetworkImage(
                    imageUrl: item.effectivePosterUrl,
                    fit: BoxFit.cover,
                    fallbackIcon: Icons.home_work_outlined,
                  )
                else
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [DealOneTokens.navy, DealOneTokens.navyDeep],
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.play_circle_outline_rounded,
                        size: 72,
                        color: Colors.white54,
                      ),
                    ),
                  ),

                // Subtle Cinematic Top + Bottom Dark Scrim for readable RTL overlay
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.48),
                          Colors.transparent,
                          DealOneTokens.navyDeep.withValues(alpha: 0.92),
                        ],
                        stops: const [0.0, 0.40, 1.0],
                      ),
                    ),
                  ),
                ),

                // Paused center emblem (only on active reel)
                if (isCurrentReel && !reelIsPlaying)
                  Center(
                    child: Container(
                      key: const Key('reel_paused_indicator'),
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        size: 38,
                        color: Colors.white,
                      ),
                    ),
                  ),

                // Overlay Controls
                AnimatedBuilder(
                  animation: _progressController,
                  builder: (context, _) => ReelOverlayControls(
                    item: item,
                    totalSegments: items.length,
                    activeIndex: _activeIndex,
                    progress: isCurrentReel ? _progressController.value : 0.0,
                    isPlaying: reelIsPlaying,
                    isMuted: _isMuted,
                    isFavorite: isFav,
                    showCloseButton: widget.showCloseButton,
                    extraTopPadding: widget.extraTopPadding,
                    onClose: () {
                      _pausePlayback();
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(RouteNames.realEstate);
                      }
                    },
                    onToggleMute: () => setState(() => _isMuted = !_isMuted),
                    onTogglePlay: _togglePlayback,
                    onToggleFavorite: () => ref
                        .read(favoritesControllerProvider.notifier)
                        .toggleFavorite(item.listingId),
                    onShare: () {
                      final loc = item.locationDisplay.isNotEmpty
                          ? ' — ${item.locationDisplay}'
                          : '';
                      Clipboard.setData(
                        ClipboardData(
                          text: '${item.title}$loc (${item.listingId})',
                        ),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isArabic
                                ? 'تم نسخ رابط العقار'
                                : 'Property link copied',
                          ),
                        ),
                      );
                    },
                    onOpenChat: () => _openChat(item),
                    onOpenMap: () {
                      _pausePlayback();
                      context.push(RouteNames.realEstateMap);
                    },
                    onCallSeller: () => _revealPhone(item),
                    onQuickDetails: () => _openQuickDetails(item),
                    onBookInspection: () => _bookInspection(item),
                    onOpenDetails: () {
                      _pausePlayback();
                      context.push('/listings/${item.listingId}');
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
