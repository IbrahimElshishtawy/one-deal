import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/appliances_decor/application/providers/commerce_categories_providers.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/category_banner_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/category_empty_state_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/category_error_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/category_filter_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/category_header_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/category_loading_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/category_search_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/category_sort_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/category_title_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/featured_products_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/product_grid_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/subcategory_grid_widget.dart';

/// Dynamic Category Landing Page driven 100% by Backend Category ID / Slug.
/// Supports unlimited nested subcategories, per-category dynamic filters,
/// debounced search, sorting, featured strip, and infinite scroll pagination.
class CategoryLandingPage extends ConsumerStatefulWidget {
  final String categoryIdOrSlug;
  final String? fallbackTitle;

  const CategoryLandingPage({
    super.key,
    required this.categoryIdOrSlug,
    this.fallbackTitle,
  });

  @override
  ConsumerState<CategoryLandingPage> createState() =>
      _CategoryLandingPageState();
}

class _CategoryLandingPageState extends ConsumerState<CategoryLandingPage> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 260) {
      ref
          .read(
            categoryLandingControllerProvider(widget.categoryIdOrSlug).notifier,
          )
          .loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final state = ref.watch(
      categoryLandingControllerProvider(widget.categoryIdOrSlug),
    );
    final ctrl = ref.read(
      categoryLandingControllerProvider(widget.categoryIdOrSlug).notifier,
    );

    final appBarTitle = state.category?.localizedName(isArabic: isArabic) ??
        widget.fallbackTitle ??
        (isArabic ? 'القسم' : 'Category');

    return Scaffold(
      backgroundColor: CommerceDesignTokens.backgroundOf(context),
      appBar: AppBar(
        backgroundColor: CommerceDesignTokens.surfaceOf(context),
        foregroundColor: CommerceDesignTokens.textPrimaryOf(context),
        elevation: 0,
        title: Text(
          appBarTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: CommerceDesignTokens.titleMedium(context),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: ctrl.refresh,
        color: CommerceDesignTokens.primary,
        child: CustomScrollView(
          controller: _scrollCtrl,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (state.category != null) ...[
              SliverToBoxAdapter(
                child: CategoryHeaderWidget(
                  category: state.category!,
                  totalProducts: state.pagination.total,
                  isArabic: isArabic,
                ),
              ),
              SliverToBoxAdapter(
                child: CategoryBannerWidget(
                  category: state.category!,
                  isArabic: isArabic,
                ),
              ),
              if (state.category!.children.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      CommerceDesignTokens.spaceLg,
                      CommerceDesignTokens.spaceMd,
                      CommerceDesignTokens.spaceLg,
                      CommerceDesignTokens.spaceXs,
                    ),
                    child: CategoryTitleWidget(
                      title: isArabic ? 'التصنيفات الفرعية' : 'Subcategories',
                      icon: Icons.grid_view_rounded,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SubcategoryGridWidget(
                    subcategories: state.category!.children,
                    isArabic: isArabic,
                    onSubcategoryTap: (sub) {
                      // Preserves Category ID and Navigation Stack
                      context.push(
                        RouteNames.categoryLandingFor(sub.id),
                        extra: sub.localizedName(isArabic: isArabic),
                      );
                    },
                  ),
                ),
              ],
            ],
            SliverToBoxAdapter(
              child: CategorySearchWidget(
                controller: _searchCtrl,
                isArabic: isArabic,
                hasActiveFilters: state.filter.hasActiveFilters,
                onChanged: ctrl.setSearchDebounced,
                onClear: () {
                  _searchCtrl.clear();
                  ctrl.setSearchDebounced('');
                },
                onFilterTap: () => CategoryFilterWidget.showModal(
                  context,
                  schemaFields: state.filtersSchema,
                  currentFilter: state.filter,
                  isArabic: isArabic,
                  onApply: ctrl.applyFilters,
                  onReset: ctrl.resetFilters,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(
                  bottom: CommerceDesignTokens.spaceMd,
                ),
                child: CategorySortWidget(
                  currentSort: state.filter.sort,
                  isArabic: isArabic,
                  onSelectSort: ctrl.setSort,
                ),
              ),
            ),
            if (state.featured.isNotEmpty &&
                state.status == CategoryLandingStatus.success) ...[
              SliverToBoxAdapter(
                child: FeaturedProductsWidget(
                  products: state.featured,
                  isArabic: isArabic,
                  onProductTap: (p) => context.push(
                    RouteNames.listingDetailFor(p.id),
                  ),
                ),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: CommerceDesignTokens.spaceLg),
              ),
            ],
            if (state.status == CategoryLandingStatus.loading ||
                state.status == CategoryLandingStatus.initial)
              const SliverToBoxAdapter(child: CategoryLoadingWidget())
            else if (state.status == CategoryLandingStatus.error)
              SliverToBoxAdapter(
                child: CategoryErrorWidget(
                  isArabic: isArabic,
                  message: state.error != null
                      ? ErrorPresenter.present(state.error!, isArabic: isArabic)
                          .message
                      : (isArabic ? 'حدث خطأ غير متوقع' : 'Unexpected error'),
                  onRetry: ctrl.refresh,
                ),
              )
            else if (state.status == CategoryLandingStatus.empty ||
                state.items.isEmpty)
              SliverToBoxAdapter(
                child: CategoryEmptyStateWidget(
                  isArabic: isArabic,
                  onResetFilters: state.filter.hasActiveFilters
                      ? ctrl.resetFilters
                      : null,
                ),
              )
            else ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    CommerceDesignTokens.spaceLg,
                    0,
                    CommerceDesignTokens.spaceLg,
                    CommerceDesignTokens.spaceSm,
                  ),
                  child: CategoryTitleWidget(
                    title: isArabic ? 'المنتجات' : 'Products',
                    icon: Icons.shopping_bag_outlined,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: ProductGridWidget(
                  products: state.items,
                  isArabic: isArabic,
                  onProductTap: (p) => context.push(
                    RouteNames.listingDetailFor(p.id),
                  ),
                ),
              ),
              if (state.isLoadingMore)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
            ],
            SliverToBoxAdapter(
              child: SizedBox(
                height: MediaQuery.paddingOf(context).bottom + 24,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
