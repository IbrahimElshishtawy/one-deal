import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';

/// Grouped settings card following the Deal One dark/light design system.
class SettingsSectionCard extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final List<Widget> children;

  const SettingsSectionCard({
    super.key,
    this.title,
    this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null) ...[
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: 4,
              bottom: AppSpacing.xs,
            ),
            child: Text(
              title!,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
          ),
        ],
        if (subtitle != null) ...[
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: 4,
              bottom: AppSpacing.sm,
            ),
            child: Text(
              subtitle!,
              style: TextStyle(
                fontSize: 12,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
          ),
        ],
        Container(
          decoration: BoxDecoration(
            color: DealOneTokens.cardSurfaceOf(context),
            borderRadius: AppRadii.lg,
            border: Border.all(color: DealOneTokens.cardBorderOf(context)),
            boxShadow: DealOneTokens.softShadow(context),
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: _intersperseDividers(context, children),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _intersperseDividers(BuildContext context, List<Widget> items) {
    if (items.length <= 1) return items;
    final out = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      out.add(items[i]);
      if (i < items.length - 1) {
        out.add(
          Divider(
            height: 1,
            thickness: 1,
            indent: 60,
            color: DealOneTokens.cardBorderOf(context),
          ),
        );
      }
    }
    return out;
  }
}
