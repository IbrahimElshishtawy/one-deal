import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/appliances_decor/discovery/application/providers/appliances_discovery_providers.dart';
import 'package:market_space/features/appliances_decor/discovery/domain/models/appliances_discovery_models.dart';
import 'package:market_space/features/appliances_decor/discovery/presentation/widgets/discovery_masonry_grid.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Dynamic Editorial Collection Details page for Appliances & Decor.
/// Supports cover banner, title, description, Masonry Grid, cursor pagination, and share.
class EditorialCollectionDetailPage extends ConsumerStatefulWidget {
  final String slug;
  final EditorialCollectionModel? initialCollection;

  const EditorialCollectionDetailPage({
    super.key,
    required this.slug,
    this.initialCollection,
  });

  @override
  ConsumerState<EditorialCollectionDetailPage> createState() =>
      _EditorialCollectionDetailPageState();
}

class _EditorialCollectionDetailPageState
    extends ConsumerState<EditorialCollectionDetailPage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 360) {
      ref
          .read(collectionDetailsControllerProvider(widget.slug).notifier)
          .loadMore();
    }
  }

  Future<void> _shareCollection(
    EditorialCollectionModel? collection,
    bool isArabic,
  ) async {
    final title = collection?.localizedTitle(isArabic) ?? widget.slug;
    final shareText = isArabic
        ? 'اكتشف تجميعة "$title" في قسم الأجهزة والديكور على Deal One'
        : 'Explore "$title" in Appliances & Decor on Deal One';
    await Clipboard.setData(ClipboardData(text: shareText));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic ? 'تم نسخ رابط التجميعة للمشاركة' : 'Collection link copied',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final state = ref.watch(collectionDetailsControllerProvider(widget.slug));
    final controller = ref.read(
      collectionDetailsControllerProvider(widget.slug).notifier,
    );
    final collection = state.collection ?? widget.initialCollection;
    final hPad = context.horizontalScreenPadding;

    return Scaffold(
      backgroundColor: CommerceDesignTokens.backgroundOf(context),
      body: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: CommerceDesignTokens.backgroundOf(context),
            title: Text(
              collection?.localizedTitle(isArabic) ??
                  (isArabic ? 'تجميعة مختارة' : 'Collection'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              IconButton(
                key: const Key('collection_share_button'),
                tooltip: isArabic ? 'مشاركة التجميعة' : 'Share collection',
                icon: const Icon(Icons.share_outlined),
                onPressed: () => _shareCollection(collection, isArabic),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (collection?.coverImageUrl != null &&
                      collection!.coverImageUrl!.trim().isNotEmpty)
                    AppNetworkImage(
                      imageUrl: collection.coverImageUrl!,
                      fit: BoxFit.cover,
                      variantSize: ImageVariantSize.mediumCard,
                      backgroundColor: const Color(0xFF16191E),
                    )
                  else
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF1B2B48), Color(0xFF0F172A)],
                        ),
                      ),
                    ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.25),
                          Colors.black.withValues(alpha: 0.78),
                        ],
                      ),
                    ),
                  ),
                  if (collection != null &&
                      collection.localizedDescription(isArabic).isNotEmpty)
                    PositionedDirectional(
                      start: 16,
                      end: 16,
                      bottom: 16,
                      child: Text(
                        collection.localizedDescription(isArabic),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 13,
                          height: 1.35,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          if (state.isLoading && state.items.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(top: 16),
                child: DiscoveryMasonrySkeleton(),
              ),
            )
          else if (state.error != null && state.items.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 24),
                child: DealOneSectionErrorCard(
                  error: state.error!,
                  onRetry: () => controller.loadInitial(),
                ),
              ),
            )
          else if (state.items.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 24),
                child: DealOneSectionEmptyCard(
                  message: isArabic
                      ? 'لا توجد منتجات متاحة في هذه التجميعة حالياً'
                      : 'No products available in this collection right now',
                ),
              ),
            )
          else ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: DiscoveryMasonryGrid(
                  items: state.items,
                  padding: EdgeInsets.symmetric(horizontal: hPad),
                ),
              ),
            ),
            if (state.isLoadingMore)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                    ),
                  ),
                ),
              ),
          ],

          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }
}
