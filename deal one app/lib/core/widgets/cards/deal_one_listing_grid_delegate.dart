import 'package:material_ui/material_ui.dart';

/// Shared responsive 2-column grid delegate for [DealOneListingCard].
///
/// Scales `mainAxisExtent` safely with [MediaQuery.textScalerOf] so cards never
/// suffer from `RenderFlex overflow` on 360dp devices or large system fonts.
SliverGridDelegateWithFixedCrossAxisCount dealOneListingGridDelegate(
  BuildContext context, {
  int crossAxisCount = 2,
  double crossAxisSpacing = 12,
  double mainAxisSpacing = 12,
  double baseMainAxisExtent = 292,
}) {
  final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.6);
  final extraHeight = (textScale - 1.0) * 76.0;

  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: crossAxisCount,
    crossAxisSpacing: crossAxisSpacing,
    mainAxisSpacing: mainAxisSpacing,
    mainAxisExtent: baseMainAxisExtent + extraHeight,
  );
}
