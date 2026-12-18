import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/buyer_journey/presentation/theme/buyer_journey_theme.dart';
import 'package:market_space/features/comparison/application/providers/product_comparison_provider.dart';
import 'package:market_space/features/comparison/domain/models/comparison_models.dart';
import 'package:market_space/features/favorites/presentation/widgets/favorite_heart_button.dart';
import 'package:market_space/features/listings/presentation/widgets/deal_one_listing_card.dart'
    show formatEgpPrice;

/// Professional side-by-side comparison table with:
/// - Sticky product header row (image, title, price, lowest-price badge, favorite, remove)
/// - Sticky attribute label column (RTL-aware) with horizontal scroll for 2–4 products
/// - Visual difference highlighting & "Differences only" toggle
/// - Direct navigation to product details
class ProductComparisonTable extends ConsumerStatefulWidget {
  final List<ComparisonCandidate> items;
  final ComparisonMatrix matrix;
  final bool showDifferencesOnly;
  final bool isLoadingLive;
  final VoidCallback onToggleDifferencesOnly;
  final ValueChanged<String> onRemoveItem;
  final VoidCallback onClearAll;
  final VoidCallback? onBrowseAction;
  final String? browseActionLabel;

  const ProductComparisonTable({
    super.key,
    required this.items,
    required this.matrix,
    required this.showDifferencesOnly,
    required this.isLoadingLive,
    required this.onToggleDifferencesOnly,
    required this.onRemoveItem,
    required this.onClearAll,
    this.onBrowseAction,
    this.browseActionLabel,
  });

  @override
  ConsumerState<ProductComparisonTable> createState() =>
      _ProductComparisonTableState();
}

class _ProductComparisonTableState
    extends ConsumerState<ProductComparisonTable> {
  final ScrollController _headerHorizontalCtrl = ScrollController();
  final ScrollController _bodyHorizontalCtrl = ScrollController();
  bool _isSyncingScroll = false;

  @override
  void initState() {
    super.initState();
    _headerHorizontalCtrl.addListener(_syncFromHeader);
    _bodyHorizontalCtrl.addListener(_syncFromBody);
  }

  void _syncFromHeader() {
    if (_isSyncingScroll || !_bodyHorizontalCtrl.hasClients) return;
    _isSyncingScroll = true;
    _bodyHorizontalCtrl.jumpTo(_headerHorizontalCtrl.offset);
    _isSyncingScroll = false;
  }

  void _syncFromBody() {
    if (_isSyncingScroll || !_headerHorizontalCtrl.hasClients) return;
    _isSyncingScroll = true;
    _headerHorizontalCtrl.jumpTo(_bodyHorizontalCtrl.offset);
    _isSyncingScroll = false;
  }

  @override
  void dispose() {
    _headerHorizontalCtrl.removeListener(_syncFromHeader);
    _bodyHorizontalCtrl.removeListener(_syncFromBody);
    _headerHorizontalCtrl.dispose();
    _bodyHorizontalCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final items = widget.items;

    if (items.isEmpty) {
      return _ComparisonEmptyState(
        isArabic: isArabic,
        actionLabel: widget.browseActionLabel,
        onAction: widget.onBrowseAction,
      );
    }

    final rows = widget.matrix.filteredRows(
      differencesOnly: widget.showDifferencesOnly,
    );
    final group = items.first.categoryGroup;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 380;
        final labelColWidth = isCompact ? 104.0 : 124.0;
        final productColWidth = isCompact ? 156.0 : 176.0;

        return Column(
          children: [
            // Toolbar: Category group + count + differences toggle + clear
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        group.icon,
                        size: 16,
                        color: BuyerJourneyTheme.accentBlue(context),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${group.label(isArabic: isArabic)} (${items.length}/$kMaxComparisonItems)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: BuyerJourneyTheme.textPrimary(context),
                        ),
                      ),
                      if (widget.isLoadingLive) ...[
                        const SizedBox(width: 8),
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ],
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FilterChip(
                        key: const Key('comparison_diff_only_toggle'),
                        visualDensity: VisualDensity.compact,
                        selected: widget.showDifferencesOnly,
                        onSelected: (_) => widget.onToggleDifferencesOnly(),
                        label: Text(
                          isArabic ? 'الاختلافات فقط' : 'Differences only',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                      const SizedBox(width: 4),
                      TextButton(
                        key: const Key('comparison_clear_all_btn'),
                        onPressed: widget.onClearAll,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        child: Text(
                          isArabic ? 'مسح الكل' : 'Clear',
                          style: const TextStyle(
                            color: Color(0xFFEF4444),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (items.length < kMinComparisonItems)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: BuyerJourneyTheme.accentBlue(
                      context,
                    ).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: BuyerJourneyTheme.accentBlue(
                        context,
                      ).withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    isArabic
                        ? 'أضف منتجاً واحداً آخر على الأقل من فئة "${group.labelAr}" لبدء المقارنة الكاملة.'
                        : 'Add at least 1 more compatible product from "${group.labelEn}" to compare.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: BuyerJourneyTheme.textPrimary(context),
                    ),
                  ),
                ),
              ),

            // Sticky Product Headers Row (synchronized horizontal scroll)
            Container(
              decoration: BoxDecoration(
                color: BuyerJourneyTheme.surface(context),
                border: Border(
                  top: BorderSide(color: BuyerJourneyTheme.border(context)),
                  bottom: BorderSide(color: BuyerJourneyTheme.border(context)),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: labelColWidth,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isArabic ? 'المنتجات' : 'Products',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: BuyerJourneyTheme.textMuted(context),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isArabic
                                ? 'اسحب أفقياً للمقارنة'
                                : 'Scroll horizontally',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: BuyerJourneyTheme.textMuted(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _headerHorizontalCtrl,
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: items.map((item) {
                          final isLowest =
                              widget.matrix.canHighlightLowestPrice &&
                              widget.matrix.lowestPriceListingId == item.id;
                          return _ProductHeaderColumn(
                            item: item,
                            width: productColWidth,
                            isLowestPrice: isLowest,
                            isArabic: isArabic,
                            onRemove: () => widget.onRemoveItem(item.id),
                            onOpenDetails: () => GoRouter.maybeOf(
                              context,
                            )?.push(RouteNames.listingDetailFor(item.id)),
                          );
                        }).toList(growable: false),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable Attribute Comparison Rows (sticky label column + synced horizontal scroll)
            Expanded(
              child: rows.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          widget.showDifferencesOnly
                              ? (isArabic
                                    ? 'لا توجد اختلافات ظاهرة بين المنتجات المحددة.'
                                    : 'No differences found between selected products.')
                              : (isArabic
                                    ? 'لا توجد مواصفات إضافية مسجلة لهذه المنتجات.'
                                    : 'No additional verified specifications available.'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: BuyerJourneyTheme.textMuted(context),
                          ),
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.only(bottom: 96),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Sticky attribute labels column
                          SizedBox(
                            width: labelColWidth,
                            child: Column(
                              children: rows.map((row) {
                                return _AttributeLabelCell(
                                  row: row,
                                  isArabic: isArabic,
                                );
                              }).toList(growable: false),
                            ),
                          ),
                          // Horizontally scrollable product value columns
                          Expanded(
                            child: SingleChildScrollView(
                              controller: _bodyHorizontalCtrl,
                              scrollDirection: Axis.horizontal,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: rows.map((row) {
                                  return _AttributeValuesRow(
                                    row: row,
                                    columnWidth: productColWidth,
                                  );
                                }).toList(growable: false),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _ProductHeaderColumn extends StatelessWidget {
  final ComparisonCandidate item;
  final double width;
  final bool isLowestPrice;
  final bool isArabic;
  final VoidCallback onRemove;
  final VoidCallback onOpenDetails;

  const _ProductHeaderColumn({
    required this.item,
    required this.width,
    required this.isLowestPrice,
    required this.isArabic,
    required this.onRemove,
    required this.onOpenDetails,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: Key('comparison_col_${item.id}'),
      width: width,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: BorderDirectional(
          start: BorderSide(color: BuyerJourneyTheme.border(context)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              InkWell(
                onTap: onOpenDetails,
                borderRadius: BorderRadius.circular(10),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    height: 82,
                    width: double.infinity,
                    child:
                        item.imageUrl != null && item.imageUrl!.isNotEmpty
                        ? AppNetworkImage(
                            imageUrl: item.imageUrl!,
                            height: 82,
                            variantSize: ImageVariantSize.smallCard,
                            fit: BoxFit.cover,
                            errorWidget: _PlaceholderImage(
                              icon: item.categoryGroup.icon,
                            ),
                          )
                        : _PlaceholderImage(icon: item.categoryGroup.icon),
                  ),
                ),
              ),
              PositionedDirectional(
                top: 4,
                start: 4,
                child: FavoriteHeartButton(
                  listingId: item.id,
                  size: 28,
                  iconSize: 15,
                ),
              ),
              PositionedDirectional(
                top: 4,
                end: 4,
                child: Material(
                  color: Colors.black.withValues(alpha: 0.65),
                  shape: const CircleBorder(),
                  child: InkWell(
                    key: Key('comparison_remove_${item.id}'),
                    onTap: onRemove,
                    customBorder: const CircleBorder(),
                    child: const SizedBox(
                      width: 26,
                      height: 26,
                      child: Icon(
                        Icons.close_rounded,
                        size: 15,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          InkWell(
            onTap: onOpenDetails,
            child: Text(
              item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                height: 1.25,
                color: BuyerJourneyTheme.textPrimary(context),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            formatEgpPrice(item.price, isArabic: isArabic),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: isLowestPrice
                  ? const Color(0xFF22C55E)
                  : BuyerJourneyTheme.priceColor(context),
            ),
          ),
          if (isLowestPrice) ...[
            const SizedBox(height: 3),
            Container(
              key: Key('lowest_price_badge_${item.id}'),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF22C55E).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: const Color(0xFF22C55E).withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                isArabic ? 'أقل سعر' : 'Lowest Price',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF22C55E),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AttributeLabelCell extends StatelessWidget {
  final ComparisonAttributeRow row;
  final bool isArabic;

  const _AttributeLabelCell({required this.row, required this.isArabic});

  @override
  Widget build(BuildContext context) {
    final bg = row.hasDifferences
        ? BuyerJourneyTheme.accentBlue(context).withValues(alpha: 0.08)
        : BuyerJourneyTheme.surface(context);

    return Container(
      height: 54,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      alignment: AlignmentDirectional.centerStart,
      decoration: BoxDecoration(
        color: bg,
        border: Border(
          bottom: BorderSide(color: BuyerJourneyTheme.border(context)),
        ),
      ),
      child: Row(
        children: [
          if (row.hasDifferences) ...[
            Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                color: BuyerJourneyTheme.accentBlue(context),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              row.label(isArabic: isArabic),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: row.hasDifferences
                    ? FontWeight.w700
                    : FontWeight.w600,
                color: BuyerJourneyTheme.textSecondary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttributeValuesRow extends StatelessWidget {
  final ComparisonAttributeRow row;
  final double columnWidth;

  const _AttributeValuesRow({required this.row, required this.columnWidth});

  @override
  Widget build(BuildContext context) {
    final bg = row.hasDifferences
        ? BuyerJourneyTheme.accentBlue(context).withValues(alpha: 0.05)
        : Colors.transparent;

    return Row(
      children: row.values.map((val) {
        final display = (val == null || val.trim().isEmpty) ? '—' : val;
        final isMissing = display == '—';
        return Container(
          width: columnWidth,
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          alignment: AlignmentDirectional.centerStart,
          decoration: BoxDecoration(
            color: bg,
            border: Border(
              bottom: BorderSide(color: BuyerJourneyTheme.border(context)),
              left: BorderSide(color: BuyerJourneyTheme.border(context)),
            ),
          ),
          child: Text(
            display,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isMissing
                  ? FontWeight.w400
                  : (row.hasDifferences ? FontWeight.w700 : FontWeight.w500),
              color: isMissing
                  ? BuyerJourneyTheme.textMuted(context)
                  : BuyerJourneyTheme.textPrimary(context),
            ),
          ),
        );
      }).toList(growable: false),
    );
  }
}

class _PlaceholderImage extends StatelessWidget {
  final IconData icon;
  const _PlaceholderImage({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: BuyerJourneyTheme.surfaceElevated(context),
      child: Center(
        child: Icon(
          icon,
          size: 28,
          color: BuyerJourneyTheme.textMuted(context),
        ),
      ),
    );
  }
}

class _ComparisonEmptyState extends StatelessWidget {
  final bool isArabic;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _ComparisonEmptyState({
    required this.isArabic,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: BuyerJourneyTheme.surface(context),
                shape: BoxShape.circle,
                border: Border.all(color: BuyerJourneyTheme.border(context)),
              ),
              child: Icon(
                Icons.compare_arrows_rounded,
                size: 28,
                color: BuyerJourneyTheme.accentBlue(context),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              isArabic
                  ? 'لا توجد منتجات في المقارنة'
                  : 'No products selected for comparison',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: BuyerJourneyTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isArabic
                  ? 'اختر من ٢ إلى ٤ منتجات متوافقة من نفس الفئة لمقارنة الأسعار والمواصفات جنباً إلى جنب.'
                  : 'Select 2 to 4 compatible products from the same category to compare prices and specs side by side.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: BuyerJourneyTheme.textMuted(context),
              ),
            ),
            if (onAction != null) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.explore_outlined, size: 18),
                label: Text(
                  actionLabel ??
                      (isArabic ? 'تصفح المنتجات' : 'Browse Products'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
