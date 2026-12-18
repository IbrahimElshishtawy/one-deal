import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/auth/data/repositories/onboarding_remote_repository.dart';
import 'package:market_space/features/auth/domain/entities/onboarding_config.dart';
import 'package:market_space/features/auth/presentation/l10n/auth_l10n_extension.dart';
import 'package:market_space/features/auth/presentation/providers/auth_providers.dart';
import 'package:market_space/features/auth/presentation/theme/auth_design_tokens.dart';
import 'package:market_space/features/auth/presentation/widgets/onboarding/onboarding_background_view.dart';
import 'package:market_space/features/auth/presentation/widgets/onboarding/onboarding_bottom_controls.dart';
import 'package:market_space/features/auth/presentation/widgets/onboarding/onboarding_slide_data.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Dynamic, backend-managed Deal One Onboarding carousel with real background images,
/// contrast-safe gradient overlays, local caching, and offline fallback.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  late final PageController _pageController;
  final Set<String> _precachedUrls = <String>{};

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  void _precacheSlideWindow(
    List<RemoteOnboardingSlide> slides, {
    required int currentIndex,
  }) {
    if (slides.isEmpty || !mounted) return;
    // Preload current slide and the next 2 slides using the exact same
    // AppNetworkImage cache key & decode dimensions (guaranteed cache hit).
    final endIndex = (currentIndex + 2).clamp(0, slides.length - 1);
    for (var i = currentIndex.clamp(0, slides.length - 1); i <= endIndex; i++) {
      final url = slides[i].imageUrl.trim();
      if (url.isEmpty || _precachedUrls.contains(url)) continue;
      _precachedUrls.add(url);
      AppNetworkImage.precache(
        context,
        url,
        variantSize: ImageVariantSize.largeDetails,
      );
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String _resolveDestination(RemoteOnboardingSlide? remote) {
    // Guest-first entry: completing onboarding always enters Home in Guest Mode
    // rather than forcing Login or Sign-Up.
    if (remote != null && remote.ctaAction == 'route') {
      final route = remote.ctaRoute?.trim();
      if (route != null &&
          route.startsWith('/') &&
          route != RouteNames.login &&
          route != RouteNames.signUp) {
        return route;
      }
    }
    return RouteNames.root;
  }

  Future<void> _handleNextOrStart({
    required int totalPages,
    required int currentPage,
    RemoteOnboardingSlide? activeRemote,
  }) async {
    final notifier = ref.read(onboardingControllerProvider.notifier);
    final isLast = currentPage >= totalPages - 1 ||
        (activeRemote != null &&
            activeRemote.ctaAction != 'next' &&
            activeRemote.ctaAction.isNotEmpty);

    if (isLast) {
      await notifier.completeOnboarding();
      if (!mounted) return;
      context.go(_resolveDestination(activeRemote));
    } else {
      final nextPage = (currentPage + 1).clamp(0, totalPages - 1);
      notifier.setPage(nextPage);
      await _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 420),
        curve: const Cubic(0.22, 1.0, 0.36, 1.0),
      );
    }
  }

  Future<void> _handleSkipToHome() async {
    await ref.read(onboardingControllerProvider.notifier).completeOnboarding();
    if (!mounted) return;
    context.go(RouteNames.root);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.authL10n;
    final isArabic = context.isRtl;
    final state = ref.watch(onboardingControllerProvider);
    final remoteAsync = ref.watch(publishedOnboardingProvider);
    final remoteSlides = remoteAsync.valueOrNull?.slides ?? const <RemoteOnboardingSlide>[];
    if (remoteSlides.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _precacheSlideWindow(remoteSlides, currentIndex: state.currentPage);
        }
      });
    }
    final fallbackSlides = OnboardingSlideData.localizedSlides(l10n);

    final useRemote = remoteSlides.isNotEmpty;
    final totalPages = useRemote ? remoteSlides.length : fallbackSlides.length;
    final safeIndex = state.currentPage.clamp(0, totalPages - 1);

    final activeRemote = useRemote ? remoteSlides[safeIndex] : null;
    final activeFallback = fallbackSlides[safeIndex % fallbackSlides.length];

    final title = activeRemote != null
        ? activeRemote.title(isArabic: isArabic)
        : activeFallback.title;
    final description = activeRemote != null
        ? activeRemote.description(isArabic: isArabic)
        : activeFallback.description;
    final ctaLabel = activeRemote != null
        ? activeRemote.ctaLabel(isArabic: isArabic)
        : activeFallback.primaryButtonLabel;
    final showSkip = activeRemote?.showSkip ?? activeFallback.showSkip;

    return Scaffold(
      backgroundColor: AuthDesignTokens.onboardingScrimDark,
      body: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            key: const Key('onboarding_pageview'),
            controller: _pageController,
            allowImplicitScrolling: true,
            physics: const ClampingScrollPhysics(),
            itemCount: totalPages,
            onPageChanged: (index) {
              ref.read(onboardingControllerProvider.notifier).setPage(index);
              if (useRemote) {
                _precacheSlideWindow(remoteSlides, currentIndex: index);
              }
            },
            itemBuilder: (context, index) {
              return OnboardingBackgroundView(
                remoteSlide: useRemote ? remoteSlides[index] : null,
                fallbackSlide: fallbackSlides[index % fallbackSlides.length],
              );
            },
          ),

          // Top Skip action with contrast-safe pill backdrop
          if (showSkip)
            SafeArea(
              bottom: false,
              child: Align(
                alignment: AlignmentDirectional.topStart,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AuthDesignTokens.spaceBase,
                    vertical: AuthDesignTokens.spaceSm,
                  ),
                  child: TextButton(
                    key: const Key('onboarding_skip_button'),
                    onPressed: state.isSubmitting ? null : _handleSkipToHome,
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.28),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: Text(
                      l10n.onboardingSkip,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // Bottom copy + page indicators + primary CTA button over dark scrim
          SafeArea(
            top: false,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AuthDesignTokens.maxContentWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AuthDesignTokens.horizontalPadding,
                    AuthDesignTokens.spaceBase,
                    AuthDesignTokens.horizontalPadding,
                    AuthDesignTokens.spaceLg,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 240),
                        switchInCurve: Curves.easeOut,
                        switchOutCurve: Curves.easeIn,
                        child: Column(
                          key: ValueKey(
                            'onboarding_copy_${useRemote ? 'r' : 'f'}_${activeRemote?.id ?? safeIndex}_${title.hashCode}',
                          ),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              title,
                              textAlign: TextAlign.start,
                              style: const TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.32,
                              ),
                            ),
                            const SizedBox(height: AuthDesignTokens.spaceSm),
                            Text(
                              description,
                              textAlign: TextAlign.start,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w400,
                                color: Colors.white.withValues(alpha: 0.90),
                                height: 1.55,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AuthDesignTokens.spaceXl),
                      OnboardingBottomControls(
                        currentPage: safeIndex,
                        totalPages: totalPages,
                        primaryLabel: ctaLabel,
                        isSubmitting: state.isSubmitting,
                        onPrimaryPressed: () => _handleNextOrStart(
                          totalPages: totalPages,
                          currentPage: safeIndex,
                          activeRemote: activeRemote,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
