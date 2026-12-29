import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/loading/loading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/categories/domain/entities/category_entity.dart';
import 'package:market_space/features/categories/presentation/providers/categories_providers.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';
import 'package:market_space/features/search/data/dto/search_dto.dart';
import 'package:market_space/features/search/presentation/providers/search_providers.dart';

/// Category-scoped subcategory browser for sections whose navigation bar
/// includes a dedicated `Categories` tab (Building Materials, Appliances & Decor,
/// Fashion & Accessories). Backed by real `GET /api/v1/categories/:slug`.
class SectionCategoriesPage extends ConsumerWidget {
  final String categorySlug;

  const SectionCategoriesPage({super.key, required this.categorySlug});

  String _sectionTitle(String slug, bool isArabic) {
    switch (MapCategoryRegistry.normalizeSlug(slug)) {
      case MapCategoryRegistry.buildingMaterialsSlug:
        return isArabic
            ? 'أقسام مواد البناء والكهرباء'
            : 'Building Materials Categories';
      case MapCategoryRegistry.homeAppliancesSlug:
        return isArabic
            ? 'أقسام الأجهزة والديكور'
            : 'Appliances & Decor Categories';
      case MapCategoryRegistry.fashionSlug:
        return isArabic
            ? 'أقسام الأزياء والإكسسوارات'
            : 'Fashion & Accessories Categories';
      default:
        return isArabic ? 'الأقسام الفرعية' : 'Categories';
    }
  }

  void _openCategorySearch(
    BuildContext context,
    WidgetRef ref,
    String targetSlug,
  ) {
    ref.read(searchQueryProvider.notifier).state = '';
    ref.read(searchActiveQueryDtoProvider.notifier).state = SearchQueryDto(
      categorySlug: targetSlug,
    );
    context.push(RouteNames.search);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final normalizedSlug = MapCategoryRegistry.normalizeSlug(categorySlug);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final categoryAsync = ref.watch(categoryBySlugProvider(normalizedSlug));

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: _sectionTitle(normalizedSlug, isArabic),
              showBackButton: Navigator.of(context).canPop(),
            ),
            Expanded(
              child: categoryAsync.when(
                loading: () => const CategoryListSkeleton(),
                error: (err, _) => DealOneErrorStateView(
                  error: err,
                  onRetry: () =>
                      ref.invalidate(categoryBySlugProvider(normalizedSlug)),
                ),
                data: (category) {
                  final children = _mergeBuildingMaterialCategories(
                    normalizedSlug,
                    category.subcategories,
                  );
                  return RefreshIndicator(
                    color: DealOneTokens.navy,
                    onRefresh: () async {
                      ref.invalidate(categoryBySlugProvider(normalizedSlug));
                    },
                    child: ListView(
                      key: PageStorageKey<String>(
                        'section_categories_scroll_$normalizedSlug',
                      ),
                      padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 28),
                      children: [
                        _AllCategoryBannerCard(
                          category: category,
                          isArabic: isArabic,
                          onTap: () =>
                              _openCategorySearch(context, ref, normalizedSlug),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (children.isEmpty)
                          DealOneEmptyStateView(
                            icon: Icons.category_outlined,
                            title: isArabic
                                ? 'لا توجد أقسام فرعية حالياً'
                                : 'No subcategories available yet',
                            description: isArabic
                                ? 'يمكنك تصفح جميع إعلانات القسم مباشرة.'
                                : 'You can browse all listings in this section directly.',
                            actionLabel: isArabic
                                ? 'تصفح القسم'
                                : 'Browse Section',
                            onAction: () => _openCategorySearch(
                              context,
                              ref,
                              normalizedSlug,
                            ),
                          )
                        else
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: children.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: context.isTablet ? 3 : 2,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: 1.45,
                                ),
                            itemBuilder: (context, index) {
                              final sub = children[index];
                              return _SubcategoryTile(
                                category: sub,
                                isArabic: isArabic,
                                onTap: () => _openCategorySearch(
                                  context,
                                  ref,
                                  sub.slug.isNotEmpty
                                      ? sub.slug
                                      : normalizedSlug,
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllCategoryBannerCard extends StatelessWidget {
  final CategoryItem category;
  final bool isArabic;
  final VoidCallback onTap;

  const _AllCategoryBannerCard({
    required this.category,
    required this.isArabic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DealOneTokens.navy,
      borderRadius: AppRadii.lg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.lg,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: AppRadii.md,
                ),
                child: const Icon(Icons.grid_view_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic
                          ? 'تصفح كل ${category.nameAr}'
                          : 'Browse All ${category.nameEn}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isArabic
                          ? 'عرض كافة الإعلانات والمنتجات المتاحة'
                          : 'View all available listings and products',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                isArabic
                    ? Icons.arrow_back_ios_new_rounded
                    : Icons.arrow_forward_ios_rounded,
                color: Colors.white,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubcategoryTile extends StatelessWidget {
  final CategoryItem category;
  final bool isArabic;
  final VoidCallback onTap;

  const _SubcategoryTile({
    required this.category,
    required this.isArabic,
    required this.onTap,
  });

  ({IconData icon, Color color}) _styleForSlug(String slug, String nameAr) {
    final s = '${slug.toLowerCase()} $nameAr';
    if (s.contains('steel') || s.contains('حديد')) {
      return (icon: Icons.view_week_rounded, color: const Color(0xFF94A3B8));
    }
    if (s.contains('cement') || s.contains('أسمنت') || s.contains('جبس')) {
      return (icon: Icons.inventory_2_rounded, color: const Color(0xFFF59E0B));
    }
    if (s.contains('brick') || s.contains('طوب') || s.contains('بلوك')) {
      return (icon: Icons.grid_view_rounded, color: const Color(0xFFEF4444));
    }
    if (s.contains('electr') || s.contains('كهرب') || s.contains('كابلات')) {
      return (icon: Icons.bolt_rounded, color: const Color(0xFFEAB308));
    }
    if (s.contains('plumb') || s.contains('سباك') || s.contains('مواسير')) {
      return (icon: Icons.plumbing_rounded, color: const Color(0xFF38BDF8));
    }
    if (s.contains('paint') || s.contains('دهان') || s.contains('عوازل') || s.contains('عزل')) {
      return (icon: Icons.format_paint_rounded, color: const Color(0xFFA855F7));
    }
    if (s.contains('sand') || s.contains('رمل') || s.contains('زلط') || s.contains('خرسان')) {
      return (icon: Icons.terrain_rounded, color: const Color(0xFFD97706));
    }
    if (s.contains('ceramic') || s.contains('سيراميك') || s.contains('رخام') || s.contains('بورسلين')) {
      return (icon: Icons.layers_rounded, color: const Color(0xFF14B8A6));
    }
    if (s.contains('wood') || s.contains('خشب') || s.contains('أبواب')) {
      return (icon: Icons.door_front_door_outlined, color: const Color(0xFFB45309));
    }
    if (s.contains('alum') || s.contains('ألوميتال') || s.contains('زجاج')) {
      return (icon: Icons.window_rounded, color: const Color(0xFF60A5FA));
    }
    if (s.contains('tool') || s.contains('عدد') || s.contains('معدات')) {
      return (icon: Icons.handyman_rounded, color: const Color(0xFF22C55E));
    }
    return (icon: Icons.construction_rounded, color: const Color(0xFFF59E0B));
  }

  @override
  Widget build(BuildContext context) {
    final style = _styleForSlug(category.slug, category.nameAr);
    return Material(
      color: DealOneTokens.cardSurfaceOf(context),
      borderRadius: AppRadii.lg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.lg,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: AppRadii.lg,
            border: Border.all(
              color: style.color.withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: style.color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(style.icon, color: style.color, size: 20),
                  ),
                  Icon(
                    isArabic
                        ? Icons.arrow_back_ios_new_rounded
                        : Icons.arrow_forward_ios_rounded,
                    size: 13,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ],
              ),
              Text(
                isArabic ? category.nameAr : category.nameEn,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: DealOneTokens.textPrimaryOf(context),
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

List<CategoryItem> _mergeBuildingMaterialCategories(
  String normalizedSlug,
  List<CategoryItem> backendItems,
) {
  if (normalizedSlug != 'building-materials') return backendItems;

  const extraCategories = <({String slug, String ar, String en})>[
    (slug: 'sand-gravel-concrete', ar: 'رمل وزلط وخرسانة جاهزة', en: 'Sand, Gravel & Concrete'),
    (slug: 'ceramics-porcelain-marble', ar: 'سيراميك وبورسلين ورخام', en: 'Ceramics, Porcelain & Marble'),
    (slug: 'wood-doors-windows', ar: 'أخشاب وأبواب وشبابيك', en: 'Wood, Doors & Windows'),
    (slug: 'aluminum-glass', ar: 'ألوميتال وزجاج', en: 'Aluminum & Glass'),
    (slug: 'waterproofing-insulation', ar: 'عزل مائي وحراري', en: 'Waterproofing & Insulation'),
    (slug: 'construction-tools-equipment', ar: 'عدد ومعدات البناء', en: 'Construction Tools & Equipment'),
  ];

  final existingSlugs = backendItems.map((e) => e.slug.toLowerCase()).toSet();
  final merged = <CategoryItem>[...backendItems];
  for (final extra in extraCategories) {
    if (!existingSlugs.contains(extra.slug)) {
      merged.add(
        CategoryItem(
          id: extra.slug,
          slug: extra.slug,
          nameAr: extra.ar,
          nameEn: extra.en,
        ),
      );
    }
  }
  return merged;
}
