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
      width: 176,
      child: Material(
        color: CommerceDesignTokens.surfaceOf(context),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: Key('appliances_store_card_${store.id}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: CommerceDesignTokens.borderOf(context)),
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
                        ClipOval(
                          child: hasLogo
                              ? AppNetworkImage(
                                  imageUrl: store.logoUrl!,
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  width: 40,
                                  height: 40,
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
                        if (store.isVerified)
                          PositionedDirectional(
                            bottom: -1,
                            end: -1,
                            child: Container(
                              width: 15,
                              height: 15,
                              decoration: BoxDecoration(
                                color: CommerceDesignTokens.surfaceOf(context),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.verified_rounded,
                                size: 13,
                                color: Color(0xFF38BDF8),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        store.displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: CommerceDesignTokens.textPrimaryOf(context),
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 13,
                      color: CommerceDesignTokens.textSecondaryOf(context),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        isArabic
                            ? '${store.listingsCount} منتج'
                            : '${store.listingsCount} products',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: CommerceDesignTokens.textSecondaryOf(context),
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: CommerceDesignTokens.textSecondaryOf(context),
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
