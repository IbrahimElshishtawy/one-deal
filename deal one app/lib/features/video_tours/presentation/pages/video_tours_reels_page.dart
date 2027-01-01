import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/drawer/deal_one_navigation_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/navigation/providers/bottom_nav_appearance_provider.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/video_tours/domain/entities/video_tour_reel.dart';
import 'package:market_space/features/video_tours/presentation/controllers/reel_video_controller_pool.dart';
import 'package:market_space/features/video_tours/presentation/providers/video_tours_providers.dart';
import 'package:market_space/features/video_tours/presentation/widgets/reel_bottom_info_and_listing_card.dart';
import 'package:market_space/features/video_tours/presentation/widgets/reel_comments_sheet.dart';
import 'package:market_space/features/video_tours/presentation/widgets/reel_interactive_scrubber.dart';
import 'package:market_space/features/video_tours/presentation/widgets/reel_side_action_rail.dart';
import 'package:market_space/features/video_tours/presentation/widgets/reels_top_overlay_header.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';
import 'package:market_space/features/fashion_accessories/presentation/widgets/fashion_production_drawer.dart';

/// Full-screen vertical Video Tours Reels screen ("جولات الفيديو") with
/// Adaptive Translucent & On-Demand Auto-Dimming Bottom Navigation Bar.
class VideoToursReelsPage extends ConsumerStatefulWidget {
  final int initialIndex;
  final String? initialScope;
  final String? initialSectionSlug;
  final bool embeddedInFashionShell;
  final bool lockSectionFilter;
  final VoidCallback? onOpenDrawer;

  const VideoToursReelsPage({
    super.key,
    this.initialIndex = 0,
    this.initialScope,
    this.initialSectionSlug,
    this.embeddedInFashionShell = false,
    this.lockSectionFilter = false,
    this.onOpenDrawer,
  });

  @override
  ConsumerState<VideoToursReelsPage> createState() =>
      _VideoToursReelsPageState();
}

class _VideoToursReelsPageState extends ConsumerState<VideoToursReelsPage>
    with WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final PageController _pageController;
  late final ReelVideoControllerPool _controllerPool;
  late final BottomNavAppearanceController _navAppearance;

  Timer? _autoDimTimer;
  int _activeIndex = 0;
  bool _showHeartBurst = false;
  bool _showPauseIndicator = false;
  bool _isRoutePaused = false;
  String? _lastSyncedFeedSignature;

  static const Duration _autoDimDelay = Duration(seconds: 3);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _activeIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    _controllerPool = ReelVideoControllerPool()..addListener(_onPoolUpdated);
    _navAppearance = ref.read(bottomNavAppearanceProvider.notifier);
    ref
        .read(videoToursFeedProvider.notifier)
        .applyRouteScope(
          scope:
              widget.initialScope ??
              (widget.initialSectionSlug == null ? 'global' : 'section'),
          sectionSlug: widget.initialSectionSlug,
        );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _navAppearance.enterVideoToursMode();
      _scheduleAutoDim();
    });
  }

  void _onPoolUpdated() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _controllerPool.pauseAll();
      _cancelAutoDim();
    } else if (state == AppLifecycleState.resumed && !_isRoutePaused) {
      _controllerPool.resumeActive();
      _scheduleAutoDim();
    }
  }

  @override
  void dispose() {
    _cancelAutoDim();
    WidgetsBinding.instance.removeObserver(this);
    _controllerPool
      ..removeListener(_onPoolUpdated)
      ..dispose();
    _pageController.dispose();
    Future.microtask(() => _navAppearance.restoreSolidMode());
    super.dispose();
  }

  void _scheduleAutoDim() {
    _cancelAutoDim();
    if (_controllerPool.isPausedManually || _isRoutePaused) return;
    _autoDimTimer = Timer(_autoDimDelay, () {
      if (!mounted) return;
      if (!_controllerPool.isPausedManually && !_isRoutePaused) {
        _navAppearance.setDimmed(true);
      }
    });
  }

  void _cancelAutoDim() {
    _autoDimTimer?.cancel();
    _autoDimTimer = null;
  }

  void _onUserInteraction({bool rescheduleDim = true}) {
    _navAppearance.reveal();
    if (rescheduleDim) {
      _scheduleAutoDim();
    } else {
      _cancelAutoDim();
    }
  }

  void _syncVideoPoolIfNeeded(List<VideoTourReel> items) {
    if (items.isEmpty) return;
    final signature = '${items.length}:${items.first.id}:$_activeIndex';
    if (_lastSyncedFeedSignature == signature) return;
    _lastSyncedFeedSignature = signature;

    final safeIndex = _activeIndex.clamp(0, items.length - 1);
    _controllerPool.syncWindow(
      reels: items,
      activeIndex: safeIndex,
      shouldAutoPlay: !_isRoutePaused,
    );
    ref.read(videoToursFeedProvider.notifier).trackView(items[safeIndex].id);
  }

  Future<void> _pushPausedRoute(String route) async {
    _isRoutePaused = true;
    _cancelAutoDim();
    _navAppearance.reveal();
    await _controllerPool.pauseAll();
    if (!mounted) return;
    await context.push(route);
    if (!mounted) return;
    _isRoutePaused = false;
    await _controllerPool.resumeActive();
    _scheduleAutoDim();
  }

  Future<void> _openCommentsSheet(VideoTourReel reel) async {
    _onUserInteraction(rescheduleDim: false);
    await _controllerPool.pauseAll();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReelCommentsSheet(reel: reel),
    );
    if (!mounted) return;
    await _controllerPool.resumeActive();
    _scheduleAutoDim();
  }

  Future<void> _shareReel(VideoTourReel reel) async {
    _onUserInteraction();
    final shareText =
        '${reel.linkedListing.title} — ${reel.locationLabel}\nhttps://dealone.app/listings/${reel.listingId}';
    await Clipboard.setData(ClipboardData(text: shareText));
    ref.read(videoToursFeedProvider.notifier).incrementShareCount(reel.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم نسخ رابط الجولة للمشاركة'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _showLocationPicker(String currentLocation) {
    _onUserInteraction(rescheduleDim: false);
    const locations = [
      'القاهرة • التجمع',
      'القاهرة • الشيخ زايد',
      'القاهرة • العاصمة الإدارية',
      'الجيزة • 6 أكتوبر',
      'الإسكندرية • سموحة',
      'الساحل الشمالي',
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14171C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'اختر الموقع',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              ...locations.map(
                (loc) => ListTile(
                  leading: Icon(
                    Icons.location_on_rounded,
                    color: loc == currentLocation
                        ? const Color(0xFFF59E0B)
                        : Colors.white54,
                  ),
                  title: Text(loc, style: const TextStyle(color: Colors.white)),
                  trailing: loc == currentLocation
                      ? const Icon(
                          Icons.check_rounded,
                          color: Color(0xFFF59E0B),
                        )
                      : null,
                  onTap: () {
                    Navigator.of(ctx).pop();
                    ref.read(videoToursFeedProvider.notifier).setLocation(loc);
                    _scheduleAutoDim();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(_scheduleAutoDim);
  }

  void _showSearchSheet(String initialQuery) {
    _onUserInteraction(rescheduleDim: false);
    final controller = TextEditingController(text: initialQuery);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF14171C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'ابحث في جولات الفيديو...',
                  hintStyle: const TextStyle(color: Colors.white54),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: Color(0xFFF59E0B),
                  ),
                  filled: true,
                  fillColor: const Color(0xFF222730),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (value) {
                  Navigator.of(ctx).pop();
                  ref
                      .read(videoToursFeedProvider.notifier)
                      .setSearchQuery(value);
                },
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    ref
                        .read(videoToursFeedProvider.notifier)
                        .setSearchQuery(controller.text);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF59E0B),
                    foregroundColor: const Color(0xFF111827),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'بحث',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ).whenComplete(() {
      controller.dispose();
      _scheduleAutoDim();
    });
  }

  Future<void> _handleSingleTap(VideoTourReel reel) async {
    final isNowPlaying = await _controllerPool.togglePlayPause(reel.id);
    if (!mounted) return;
    setState(() => _showPauseIndicator = !isNowPlaying);
    _onUserInteraction(rescheduleDim: isNowPlaying);
  }

  void _handleDoubleTap(VideoTourReel reel) {
    HapticFeedback.lightImpact();
    ref
        .read(videoToursFeedProvider.notifier)
        .toggleLike(reel.id, forceLikeOnly: true);
    _onUserInteraction();
    setState(() => _showHeartBurst = true);
    Future.delayed(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _showHeartBurst = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final feedState = ref.watch(videoToursFeedProvider);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final sectionSlug = widget.initialSectionSlug ?? 'real-estate';
    // Reserve space above the translucent curved bottom nav bar for the scrubber.
    final navBarClearance = bottomInset + 96.0;

    if (feedState.items.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncVideoPoolIfNeeded(feedState.items);
      });
    }

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.black,
      extendBody: true,
      drawer: widget.embeddedInFashionShell
          ? null
          : sectionSlug == 'fashion'
          ? const FashionProductionDrawer()
          : DealOneNavigationDrawer(activeCategorySlug: sectionSlug),
      bottomNavigationBar: widget.embeddedInFashionShell
          ? null
          : DealOneSectionBottomNav(
              sectionId: sectionSlug,
              activeTabId: SectionNavigationRegistry.exploreTabId,
            ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Main Vertical Feed
          if (feedState.isLoading && feedState.items.isEmpty)
            const _ReelsLoadingPlaceholder()
          else if (feedState.error != null && feedState.items.isEmpty)
            _ReelsErrorView(
              onRetry: () =>
                  ref.read(videoToursFeedProvider.notifier).loadInitial(),
            )
          else if (feedState.items.isEmpty)
            _ReelsEmptyView(
              isSavedScope: feedState.savedOnly,
              onReset: () {
                final notifier = ref.read(videoToursFeedProvider.notifier);
                if (feedState.savedOnly) {
                  notifier.applyRouteScope(scope: 'global');
                } else {
                  notifier.setSearchQuery('');
                  if (!widget.lockSectionFilter) {
                    notifier.selectSection(ReelSectionFilter.all);
                  }
                }
              },
            )
          else
            PageView.builder(
              controller: _pageController,
              scrollDirection: Axis.vertical,
              itemCount: feedState.items.length,
              onPageChanged: (index) {
                setState(() {
                  _activeIndex = index;
                  _showPauseIndicator = false;
                });
                _onUserInteraction();
                _lastSyncedFeedSignature = null;
                _syncVideoPoolIfNeeded(feedState.items);

                if (index >= feedState.items.length - 2 && feedState.hasMore) {
                  ref.read(videoToursFeedProvider.notifier).loadMore();
                }
              },
              itemBuilder: (context, index) {
                final reel = feedState.items[index];
                final controller = _controllerPool.controllerFor(reel.id);
                final isInitialized = controller?.value.isInitialized ?? false;
                final isPlaying = controller?.value.isPlaying ?? false;
                final isFailed = _controllerPool.isFailed(reel.id);

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    // Full-bleed Video / Poster Layer
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _handleSingleTap(reel),
                      onDoubleTap: () => _handleDoubleTap(reel),
                      child: _ReelVideoSurface(
                        reel: reel,
                        controller: controller,
                        isInitialized: isInitialized,
                        isFailed: isFailed,
                        onRetry: () => _controllerPool.retryReel(reel),
                      ),
                    ),

                    if (feedState.loadMoreError != null &&
                        feedState.items.isNotEmpty)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: navBarClearance + 8,
                        child: Center(
                          child: TextButton.icon(
                            onPressed: () => ref
                                .read(videoToursFeedProvider.notifier)
                                .loadMore(),
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text(
                              'تعذر تحميل المزيد — أعد المحاولة',
                            ),
                          ),
                        ),
                      ),

                    // Bottom Gradient Scrim
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 360,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.48),
                                Colors.black.withValues(alpha: 0.88),
                              ],
                              stops: const [0.0, 0.45, 1.0],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Center Pause Indicator
                    if (_showPauseIndicator && index == _activeIndex)
                      Center(
                        child: IgnorePointer(
                          child: Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.52),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 40,
                            ),
                          ),
                        ),
                      ),

                    // Double-Tap Heart Burst
                    if (_showHeartBurst && index == _activeIndex)
                      const Center(
                        child: IgnorePointer(
                          child: Icon(
                            Icons.favorite_rounded,
                            color: Color(0xFFEF4444),
                            size: 92,
                          ),
                        ),
                      ),

                    // Module 2: Left Edge Side Action Rail (in RTL)
                    Positioned(
                      left: 10,
                      bottom: navBarClearance + 46,
                      child: ReelSideActionRail(
                        reel: reel,
                        isMuted: _controllerPool.isMuted,
                        isPlaying: isPlaying,
                        onFollowTap: () {
                          _onUserInteraction();
                          ref
                              .read(videoToursFeedProvider.notifier)
                              .toggleFollowCreator(reel.creator.id);
                        },
                        onLikeTap: () {
                          _onUserInteraction();
                          ref
                              .read(videoToursFeedProvider.notifier)
                              .toggleLike(reel.id);
                        },
                        onCommentsTap: () => _openCommentsSheet(reel),
                        onBookmarkTap: () {
                          _onUserInteraction();
                          ref
                              .read(videoToursFeedProvider.notifier)
                              .toggleBookmark(reel.id);
                        },
                        onShareTap: () => _shareReel(reel),
                        onToggleMute: () {
                          _onUserInteraction();
                          _controllerPool.toggleMute();
                        },
                      ),
                    ),

                    // Module 3: Right-Aligned Bottom Info & Linked Listing Card
                    Positioned(
                      right: 14,
                      left: 72,
                      bottom: navBarClearance + 40,
                      child: ReelBottomInfoAndListingCard(
                        reel: reel,
                        onListingCardTap: () =>
                            _pushPausedRoute('/listings/${reel.listingId}'),
                        onPrimaryCtaTap: () =>
                            _pushPausedRoute('/listings/${reel.listingId}'),
                      ),
                    ),

                    // Module 4: Interactive Amber Scrubber above Bottom NavBar
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: navBarClearance,
                      child: ReelInteractiveScrubber(
                        controller: controller,
                        fallbackDurationSeconds: reel.durationSeconds,
                        onInteractionStart: () => _onUserInteraction(),
                        onSeek: (pos) {
                          _onUserInteraction();
                          _controllerPool.seekTo(reel.id, pos);
                        },
                      ),
                    ),
                  ],
                );
              },
            ),

          // Module 1: Floating Translucent Top Overlay Header
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ReelsTopOverlayHeader(
              locationLabel: feedState.locationLabel,
              activeTab: feedState.tab,
              activeSection: feedState.section,
              onLocationTap: () => _showLocationPicker(feedState.locationLabel),
              onNotificationsTap: () =>
                  _pushPausedRoute(RouteNames.globalNotifications),
              onMenuTap: () {
                _onUserInteraction(rescheduleDim: false);
                if (widget.onOpenDrawer != null) {
                  widget.onOpenDrawer!();
                } else {
                  _scaffoldKey.currentState?.openDrawer();
                }
              },
              onSearchTap: () => _showSearchSheet(feedState.searchQuery),
              onTabChanged: (tab) {
                _onUserInteraction();
                _lastSyncedFeedSignature = null;
                _activeIndex = 0;
                ref.read(videoToursFeedProvider.notifier).selectTab(tab);
              },
              onSectionChanged: (section) {
                if (widget.lockSectionFilter) return;
                _onUserInteraction();
                _lastSyncedFeedSignature = null;
                _activeIndex = 0;
                ref
                    .read(videoToursFeedProvider.notifier)
                    .selectSection(section);
              },
              showSectionFilters: !widget.lockSectionFilter,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReelVideoSurface extends StatelessWidget {
  final VideoTourReel reel;
  final VideoPlayerController? controller;
  final bool isInitialized;
  final bool isFailed;
  final VoidCallback onRetry;

  const _ReelVideoSurface({
    required this.reel,
    required this.controller,
    required this.isInitialized,
    required this.isFailed,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    if (isInitialized && controller != null) {
      final size = controller!.value.size;
      return SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: size.width > 0 ? size.width : 1080,
            height: size.height > 0 ? size.height : 1920,
            child: VideoPlayer(controller!),
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        if (reel.posterUrl != null && reel.posterUrl!.isNotEmpty)
          AppNetworkImage(
            imageUrl: reel.posterUrl!,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
          )
        else
          const ColoredBox(color: Color(0xFF0F131A)),
        if (isFailed)
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.videocam_off_rounded,
                  color: Colors.white70,
                  size: 40,
                ),
                const SizedBox(height: 10),
                const Text(
                  'تعذر تشغيل الفيديو',
                  style: TextStyle(color: Colors.white, fontSize: 14),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: onRetry,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF59E0B),
                    foregroundColor: const Color(0xFF111827),
                  ),
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          )
        else if (reel.videoUrl != null && reel.videoUrl!.isNotEmpty)
          const Center(
            child: CircularProgressIndicator(
              color: Color(0xFFF59E0B),
              strokeWidth: 2.5,
            ),
          ),
      ],
    );
  }
}

class _ReelsLoadingPlaceholder extends StatelessWidget {
  const _ReelsLoadingPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFF0B0E14),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              color: Color(0xFFF59E0B),
              strokeWidth: 2.8,
            ),
            SizedBox(height: 14),
            Text(
              'جاري تحميل جولات الفيديو...',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReelsErrorView extends StatelessWidget {
  final VoidCallback onRetry;

  const _ReelsErrorView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF0B0E14),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.wifi_off_rounded,
                color: Colors.white54,
                size: 48,
              ),
              const SizedBox(height: 12),
              const Text(
                'تعذر تحميل جولات الفيديو',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: onRetry,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF59E0B),
                  foregroundColor: const Color(0xFF111827),
                ),
                child: const Text(
                  'إعادة المحاولة',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReelsEmptyView extends StatelessWidget {
  final VoidCallback onReset;
  final bool isSavedScope;

  const _ReelsEmptyView({required this.onReset, required this.isSavedScope});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF0B0E14),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.video_library_outlined,
                color: Color(0xFFF59E0B),
                size: 52,
              ),
              const SizedBox(height: 12),
              Text(
                isSavedScope
                    ? 'لا توجد جولات محفوظة حالياً'
                    : 'لا توجد جولات فيديو مطابقة حالياً',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isSavedScope ? 'احفظ أي جولة تعجبك لتظهر هنا.' : 'جرّب اختيار قسم آخر أو مسح البحث لعرض جميع الجولات المتاحة.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, fontSize: 13),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: onReset,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFF59E0B),
                  side: const BorderSide(color: Color(0xFFF59E0B)),
                ),
                child: Text(
                  isSavedScope ? 'استكشاف الجولات' : 'عرض كل الجولات',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
