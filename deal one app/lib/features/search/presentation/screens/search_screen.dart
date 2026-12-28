import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/core/widgets/cards/deal_one_listing_card_skeleton.dart';
import 'package:market_space/features/categories/domain/entities/category_entity.dart';
import 'package:market_space/features/categories/presentation/providers/categories_providers.dart';
import 'package:market_space/features/filters/presentation/providers/filter_providers.dart';
import 'package:market_space/features/filters/presentation/widgets/active_filter_chips_bar.dart';
import 'package:market_space/features/filters/presentation/widgets/dynamic_filter_sheet.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';
import 'package:market_space/features/listings/presentation/widgets/deal_one_listing_card.dart';
import 'package:market_space/features/search/data/dto/search_dto.dart';
import 'package:market_space/features/search/presentation/providers/search_providers.dart';

class SearchScreen extends ConsumerStatefulWidget {
  final bool initialOpenFilters;
  final String? initialCategorySlug;
  final String? initialCategoryId;
  final bool lockRootCategory;

  const SearchScreen({
    super.key,
    this.initialOpenFilters = false,
    this.initialCategorySlug,
    this.initialCategoryId,
    this.lockRootCategory = false,
  });

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    final current = ref.read(searchActiveQueryDtoProvider);
    if (current.query.isNotEmpty) {
      _controller.text = current.query;
    }
    if (widget.initialCategorySlug != null ||
        widget.initialCategoryId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final existing = ref.read(searchActiveQueryDtoProvider);
        if (existing.categorySlug != widget.initialCategorySlug ||
            existing.categoryId != widget.initialCategoryId) {
          ref.read(searchActiveQueryDtoProvider.notifier).state =
              SearchQueryDto(
                query: '',
                categorySlug: widget.initialCategorySlug,
                categoryId: widget.initialCategoryId,
                sort: existing.sort,
                page: 1,
              );
          _controller.clear();
        }
      });
    }
    if (widget.initialOpenFilters) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _openDynamicFilterSheet(context, null);
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final current = ref.read(searchActiveQueryDtoProvider);
      ref.read(searchActiveQueryDtoProvider.notifier).state = current.copyWith(
        query: val,
        page: 1,
      );
    });
  }

  void _selectCategory(String? slug, {String? categoryId}) {
    if (widget.lockRootCategory && slug == null) return;
    final current = ref.read(searchActiveQueryDtoProvider);
    ref.read(searchActiveQueryDtoProvider.notifier).state = SearchQueryDto(
      query: current.query,
      categorySlug: slug,
      categoryId: categoryId,
      governorateId: current.governorateId,
      cityId: current.cityId,
      sort: current.sort,
      page: 1,
    );
  }

  void _changeSort(String sort) {
    final current = ref.read(searchActiveQueryDtoProvider);
    ref.read(searchActiveQueryDtoProvider.notifier).state = current.copyWith(
      sort: sort,
      page: 1,
    );
  }

  void _openDynamicFilterSheet(
    BuildContext context,
    CategoryItem? activeRootCategory,
  ) {
    final current = ref.read(searchActiveQueryDtoProvider);
    DynamicFilterSheet.show(
      context,
      currentQuery: current,
      onApply: (updated) {
        final enforced = widget.lockRootCategory &&
                (updated.categorySlug == null || updated.categorySlug!.isEmpty)
            ? updated.copyWith(
                categorySlug:
                    widget.initialCategorySlug ?? current.categorySlug,
                categoryId: widget.initialCategoryId ?? current.categoryId,
              )
            : updated;
        ref.read(searchActiveQueryDtoProvider.notifier).state = enforced;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final activeDto = ref.watch(searchActiveQueryDtoProvider);
    final searchAsync = ref.watch(searchResultsProvider);
    final categoriesAsync = ref.watch(categoryTreeProvider);
    final filterConfigAsync = ref.watch(
      publishedFilterConfigProvider(activeDto.categorySlug),
    );
    final filterConfig = filterConfigAsync.valueOrNull;

    CategoryItem? activeRootCategory;
    categoriesAsync.whenData((cats) {
      for (final root in cats) {
        if (root.slug == activeDto.categorySlug ||
            root.subcategories.any((s) => s.slug == activeDto.categorySlug)) {
          activeRootCategory = root;
          break;
        }
      }
    });

    final isDark = AppColors.isDark(context);
    final bgColor = isDark ? const Color(0xFF0E141F) : const Color(0xFFF5F7FB);
    final surfaceColor = isDark ? const Color(0xFF172030) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2B3952) : const Color(0xFFD6DFEC);
    final primaryText = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final mutedText = isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
    final selectedBg = isDark ? const Color(0xFFF59E0B) : DealOneDesignColors.navy;
    final selectedFg = isDark ? const Color(0xFF0F172A) : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: surfaceColor,
        foregroundColor: primaryText,
        elevation: 0,
        toolbarHeight: 52,
        titleSpacing: 0,
        title: Container(
          height: 38,
          margin: const EdgeInsetsDirectional.only(end: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          child: TextField(
            controller: _controller,
            textInputAction: TextInputAction.search,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: primaryText,
            ),
            decoration: InputDecoration(
              hintText: widget.lockRootCategory && activeRootCategory != null
                  ? (isArabic
                      ? 'ابحث في ${activeRootCategory!.nameAr}...'
                      : 'Search in ${activeRootCategory!.nameEn}...')
                  : (isArabic
                      ? 'ابحث عن عقار، سيارة، جهاز، أو خدمة...'
                      : 'Search properties, cars, appliances...'),
              hintStyle: TextStyle(fontSize: 12.5, color: mutedText),
              border: InputBorder.none,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 9),
              suffixIcon: _controller.text.isNotEmpty
                  ? IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: Icon(Icons.clear, size: 17, color: mutedText),
                      onPressed: () {
                        _controller.clear();
                        _onQueryChanged('');
                      },
                    )
                  : null,
            ),
            onChanged: _onQueryChanged,
          ),
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: Icon(Icons.tune_rounded, size: 20, color: primaryText),
                tooltip: isArabic ? 'فلاتر' : 'Filters',
                onPressed: () =>
                    _openDynamicFilterSheet(context, activeRootCategory),
              ),
              if (activeDto.activeFilterCount > 0)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: DealOneDesignColors.navy,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${activeDto.activeFilterCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Root Categories bar (hidden when scoped to a single root category)
          if (!widget.lockRootCategory)
            categoriesAsync.when(
              data: (categories) {
                final barH =
                    38.0 +
                    ((context.effectiveTextScale - 1.0).clamp(0.0, 1.2) * 16.0);
                return Container(
                  color: surfaceColor,
                  padding: const EdgeInsets.only(top: 4, bottom: 4),
                  child: SizedBox(
                    height: barH,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length + 1,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          final isAll = activeDto.categorySlug == null;
                          return ChoiceChip(
                            label: Text(isArabic ? 'الكل' : 'All'),
                            selected: isAll,
                            showCheckmark: false,
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 0,
                            ),
                            backgroundColor: bgColor,
                            selectedColor: selectedBg,
                            side: BorderSide(
                              color: isAll ? selectedBg : borderColor,
                            ),
                            labelStyle: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: isAll ? selectedFg : primaryText,
                            ),
                            onSelected: (_) => _selectCategory(null),
                          );
                        }
                        final cat = categories[index - 1];
                        final selected = activeRootCategory?.slug == cat.slug;
                        return ChoiceChip(
                          label: Text(isArabic ? cat.nameAr : cat.nameEn),
                          selected: selected,
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 0,
                          ),
                          backgroundColor: bgColor,
                          selectedColor: selectedBg,
                          side: BorderSide(
                            color: selected ? selectedBg : borderColor,
                          ),
                          labelStyle: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: selected ? selectedFg : primaryText,
                          ),
                          onSelected: (_) =>
                              _selectCategory(cat.slug, categoryId: cat.id),
                        );
                      },
                    ),
                  ),
                );
              },
              loading: () => const SizedBox(height: 38),
              error: (_, _) => const SizedBox.shrink(),
            ),

          // Subcategories bar (when a root category is selected)
          if (activeRootCategory != null &&
              activeRootCategory!.subcategories.isNotEmpty)
            Container(
              color: surfaceColor,
              padding: const EdgeInsets.only(bottom: 6),
              child: SizedBox(
                height:
                    34.0 +
                    ((context.effectiveTextScale - 1.0).clamp(0.0, 1.2) * 14.0),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  scrollDirection: Axis.horizontal,
                  itemCount: activeRootCategory!.subcategories.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      final allRootSelected =
                          activeDto.categorySlug == activeRootCategory!.slug;
                      return FilterChip(
                        label: Text(
                          isArabic
                              ? 'كل ${activeRootCategory!.nameAr}'
                              : 'All ${activeRootCategory!.nameEn}',
                        ),
                        selected: allRootSelected,
                        checkmarkColor: selectedFg,
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 0,
                        ),
                        backgroundColor: bgColor,
                        selectedColor: selectedBg,
                        side: BorderSide(
                          color: allRootSelected ? selectedBg : borderColor,
                        ),
                        labelStyle: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: allRootSelected ? selectedFg : primaryText,
                        ),
                        onSelected: (_) => _selectCategory(
                          activeRootCategory!.slug,
                          categoryId: activeRootCategory!.id,
                        ),
                      );
                    }
                    final sub = activeRootCategory!.subcategories[index - 1];
                    final isSelected = activeDto.categorySlug == sub.slug;
                    return FilterChip(
                      label: Text(isArabic ? sub.nameAr : sub.nameEn),
                      selected: isSelected,
                      checkmarkColor: selectedFg,
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 0,
                      ),
                      backgroundColor: bgColor,
                      selectedColor: selectedBg,
                      side: BorderSide(
                        color: isSelected ? selectedBg : borderColor,
                      ),
                      labelStyle: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? selectedFg : primaryText,
                      ),
                      onSelected: (_) =>
                          _selectCategory(sub.slug, categoryId: sub.id),
                    );
                  },
                ),
              ),
            ),

          // Active Filter Chips Bar
          ActiveFilterChipsBar(
            query: activeDto,
            config: filterConfig,
            onChanged: (updated) {
              ref.read(searchActiveQueryDtoProvider.notifier).state = updated;
            },
            onClearAll: () {
              ref.read(searchActiveQueryDtoProvider.notifier).state =
                  SearchQueryDto(
                    query: activeDto.query,
                    categorySlug: activeDto.categorySlug ??
                        (widget.lockRootCategory
                            ? widget.initialCategorySlug
                            : null),
                    categoryId: activeDto.categoryId ??
                        (widget.lockRootCategory
                            ? widget.initialCategoryId
                            : null),
                    sort: activeDto.sort,
                    page: 1,
                  );
            },
          ),

          // Sort & Results count bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: borderColor, width: 0.6)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: searchAsync.maybeWhen(
                    data: (res) => Text(
                      isArabic
                          ? '${res.totalCount} نتيجة'
                          : '${res.totalCount} results',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: mutedText,
                      ),
                    ),
                    orElse: () => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: (filterConfig != null &&
                          filterConfig.sortOptions.any((s) => s.value == activeDto.sort))
                      ? activeDto.sort
                      : (['newest', 'price_asc', 'price_desc'].contains(activeDto.sort)
                          ? activeDto.sort
                          : 'newest'),
                  dropdownColor: surfaceColor,
                  underline: const SizedBox.shrink(),
                  isDense: true,
                  iconEnabledColor: primaryText,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: primaryText,
                  ),
                  items: (filterConfig != null && filterConfig.sortOptions.isNotEmpty)
                      ? filterConfig.sortOptions
                          .map(
                            (opt) => DropdownMenuItem<String>(
                              value: opt.value,
                              child: Text(opt.label(isArabic)),
                            ),
                          )
                          .toList()
                      : [
                          DropdownMenuItem(
                            value: 'newest',
                            child: Text(isArabic ? 'الأحدث' : 'Newest'),
                          ),
                          DropdownMenuItem(
                            value: 'price_asc',
                            child: Text(
                              isArabic ? 'السعر: من الأقل' : 'Price: Low to High',
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'price_desc',
                            child: Text(
                              isArabic ? 'السعر: من الأعلى' : 'Price: High to Low',
                            ),
                          ),
                        ],
                  onChanged: (val) {
                    if (val != null) _changeSort(val);
                  },
                ),
              ],
            ),
          ),

          // Results Grid + Pagination
          Expanded(
            child: searchAsync.when(
              data: (result) {
                if (result.items.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 64,
                          color: AppColors.textMutedOf(context),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          isArabic
                              ? 'لا توجد نتائج مطابقة للفلاتر الحالية'
                              : 'No matching listings found',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ],
                    ),
                  );
                }

                return CustomScrollView(
                  key: const PageStorageKey<String>('search_results_scroll'),
                  slivers: _buildDynamicSearchSlivers(
                    context,
                    items: result.items,
                    isArabic: isArabic,
                    surfaceColor: surfaceColor,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    mutedText: mutedText,
                  ),
                );
              },
              loading: () => GridView.builder(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: context.responsiveProductGridDelegate(
                  baseMainAxisExtent: 292,
                ),
                itemCount: 6,
                itemBuilder: (_, _) => const DealOneListingCardSkeleton(),
              ),
              error: (err, _) {
                final presented = ErrorPresenter.present(
                  err,
                  isArabic: isArabic,
                );
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 48,
                          color: AppColors.errorOf(context),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          presented.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          presented.message,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textMutedOf(context),
                          ),
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: () =>
                              ref.invalidate(searchResultsProvider),
                          child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDynamicSearchSlivers(
    BuildContext context, {
    required List<ListingItem> items,
    required bool isArabic,
    required Color surfaceColor,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
  }) {
    final slivers = <Widget>[];
    final gridDelegate = context.responsiveProductGridDelegate(
      baseMainAxisExtent: 292,
    );

    // Extract unique offices / companies / stores from real items for logo storefront strip
    final seenAccountIds = <String>{};
    final storeItems = <ListingItem>[];
    for (final item in items) {
      final accId = item.accountId ?? item.sellerName;
      if (accId.isNotEmpty && seenAccountIds.add(accId)) {
        storeItems.add(item);
      }
      if (storeItems.length >= 8) break;
    }

    int cursor = 0;
    int blockIndex = 0;
    while (cursor < items.length) {
      // 1) 2-Column Grid block (4 items)
      final gridEnd = (cursor + 4).clamp(0, items.length);
      final chunk = items.sublist(cursor, gridEnd);
      slivers.add(
        SliverPadding(
          padding: EdgeInsets.fromLTRB(10, cursor == 0 ? 8 : 4, 10, 6),
          sliver: SliverGrid(
            gridDelegate: gridDelegate,
            delegate: SliverChildBuilderDelegate(
              (context, index) => DealOneListingCard(item: chunk[index]),
              childCount: chunk.length,
            ),
          ),
        ),
      );
      cursor = gridEnd;

      // 2) Interspersed Companies & Offices Logo Storefront Strip (after first grid)
      if (blockIndex == 0 && storeItems.isNotEmpty) {
        slivers.add(
          SliverToBoxAdapter(
            child: _SearchOfficesAndStoresStrip(
              storeItems: storeItems,
              sectionSlug: widget.initialCategorySlug ?? 'services',
              isArabic: isArabic,
              surfaceColor: surfaceColor,
              borderColor: borderColor,
              primaryText: primaryText,
              mutedText: mutedText,
            ),
          ),
        );
      }

      // 3) Wide Spotlight Card
      if (cursor < items.length) {
        final spotlight = items[cursor];
        cursor++;
        slivers.add(
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            sliver: SliverToBoxAdapter(
              child: _WideSpotlightProductCard(
                item: spotlight,
                isArabic: isArabic,
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                primaryText: primaryText,
                mutedText: mutedText,
              ),
            ),
          ),
        );
      }

      // 4) Horizontal Carousel Strip (up to 4 items)
      if (cursor < items.length) {
        final railEnd = (cursor + 4).clamp(0, items.length);
        final railItems = items.sublist(cursor, railEnd);
        cursor = railEnd;
        slivers.add(
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
                  child: Text(
                    isArabic ? 'خدمات مقترحة لك' : 'Recommended Services',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: primaryText,
                    ),
                  ),
                ),
                SizedBox(
                  height: 292,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    itemCount: railItems.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (ctx, i) => SizedBox(
                      width: 185,
                      child: DealOneListingCard(item: railItems[i]),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
        );
      }

      blockIndex++;
    }

    // Bottom clearance above floating bottom nav bar
    slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 110)));
    return slivers;
  }
}

class _SearchOfficesAndStoresStrip extends StatelessWidget {
  final List<ListingItem> storeItems;
  final String sectionSlug;
  final bool isArabic;
  final Color surfaceColor;
  final Color borderColor;
  final Color primaryText;
  final Color mutedText;

  const _SearchOfficesAndStoresStrip({
    required this.storeItems,
    required this.sectionSlug,
    required this.isArabic,
    required this.surfaceColor,
    required this.borderColor,
    required this.primaryText,
    required this.mutedText,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                const Icon(
                  Icons.business_rounded,
                  size: 18,
                  color: Color(0xFFF59E0B),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isArabic
                        ? 'الشركات والمكاتب الهندسية المعتمدة'
                        : 'Verified Offices & Companies',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: primaryText,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => context.push(
                    RouteNames.departmentStoresFor(sectionSlug),
                  ),
                  child: Text(
                    isArabic ? 'عرض الكل' : 'View All',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFF59E0B),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 126,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: storeItems.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final item = storeItems[index];
                final name = item.sellerName.isNotEmpty
                    ? item.sellerName
                    : (isArabic ? 'مكتب هندسي معتمد' : 'Verified Office');
                final logo = item.primaryImageUrl;
                final accountId = item.accountId;

                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    if (accountId != null && accountId.isNotEmpty) {
                      context.push(
                        RouteNames.departmentStoreProfileFor(
                          sectionSlug,
                          accountId,
                        ),
                      );
                    } else {
                      context.push('/listings/${item.id}');
                    }
                  },
                  child: Container(
                    width: 156,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 48,
                            height: 48,
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
                            child: (logo != null && logo.isNotEmpty)
                                ? Image.network(
                                    logo,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.engineering_rounded,
                                      color: Color(0xFFF59E0B),
                                    ),
                                  )
                                : const Icon(
                                    Icons.engineering_rounded,
                                    color: Color(0xFFF59E0B),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: primaryText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isArabic ? 'زيارة المتجر / المكتب' : 'Visit Store',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFF59E0B),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _WideSpotlightProductCard extends StatelessWidget {
  final ListingItem item;
  final bool isArabic;
  final Color surfaceColor;
  final Color borderColor;
  final Color primaryText;
  final Color mutedText;

  const _WideSpotlightProductCard({
    required this.item,
    required this.isArabic,
    required this.surfaceColor,
    required this.borderColor,
    required this.primaryText,
    required this.mutedText,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = item.primaryImageUrl;
    final priceText = item.price > 0
        ? formatEgpPrice(item.price, isArabic: isArabic)
        : (isArabic ? 'السعر عند التواصل' : 'Contact for price');
    final location = [
      if (item.cityNameAr.isNotEmpty) item.cityNameAr,
      if (item.governorateNameAr.isNotEmpty) item.governorateNameAr,
    ].join(' • ');

    return InkWell(
      onTap: () => context.push('/listings/${item.id}'),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 126,
                child: (imageUrl != null && imageUrl.isNotEmpty)
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: borderColor.withValues(alpha: 0.3),
                          child: Icon(Icons.image_outlined, color: mutedText),
                        ),
                      )
                    : Container(
                        color: borderColor.withValues(alpha: 0.3),
                        child: Icon(Icons.image_outlined, color: mutedText),
                      ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (item.isFeatured)
                        Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isArabic ? 'منتج مميز' : 'Featured',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFF59E0B),
                            ),
                          ),
                        ),
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: primaryText,
                        ),
                      ),
                      if (location.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5, color: mutedText),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        priceText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFF59E0B),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
