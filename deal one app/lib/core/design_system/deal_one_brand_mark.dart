import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/constants/app_constants.dart';

/// Renders the exact Deal One handshake brand mark WITHOUT the "DEAL ONE" text.
///
/// Uses [AppConstants.logoMarkAssetPath] (cropped directly from the original
/// `assets/image/logo.png` emblem) for compact icon slots such as the buyer's
/// Favorites bottom navigation tab.
class DealOneBrandMark extends StatelessWidget {
  final double size;
  final bool isActive;
  final Color? fallbackColor;

  const DealOneBrandMark({
    super.key,
    this.size = 24,
    this.isActive = false,
    this.fallbackColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const Key('deal_one_brand_mark_icon'),
      width: size,
      height: size,
      child: Image.asset(
        AppConstants.logoMarkAssetPath,
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        semanticLabel: 'المفضلة',
        errorBuilder: (context, error, stackTrace) {
          return Icon(
            isActive ? Icons.handshake_rounded : Icons.handshake_outlined,
            size: size * 0.88,
            color: fallbackColor ?? Theme.of(context).colorScheme.primary,
          );
        },
      ),
    );
  }
}
