import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/loading/loading.dart';
import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/features/construction_electrical/domain/entities/materials_home_entities.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';
import 'package:market_space/features/listings/data/dto/listing_dto.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';
import 'package:market_space/features/listings/presentation/providers/listings_providers.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

final _buildingMaterialCategoryListingsProvider =
    FutureProvider.autoDispose.family<ListingFeed, String>((ref, slug) async {
      final repo = ref.watch(listingsRepositoryProvider);
      return repo.getListingsFeed(
        FilterListingsDto(categorySlug: slug, limit: 30),
      );
    });

/// Unified Building Materials Category Page showing BOTH:
/// 1. Verified Suppliers & Warehouses for this category
/// 2. Products & Materials belonging to this category
class BuildingMaterialCategoryPage extends ConsumerWidget {
  final String categorySlug;
  final String titleAr;
  final List<VerifiedSupplier> suppliers;

  const BuildingMaterialCategoryPage({
    super.key,
    required this.categorySlug,
    required this.titleAr,
    required this.suppliers,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listingsAsync = ref.watch(
      _buildingMaterialCategoryListingsProvider(categorySlug),
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: MaterialsDarkTokens.canvas,
        appBar: AppBar(
          backgroundColor: MaterialsDarkTokens.surface,
          title: Text(titleAr),
        ),
        bottomNavigationBar: const DealOneSectionBottomNav(
          sectionId: 'building-materials',
          activeTabId: SectionNavigationRegistry.homeTabId,
          allowInsideShell: true,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          children: [
            // Section 1: Suppliers for this category
            Text(
              'الموردون والمخازن — $titleAr',
              style: const TextStyle(
                color: MaterialsDarkTokens.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            if (suppliers.isEmpty)
              const Text(
                'لا يوجد موردون مسجلون لهذا القسم حالياً.',
                style: TextStyle(
                  color: MaterialsDarkTokens.textSecondary,
                  fontSize: 12.5,
                ),
              )
            else
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: suppliers.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, idx) {
                    final s = suppliers[idx];
                    return GestureDetector(
                      onTap: () => context.push(
                        '/stores/building-materials/${s.id}',
                      ),
                      child: Container(
                        width: 170,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: MaterialsDarkTokens.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: MaterialsDarkTokens.border),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: MaterialsDarkTokens.surfaceElevated,
                              child: const Icon(
                                Icons.storefront_rounded,
                                color: MaterialsDarkTokens.amber,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: MaterialsDarkTokens.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    s.isVerified ? 'مورد موثق ✓' : 'مورد معتمد',
                                    style: const TextStyle(
                                      color: MaterialsDarkTokens.amber,
                                      fontSize: 11.5,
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
                ),
              ),

            const SizedBox(height: 22),

            // Section 2: Products for this category
            Text(
              'منتجات وخامات — $titleAr',
              style: const TextStyle(
                color: MaterialsDarkTokens.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            listingsAsync.when(
              loading: () => const SizedBox(
                height: 220,
                child: DealOneShimmer(
                  child: SizedBox.expand(),
                ),
              ),
              error: (err, _) => Text(
                'تعذر تحميل المنتجات: $err',
                style: const TextStyle(color: Colors.redAccent),
              ),
              data: (feed) {
                if (feed.items.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'لا توجد منتجات متاحة في هذا القسم حالياً.',
                        style: TextStyle(color: MaterialsDarkTokens.textSecondary),
                      ),
                    ),
                  );
                }
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: feed.items.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.78,
                  ),
                  itemBuilder: (context, idx) {
                    final item = feed.items[idx];
                    final img = item.media.isNotEmpty
                        ? item.media.first.publicUrl
                        : null;
                    return GestureDetector(
                      onTap: () => context.push('/listings/${item.id}'),
                      child: Container(
                        decoration: BoxDecoration(
                          color: MaterialsDarkTokens.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: MaterialsDarkTokens.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: img != null && img.isNotEmpty
                                  ? AppNetworkImage(
                                      imageUrl: img,
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                    )
                                  : const Center(
                                      child: Icon(
                                        Icons.construction_outlined,
                                        color: MaterialsDarkTokens.textMuted,
                                      ),
                                    ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: MaterialsDarkTokens.textPrimary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${item.price.toStringAsFixed(0)} ${item.currency}',
                                    style: const TextStyle(
                                      color: MaterialsDarkTokens.amber,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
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
            ),
          ],
        ),
      ),
    );
  }
}
