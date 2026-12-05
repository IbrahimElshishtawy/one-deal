import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/navigation/drawer/config/category_drawer_registry.dart';
import 'package:market_space/core/navigation/drawer/models/drawer_item_config.dart';
import 'package:market_space/core/navigation/drawer/widgets/drawer_section_widget.dart';

/// Displays the 6 Deal One categories + Main Hub switcher inside the Drawer,
/// highlighting the currently active section with smooth, Reduce-Motion-aware
/// transitions.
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
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final animDuration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 220);
    final activeColor = isDark ? const Color(0xFF93C5FD) : DealOneTokens.navy;
    final activeTileBg = isDark
        ? const Color(0xFF60A5FA).withValues(alpha: 0.16)
        : DealOneTokens.navy.withValues(alpha: 0.08);
    final isMainHubActive =
        activeCategorySlug == CategoryDrawerRegistry.mainHubSlug;

    return DrawerSectionWidget(
      key: const Key('drawer_category_switcher_section'),
      title: isArabic ? 'الأقسام' : 'Categories',
      icon: Icons.grid_view_rounded,
      children: [
        ...categories.map((entry) {
          final isCurrent = entry.slug == activeCategorySlug;
          return AnimatedContainer(
            duration: animDuration,
            curve: Curves.easeOutCubic,
            color: isCurrent ? activeTileBg : Colors.transparent,
            child: Material(
              type: MaterialType.transparency,
              child: ListTile(
                key: Key('drawer_category_${entry.slug}'),
                dense: true,
                selected: isCurrent,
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
                trailing: AnimatedSwitcher(
                  duration: animDuration,
                  child: isCurrent
                      ? Icon(
                          Icons.check_circle_rounded,
                          key: const ValueKey<bool>(true),
                          size: 18,
                          color: activeColor,
                        )
                      : const SizedBox.shrink(key: ValueKey<bool>(false)),
                ),
                onTap: () => onCategorySelected(entry),
              ),
            ),
          );
        }),
        AnimatedContainer(
          duration: animDuration,
          curve: Curves.easeOutCubic,
          color: isMainHubActive ? activeTileBg : Colors.transparent,
          child: Material(
            type: MaterialType.transparency,
            child: ListTile(
              key: const Key('drawer_switch_main_hub'),
              dense: true,
              selected: isMainHubActive,
              leading: Icon(
                isMainHubActive ? Icons.home_rounded : Icons.home_outlined,
                size: 20,
                color: isMainHubActive
                    ? activeColor
                    : DealOneTokens.textSecondaryOf(context),
              ),
              title: Text(
                isArabic ? 'الصفحة الرئيسية العامة' : 'Main Hub',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: isMainHubActive
                      ? FontWeight.w700
                      : FontWeight.w600,
                  color: isMainHubActive
                      ? activeColor
                      : DealOneTokens.textPrimaryOf(context),
                ),
              ),
              trailing: isMainHubActive
                  ? Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: activeColor,
                    )
                  : null,
              onTap: onMainHubSelected,
            ),
          ),
        ),
      ],
    );
  }
}
