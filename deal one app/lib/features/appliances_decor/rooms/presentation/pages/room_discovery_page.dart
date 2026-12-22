import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/appliances_decor/rooms/application/providers/rooms_providers.dart';
import 'package:market_space/features/appliances_decor/rooms/domain/models/room_category_model.dart';

class RoomDiscoveryPage extends ConsumerStatefulWidget {
  final RoomCategoryModel room;

  const RoomDiscoveryPage({super.key, required this.room});

  @override
  ConsumerState<RoomDiscoveryPage> createState() => _RoomDiscoveryPageState();
}

class _RoomDiscoveryPageState extends ConsumerState<RoomDiscoveryPage> {
  String _sortBy = 'newest';

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final roomTitle = isArabic ? widget.room.nameAr : widget.room.nameEn;
    final productsAsync = ref.watch(
      roomProductsProvider((slug: widget.room.slug, sortBy: _sortBy)),
    );

    return Scaffold(
      backgroundColor: CommerceDesignTokens.backgroundOf(context),
      appBar: AppBar(
        title: Text(roomTitle),
        backgroundColor: CommerceDesignTokens.surfaceOf(context),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: CommerceDesignTokens.spaceLg,
              vertical: CommerceDesignTokens.spaceSm,
            ),
            child: Row(
              children: [
                ChoiceChip(
                  label: Text(isArabic ? 'الأحدث' : 'Newest'),
                  selected: _sortBy == 'newest',
                  onSelected: (_) => setState(() => _sortBy = 'newest'),
                ),
                const SizedBox(width: CommerceDesignTokens.spaceSm),
                ChoiceChip(
                  label: Text(isArabic ? 'الأقل سعراً' : 'Price: Low'),
                  selected: _sortBy == 'price_asc',
                  onSelected: (_) => setState(() => _sortBy = 'price_asc'),
                ),
                const SizedBox(width: CommerceDesignTokens.spaceSm),
                ChoiceChip(
                  label: Text(isArabic ? 'الأعلى سعراً' : 'Price: High'),
                  selected: _sortBy == 'price_desc',
                  onSelected: (_) => setState(() => _sortBy = 'price_desc'),
                ),
              ],
            ),
          ),
          Expanded(
            child: productsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator.adaptive(),
              ),
              error: (_, _) => Center(
                child: Text(
                  isArabic
                      ? 'تعذر تحميل منتجات الغرفة'
                      : 'Failed to load room products',
                  style: CommerceDesignTokens.bodyMedium(context),
                ),
              ),
              data: (page) {
                if (page.items.isEmpty) {
                  return Center(
                    child: Text(
                      isArabic
                          ? 'لا توجد منتجات متاحة لهذه الغرفة حالياً'
                          : 'No products available for this room right now',
                      style: CommerceDesignTokens.bodyMedium(context),
                    ),
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = CommerceDesignTokens.productGridColumnsForWidth(
                      constraints.maxWidth,
                    );
                    return GridView.builder(
                      padding: const EdgeInsets.all(CommerceDesignTokens.spaceLg),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        crossAxisSpacing: CommerceDesignTokens.spaceMd,
                        mainAxisSpacing: CommerceDesignTokens.spaceMd,
                        childAspectRatio: 0.72,
                      ),
                      itemCount: page.items.length,
                      itemBuilder: (context, index) {
                        final item = page.items[index];
                        return InkWell(
                          borderRadius: BorderRadius.circular(
                            CommerceDesignTokens.radiusLg,
                          ),
                          onTap: () => context.push(
                            '${RouteNames.listingDetail}/${item.id}',
                          ),
                          child: Container(
                            decoration:
                                CommerceDesignTokens.cardDecoration(context),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: item.imageUrl != null
                                      ? Image.network(
                                          item.imageUrl!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => const Icon(
                                            Icons.image_outlined,
                                          ),
                                        )
                                      : const Icon(Icons.image_outlined),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(
                                    CommerceDesignTokens.spaceSm,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        style: CommerceDesignTokens.titleSmall(
                                          context,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${item.price.toStringAsFixed(0)} ${item.currency}',
                                        style: CommerceDesignTokens.priceStyle(
                                          context,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
