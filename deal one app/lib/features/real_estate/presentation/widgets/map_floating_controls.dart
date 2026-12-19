import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';

/// Floating vertical map controls (My Location, Recenter).
class MapFloatingControls extends StatelessWidget {
  final VoidCallback onMyLocationTap;
  final VoidCallback onRecenterTap;

  const MapFloatingControls({
    super.key,
    required this.onMyLocationTap,
    required this.onRecenterTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _MapControlButton(
          icon: Icons.my_location_rounded,
          onTap: onMyLocationTap,
        ),
        const SizedBox(height: AppSpacing.sm),
        _MapControlButton(
          icon: Icons.center_focus_strong_outlined,
          onTap: onRecenterTap,
        ),
      ],
    );
  }
}

class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MapControlButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DealOneTokens.cardSurfaceOf(context),
      borderRadius: AppRadii.md,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.md,
        child: Container(
          width: 42,
          height: 42,
          decoration: DealOneTokens.cardDecoration(
            context,
            borderRadius: AppRadii.md,
          ),
          child: Icon(
            icon,
            size: 20,
            color: DealOneTokens.textPrimaryOf(context),
          ),
        ),
      ),
    );
  }
}
