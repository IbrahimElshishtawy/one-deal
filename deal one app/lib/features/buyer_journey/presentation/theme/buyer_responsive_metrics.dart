import 'package:material_ui/material_ui.dart';

/// Responsive layout breakpoints and sizing rules for the Buyer Journey Center.
///
/// Adapts spacing, card geometry, grid columns, and typography cleanly across
/// 320px, 360px, 375px, 390px, 412px, 430px portrait phones, landscape phones,
/// and tablet/desktop widths without hardcoded overflow-prone dimensions.
@immutable
class BuyerResponsiveMetrics {
  final double width;
  final double height;
  final bool isLandscape;
  final bool isExtraCompact; // <= 340dp (320px phones)
  final bool isCompact; // <= 375dp (360-375px phones)
  final bool isWide; // >= 680dp (tablet / landscape)
  final double textScale;
  final double bottomSafePadding;

  const BuyerResponsiveMetrics._({
    required this.width,
    required this.height,
    required this.isLandscape,
    required this.isExtraCompact,
    required this.isCompact,
    required this.isWide,
    required this.textScale,
    required this.bottomSafePadding,
  });

  factory BuyerResponsiveMetrics.fromConstraints(
    BuildContext context,
    BoxConstraints constraints,
  ) {
    final media = MediaQuery.sizeOf(context);
    final w = constraints.maxWidth.isFinite ? constraints.maxWidth : media.width;
    final h = media.height;
    final scale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.6);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return BuyerResponsiveMetrics._(
      width: w,
      height: h,
      isLandscape: media.width > media.height,
      isExtraCompact: w <= 340,
      isCompact: w <= 375,
      isWide: w >= 680,
      textScale: scale,
      bottomSafePadding: bottomInset,
    );
  }

  factory BuyerResponsiveMetrics.of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final scale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.6);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return BuyerResponsiveMetrics._(
      width: size.width,
      height: size.height,
      isLandscape: size.width > size.height,
      isExtraCompact: size.width <= 340,
      isCompact: size.width <= 375,
      isWide: size.width >= 680,
      textScale: scale,
      bottomSafePadding: bottomInset,
    );
  }

  /// Outer page horizontal padding.
  double get pageHorizontalPadding => isExtraCompact ? 10 : (isCompact ? 12 : 14);

  /// Compact internal card padding.
  double get cardPadding => isExtraCompact ? 9 : (isCompact ? 10 : 12);

  /// Vertical gap between stacked cards.
  double get cardGap => isExtraCompact ? 8 : 10;

  /// Number of columns for KPI summary grid.
  int get kpiColumns => isWide ? 4 : 2;

  /// Responsive KPI tile height accounting for Arabic typography and text scaling
  /// so the 4 statistics cards never overflow on bottom across 320dp–1024dp screens.
  double get kpiTileHeight {
    final base = isExtraCompact ? 88.0 : (isCompact ? 92.0 : 96.0);
    return base + (textScale - 1.0) * 34.0;
  }

  /// Scrollable bottom padding that clears the floating bottom navigation bar + OS safe area.
  double get bottomNavScrollPadding => 124.0 + bottomSafePadding;

  /// Saved listings grid columns (single-column on phones for crisp readability).
  int get savedListingColumns => width >= 760 ? 2 : 1;

  /// Square thumbnail side length for compact horizontal saved listing cards.
  double get thumbnailSize => isExtraCompact ? 56 : (isCompact ? 62 : 68);

  /// Adaptive comparison column width calculated from available screen width.
  double get comparisonColumnWidth {
    if (isWide) return (width * 0.36).clamp(240.0, 310.0);
    if (isExtraCompact) return (width * 0.78).clamp(216.0, 250.0);
    return (width * 0.70).clamp(228.0, 286.0);
  }

  /// Adaptive collection preview card width on overview strip.
  double get overviewCollectionWidth =>
      isExtraCompact ? 156 : (isCompact ? 168 : 182);

  /// Whether segmented tabs should show icons alongside labels.
  bool get showTabIcons => !isExtraCompact;

  /// Compact font sizes that stay readable across all phone widths.
  double get titleSize => isExtraCompact ? 13.0 : 13.5;
  double get priceSize => isExtraCompact ? 13.5 : 14.5;
  double get metaSize => isExtraCompact ? 11.0 : 11.5;
  double get chipFontSize => isExtraCompact ? 10.5 : 11.5;
}
