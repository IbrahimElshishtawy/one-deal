import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/design_system/loading/loading.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/welcome/application/providers/welcome_screen_providers.dart';
import 'package:market_space/features/welcome/domain/entities/welcome_screen_config.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_component_registry.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Modular, backend-driven Welcome Screen rendered dynamically from independent
/// components via [WelcomeComponentRegistry]. Accessible publicly without login.
class WelcomeScreenPage extends ConsumerWidget {
  const WelcomeScreenPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final asyncConfig = ref.watch(welcomeScreenProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0F1C),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          child: asyncConfig.when(
            loading: () => const WelcomeScreenSkeleton(
              key: Key('welcome_loading_indicator'),
            ),
            error: (error, _) => _WelcomeErrorState(
              isArabic: isArabic,
              onRetry: () =>
                  ref.read(welcomeScreenProvider.notifier).refresh(),
            ),
            data: (config) => _WelcomeContent(
              config: config,
              isArabic: isArabic,
              onRefresh: () =>
                  ref.read(welcomeScreenProvider.notifier).refresh(),
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeContent extends StatefulWidget {
  final WelcomeScreenConfig config;
  final bool isArabic;
  final Future<void> Function() onRefresh;

  const _WelcomeContent({
    required this.config,
    required this.isArabic,
    required this.onRefresh,
  });

  @override
  State<_WelcomeContent> createState() => _WelcomeContentState();
}

class _WelcomeContentState extends State<_WelcomeContent> {
  final Set<String> _precachedUrls = <String>{};

  void _precachePriorityImages(List<WelcomeComponent> components) {
    if (!mounted) return;
    // Preload above-the-fold welcome images (header, hero banner, first promo cards)
    // asynchronously so they render smoothly without blocking initial layout.
    var count = 0;
    for (final component in components) {
      if (count >= 4) break;
      final url = component.primaryImageUrl?.trim();
      if (url == null || url.isEmpty || _precachedUrls.contains(url)) continue;
      _precachedUrls.add(url);
      count++;
      final variant = component.type == WelcomeComponentType.heroBanner
          ? ImageVariantSize.largeDetails
          : ImageVariantSize.mediumCard;
      AppNetworkImage.precache(context, url, variantSize: variant);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.config.components
        .where(
          (c) =>
              c.isEnabled &&
              c.isVisible &&
              c.type != WelcomeComponentType.unknown,
        )
        .toList();

    if (active.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _precachePriorityImages(active);
      });
    }

    if (active.isEmpty) {
      return _WelcomeEmptyState(
        isArabic: widget.isArabic,
        onRefresh: widget.onRefresh,
      );
    }

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView.separated(
            key: const Key('welcome_components_list'),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            itemCount: active.length,
            separatorBuilder: (_, _) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              return WelcomeComponentRegistry.buildComponent(
                context,
                active[index],
                isArabic: widget.isArabic,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _WelcomeEmptyState extends StatelessWidget {
  final bool isArabic;
  final Future<void> Function() onRefresh;

  const _WelcomeEmptyState({
    required this.isArabic,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      key: const Key('welcome_empty_state'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.dashboard_customize_outlined,
              size: 48,
              color: Colors.white54,
            ),
            const SizedBox(height: 12),
            Text(
              isArabic
                  ? 'لا توجد بيانات متاحة حالياً'
                  : 'No content available right now',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              key: const Key('welcome_empty_retry_button'),
              onPressed: onRefresh,
              child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.go(RouteNames.root),
              child: Text(isArabic ? 'المتابعة كزائر' : 'Continue as Guest'),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeErrorState extends StatelessWidget {
  final bool isArabic;
  final VoidCallback onRetry;

  const _WelcomeErrorState({
    required this.isArabic,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      key: const Key('welcome_error_state'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 48, color: Colors.white54),
            const SizedBox(height: 12),
            Text(
              isArabic
                  ? 'تعذر تحميل الشاشة الترحيبية'
                  : 'Unable to load Welcome Screen',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              key: const Key('welcome_retry_button'),
              onPressed: onRetry,
              child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.go(RouteNames.root),
              child: Text(isArabic ? 'المتابعة كزائر' : 'Continue as Guest'),
            ),
          ],
        ),
      ),
    );
  }
}
