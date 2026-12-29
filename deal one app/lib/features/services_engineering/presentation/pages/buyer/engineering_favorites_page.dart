import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// 3-Tab Section-Isolated Engineering Favorites Screen (Phase 2).
///
/// Tabs:
/// 1. Engineering Services (`services`)
/// 2. Engineers (`engineers`)
/// 3. Engineering Offices & Firms (`offices`)
///
/// Backed by `/api/v1/engineering-services/favorites` with server-enforced
/// `sectionSlug = services` isolation.
class EngineeringFavoritesPage extends ConsumerStatefulWidget {
  final ValueChanged<String>? onNavigate;

  const EngineeringFavoritesPage({super.key, this.onNavigate});

  /// Resolves the registered GoRouter destination for a favorited item.
  /// Returns `null` when [item.targetId] is empty/invalid.
  static String? resolveDestination(EngineeringFavoriteItemEntity item) {
    final targetId = item.targetId.trim();
    if (targetId.isEmpty) return null;
    switch (item.tab) {
      case EngineeringFavoritesTab.services:
        return RouteNames.listingDetailFor(targetId);
      case EngineeringFavoritesTab.engineers:
      case EngineeringFavoritesTab.offices:
        return RouteNames.sellerPublicProfileFor(targetId);
    }
  }

  @override
  ConsumerState<EngineeringFavoritesPage> createState() =>
      _EngineeringFavoritesPageState();
}

class _EngineeringFavoritesPageState
    extends ConsumerState<EngineeringFavoritesPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: EngineeringFavoritesTab.values.length,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _removeItem(EngineeringFavoriteItemEntity item) async {
    final repo = ref.read(engineeringBuyerRepositoryProvider);
    if (item.tab == EngineeringFavoritesTab.services) {
      await repo.removeServiceFavorite(item.targetId);
    } else {
      await repo.removeProviderFavorite(item.targetId);
    }
    ref.invalidate(engineeringFavoritesProvider(item.tab));
  }

  void _openItem(EngineeringFavoriteItemEntity item) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final destination = EngineeringFavoritesPage.resolveDestination(item);
    if (destination == null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تعذر فتح هذا العنصر لعدم توفر معرّف صالح'
                : 'Unable to open this item due to an invalid identifier',
          ),
        ),
      );
      return;
    }
    if (widget.onNavigate != null) {
      widget.onNavigate!(destination);
      return;
    }
    context.push(destination);
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Scaffold(
      key: const Key('engineering_favorites_page'),
      backgroundColor: ServicesDarkTokens.canvas,
      drawer: const ServicesDrawer(),
      appBar: AppBar(
        backgroundColor: ServicesDarkTokens.surface,
        foregroundColor: ServicesDarkTokens.textPrimary,
        elevation: 0,
        title: Text(
          isArabic ? 'المفضلة الهندسية' : 'Engineering Favorites',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: ServicesDarkTokens.amber,
          labelColor: ServicesDarkTokens.amber,
          unselectedLabelColor: ServicesDarkTokens.textSecondary,
          labelStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
          tabs: EngineeringFavoritesTab.values
              .map(
                (tab) => Tab(
                  key: Key('eng_favorites_tab_${tab.apiValue}'),
                  text: tab.localizedLabel(isArabic),
                ),
              )
              .toList(),
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabController,
          children: EngineeringFavoritesTab.values
              .map(
                (tab) => _FavoritesTabList(
                  tab: tab,
                  isArabic: isArabic,
                  onRemove: _removeItem,
                  onOpen: _openItem,
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

class _FavoritesTabList extends ConsumerWidget {
  final EngineeringFavoritesTab tab;
  final bool isArabic;
  final Future<void> Function(EngineeringFavoriteItemEntity) onRemove;
  final void Function(EngineeringFavoriteItemEntity) onOpen;

  const _FavoritesTabList({
    required this.tab,
    required this.isArabic,
    required this.onRemove,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoritesAsync = ref.watch(engineeringFavoritesProvider(tab));

    return favoritesAsync.when(
      loading: () => ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => Container(
          height: 88,
          decoration: BoxDecoration(
            color: ServicesDarkTokens.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: ServicesDarkTokens.border),
          ),
        ),
      ),
      error: (_, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 40,
                color: Color(0xFFEF4444),
              ),
              const SizedBox(height: 10),
              Text(
                isArabic
                    ? 'تعذر تحميل المفضلة'
                    : 'Failed to load favorites',
                style: const TextStyle(
                  color: ServicesDarkTokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                key: Key('eng_favorites_retry_${tab.apiValue}'),
                onPressed: () =>
                    ref.invalidate(engineeringFavoritesProvider(tab)),
                child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (items) {
        if (items.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.favorite_border_rounded,
                    size: 46,
                    color: ServicesDarkTokens.textSecondary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isArabic
                        ? 'لا توجد عناصر في "${tab.labelAr}" حالياً'
                        : 'No items in "${tab.labelEn}" yet',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: ServicesDarkTokens.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return RefreshIndicator(
          color: ServicesDarkTokens.amber,
          onRefresh: () async =>
              ref.invalidate(engineeringFavoritesProvider(tab)),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = items[index];
              return InkWell(
                key: Key('eng_favorite_item_${item.targetId}'),
                borderRadius: BorderRadius.circular(14),
                onTap: () => onOpen(item),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ServicesDarkTokens.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: ServicesDarkTokens.border),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 58,
                          height: 58,
                          color: ServicesDarkTokens.surfaceElevated,
                          child: item.imageUrl != null &&
                                  item.imageUrl!.isNotEmpty
                              ? AppNetworkImage(
                                  imageUrl: item.imageUrl!,
                                  width: 58,
                                  height: 58,
                                  fit: BoxFit.cover,
                                )
                              : Icon(
                                  tab == EngineeringFavoritesTab.services
                                      ? Icons.engineering_rounded
                                      : tab == EngineeringFavoritesTab.engineers
                                          ? Icons.person_outline_rounded
                                          : Icons.business_outlined,
                                  color: ServicesDarkTokens.amber,
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: ServicesDarkTokens.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (item.subtitle != null &&
                                item.subtitle!.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                item.subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: ServicesDarkTokens.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                            if (item.price != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                '${item.price!.toStringAsFixed(0)} ${item.currency ?? 'EGP'}',
                                style: const TextStyle(
                                  color: ServicesDarkTokens.amber,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        key: Key('eng_favorite_remove_${item.targetId}'),
                        tooltip: isArabic ? 'إزالة من المفضلة' : 'Remove',
                        onPressed: () => onRemove(item),
                        icon: const Icon(
                          Icons.favorite_rounded,
                          color: Color(0xFFEF4444),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
