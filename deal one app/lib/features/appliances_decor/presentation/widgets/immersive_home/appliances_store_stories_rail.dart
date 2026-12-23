import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/marketplace/section_home_models.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Story-style horizontal avatar rail for "اكتشف المتاجر" (Discover Stores).
/// - Renders circular store logos with fixed width to prevent overflow.
/// - Shows verified check badge ONLY when `provider.isVerified` is true
///   from backend data (never fabricates verification).
/// - Highlights verified/featured stores with a subtle Deal One orange ring.
/// - Handles loading, empty, error, and retry states cleanly.
class AppliancesStoreStoriesRail extends StatelessWidget {
  final List<SectionProviderItem> providers;
  final String? title;
  final bool isLoading;
  final String? error;
  final VoidCallback? onRetry;
  final VoidCallback? onViewAll;
  final ValueChanged<SectionProviderItem> onStoreTap;

  const AppliancesStoreStoriesRail({
    super.key,
    required this.providers,
    required this.onStoreTap,
    this.title,
    this.isLoading = false,
    this.error,
    this.onRetry,
    this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;

    return Column(
      key: const Key('appliances_store_stories_rail'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DealOneSectionHeader(
          title: (title != null && title!.trim().isNotEmpty)
              ? title!
              : (isArabic ? 'اكتشف المتاجر' : 'Discover Stores'),
          actionLabel: providers.isNotEmpty
              ? (isArabic ? 'عرض الكل' : 'View All')
              : null,
          onActionTap: providers.isNotEmpty ? onViewAll : null,
        ),
        if (isLoading && providers.isEmpty)
          _StoreStoriesSkeleton(horizontalPadding: hPad)
        else if (error != null && providers.isEmpty)
          _StoreStoriesErrorState(
            horizontalPadding: hPad,
            isArabic: isArabic,
            onRetry: onRetry,
          )
        else if (providers.isEmpty)
          _StoreStoriesEmptyState(
            horizontalPadding: hPad,
            isArabic: isArabic,
          )
        else
          SizedBox(
            height: 88,
            child: ListView.separated(
              key: const Key('appliances_store_stories_list'),
              padding: EdgeInsets.symmetric(horizontal: hPad),
              scrollDirection: Axis.horizontal,
              itemCount: providers.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final provider = providers[index];
                return _StoreStoryItem(
                  provider: provider,
                  onTap: () => onStoreTap(provider),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _StoreStoryItem extends StatelessWidget {
  final SectionProviderItem provider;
  final VoidCallback onTap;

  const _StoreStoryItem({required this.provider, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFeaturedRing = provider.isVerified || provider.listingsCount >= 5;
    final hasLogo =
        provider.logoUrl != null && provider.logoUrl!.trim().isNotEmpty;

    return SizedBox(
      width: 68,
      child: InkWell(
        key: Key('store_story_item_${provider.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: isFeaturedRing
                        ? const LinearGradient(
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                            colors: [
                              Color(0xFFF97316),
                              Color(0xFFF59E0B),
                            ],
                          )
                        : null,
                    border: isFeaturedRing
                        ? null
                        : Border.all(
                            color: CommerceDesignTokens.borderOf(context),
                            width: 1.5,
                          ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(1.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: CommerceDesignTokens.backgroundOf(context),
                    ),
                    child: ClipOval(
                      child: hasLogo
                          ? AppNetworkImage(
                              imageUrl: provider.logoUrl!,
                              fit: BoxFit.cover,
                              width: 46,
                              height: 46,
                            )
                          : Container(
                              color: isDark
                                  ? const Color(0xFF1F242D)
                                  : CommerceDesignTokens.surfaceMutedLight,
                              child: Icon(
                                Icons.storefront_rounded,
                                size: 22,
                                color: isDark
                                    ? Colors.white70
                                    : CommerceDesignTokens.primary,
                              ),
                            ),
                    ),
                  ),
                ),
                if (provider.isVerified)
                  PositionedDirectional(
                    bottom: -1,
                    end: -1,
                    child: Container(
                      key: Key('store_story_verified_${provider.id}'),
                      width: 17,
                      height: 17,
                      decoration: BoxDecoration(
                        color: CommerceDesignTokens.backgroundOf(context),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.verified_rounded,
                          size: 14,
                          color: Color(0xFF38BDF8),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              provider.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: CommerceDesignTokens.textPrimaryOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoreStoriesSkeleton extends StatelessWidget {
  final double horizontalPadding;

  const _StoreStoriesSkeleton({required this.horizontalPadding});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark
        ? const Color(0xFF1F242D)
        : CommerceDesignTokens.surfaceMutedLight;

    return SizedBox(
      key: const Key('appliances_store_stories_loading'),
      height: 102,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        scrollDirection: Axis.horizontal,
        itemCount: 5,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, _) => SizedBox(
          width: 78,
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(height: 8),
              Container(
                width: 54,
                height: 10,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StoreStoriesEmptyState extends StatelessWidget {
  final double horizontalPadding;
  final bool isArabic;

  const _StoreStoriesEmptyState({
    required this.horizontalPadding,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const Key('appliances_store_stories_empty'),
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 4),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: CommerceDesignTokens.surfaceOf(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: CommerceDesignTokens.borderOf(context)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.storefront_outlined,
              size: 18,
              color: CommerceDesignTokens.textSecondaryOf(context),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isArabic
                    ? 'لا توجد متاجر متاحة في هذا القسم حالياً'
                    : 'No stores available in this section right now',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: CommerceDesignTokens.bodyMedium(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoreStoriesErrorState extends StatelessWidget {
  final double horizontalPadding;
  final bool isArabic;
  final VoidCallback? onRetry;

  const _StoreStoriesErrorState({
    required this.horizontalPadding,
    required this.isArabic,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const Key('appliances_store_stories_error'),
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 4),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: CommerceDesignTokens.surfaceOf(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: CommerceDesignTokens.borderOf(context)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 18,
              color: Color(0xFFF59E0B),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isArabic
                    ? 'تعذر تحميل المتاجر حالياً'
                    : 'Could not load stores right now',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: CommerceDesignTokens.bodyMedium(context),
              ),
            ),
            if (onRetry != null)
              TextButton(
                key: const Key('appliances_store_stories_retry'),
                onPressed: onRetry,
                child: Text(
                  isArabic ? 'إعادة المحاولة' : 'Retry',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFF97316),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
