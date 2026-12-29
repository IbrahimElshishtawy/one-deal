import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/marketplace/section_home_models.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// New Store Discovery section for Appliances & Decor Home:
/// «متاجر الأجهزة والديكور» with «كل المتاجر» action.
class AppliancesStoresDiscoverySection extends StatelessWidget {
  final List<SectionProviderItem> stores;
  final bool isLoading;
  final String? error;
  final VoidCallback? onRetry;
  final VoidCallback onAllStoresTap;
  final ValueChanged<SectionProviderItem> onStoreTap;

  const AppliancesStoresDiscoverySection({
    super.key,
    required this.stores,
    required this.onAllStoresTap,
    required this.onStoreTap,
    this.isLoading = false,
    this.error,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;

    return Column(
      key: const Key('appliances_stores_discovery_section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DealOneSectionHeader(
          title: isArabic ? 'متاجر الأجهزة والديكور' : 'Appliances & Decor Stores',
          actionLabel: isArabic ? 'كل المتاجر' : 'All Stores',
          onActionTap: onAllStoresTap,
        ),
        if (isLoading && stores.isEmpty)
          SizedBox(
            height: 112,
            child: ListView.separated(
              padding: EdgeInsets.symmetric(horizontal: hPad),
              scrollDirection: Axis.horizontal,
              itemCount: 4,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, _) => Container(
                width: 168,
                decoration: BoxDecoration(
                  color: CommerceDesignTokens.surfaceOf(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: CommerceDesignTokens.borderOf(context),
                  ),
                ),
              ),
            ),
          )
        else if (error != null && stores.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    isArabic
                        ? 'تعذر تحميل المتاجر حالياً'
                        : 'Could not load stores right now',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: CommerceDesignTokens.textSecondaryOf(context),
                    ),
                  ),
                ),
                if (onRetry != null)
                  TextButton(
                    onPressed: onRetry,
                    child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                  ),
              ],
            ),
          )
        else if (stores.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 8),
            child: Text(
              isArabic
                  ? 'لا توجد متاجر متاحة في هذا القسم حالياً'
                  : 'No stores available in this section yet',
              style: TextStyle(
                fontSize: 12.5,
                color: CommerceDesignTokens.textSecondaryOf(context),
              ),
            ),
          )
        else
          SizedBox(
            height: 112,
            child: ListView.separated(
              key: const Key('appliances_stores_discovery_list'),
              padding: EdgeInsets.symmetric(horizontal: hPad),
              scrollDirection: Axis.horizontal,
              itemCount: stores.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final store = stores[index];
                return _StoreDiscoveryCard(
                  store: store,
                  isArabic: isArabic,
                  onTap: () => onStoreTap(store),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _StoreDiscoveryCard extends StatelessWidget {
  final SectionProviderItem store;
  final bool isArabic;
  final VoidCallback onTap;

  const _StoreDiscoveryCard({
    required this.store,
    required this.isArabic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasLogo = store.logoUrl != null && store.logoUrl!.trim().isNotEmpty;

    return SizedBox(
      width: 210,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          key: Key('appliances_store_card_${store.id}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: isDark
                  ? const LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [Color(0xFF1D222C), Color(0xFF12151C)],
                    )
                  : const LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [Color(0xFFFFFFFF), Color(0xFFF6F7FA)],
                    ),
              border: Border.all(
                color: store.isVerified
                    ? const Color(0xFFF59E0B).withValues(alpha: 0.45)
                    : CommerceDesignTokens.borderOf(context),
                width: 1.1,
              ),
              boxShadow: isDark
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.32),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: const LinearGradient(
                              colors: [Color(0xFFF59E0B), Color(0xFF38BDF8)],
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: hasLogo
                                ? AppNetworkImage(
                                    imageUrl: store.logoUrl!,
                                    width: 42,
                                    height: 42,
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    width: 42,
                                    height: 42,
                                    color: isDark
                                        ? const Color(0xFF1F242D)
                                        : CommerceDesignTokens.surfaceMutedLight,
                                    child: Icon(
                                      Icons.storefront_rounded,
                                      size: 20,
                                      color: isDark
                                          ? Colors.white70
                                          : CommerceDesignTokens.primary,
                                    ),
                                  ),
                          ),
                        ),
                        if (store.isVerified)
                          PositionedDirectional(
                            bottom: -3,
                            end: -3,
                            child: Container(
                              width: 17,
                              height: 17,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF12151C)
                                    : Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.verified_rounded,
                                size: 15,
                                color: Color(0xFF38BDF8),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        store.displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.25,
                          fontWeight: FontWeight.w700,
                          color: CommerceDesignTokens.textPrimaryOf(context),
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.inventory_2_rounded,
                            size: 12,
                            color: Color(0xFFF59E0B),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isArabic
                                ? '${store.listingsCount} منتج'
                                : '${store.listingsCount} items',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFF59E0B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.black.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isArabic ? 'زيارة' : 'Visit',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: CommerceDesignTokens.textPrimaryOf(context),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 10,
                            color: CommerceDesignTokens.textSecondaryOf(context),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
