import 'package:flutter/material.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/navigation/drawer/models/drawer_item_config.dart';
import 'package:market_space/core/navigation/drawer/widgets/drawer_section_widget.dart';

/// Displays the 6 Deal One categories + Main Hub switcher inside the Drawer,
/// highlighting the currently active section.
class CategorySwitcherWidget extends StatelessWidget {
  final String activeCategorySlug;
  final List<DrawerCategoryEntry> categories;
  final bool isArabic;
  final ValueChanged<DrawerCategoryEntry> onCategorySelected;
  final VoidCallback onMainHubSelected;

  const CategorySwitcherWidget({
    super.key,
    required this.activeCategorySlug,
    required this.categories,
    required this.isArabic,
    required this.onCategorySelected,
    required this.onMainHubSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor =
        isDark ? const Color(0xFF93C5FD) : DealOneTokens.navy;
    final activeTileBg = isDark
        ? const Color(0xFF60A5FA).withValues(alpha: 0.16)
        : DealOneTokens.navy.withValues(alpha: 0.08);

    return DrawerSectionWidget(
      key: const Key('drawer_category_switcher_section'),
      title: isArabic ? 'الأقسام' : 'Categories',
      icon: Icons.grid_view_rounded,
      children: [
        ...categories.map((entry) {
          final isCurrent = entry.slug == activeCategorySlug;
          return ListTile(
            key: Key('drawer_category_${entry.slug}'),
            dense: true,
            selected: isCurrent,
            selectedTileColor: activeTileBg,
            leading: Icon(
              entry.icon,
              size: 20,
              color: isCurrent
                  ? activeColor
                  : DealOneTokens.textSecondaryOf(context),
            ),
            title: Text(
              entry.localizedLabel(isArabic),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                color: isCurrent
                    ? activeColor
                    : DealOneTokens.textPrimaryOf(context),
              ),
            ),
            trailing: isCurrent
                ? Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: activeColor,
                  )
                : null,
            onTap: () => onCategorySelected(entry),
          );
        }),
        ListTile(
          key: const Key('drawer_switch_main_hub'),
          dense: true,
          leading: Icon(
            Icons.home_outlined,
            size: 20,
            color: DealOneTokens.textSecondaryOf(context),
          ),
          title: Text(
            isArabic ? 'الصفحة الرئيسية العامة' : 'Main Hub',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: DealOneTokens.textPrimaryOf(context),
            ),
          ),
          onTap: onMainHubSelected,
        ),
      ],
    );
  }
}
