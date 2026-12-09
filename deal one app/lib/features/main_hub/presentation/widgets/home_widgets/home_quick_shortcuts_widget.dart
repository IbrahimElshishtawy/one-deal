import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/main_hub/domain/entities/home_cms_config.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Independent, Admin-configurable Quick Shortcuts widget for the Home Screen.
/// Supports both horizontal strip and responsive grid layouts, custom sizes,
/// icon or uploaded image, custom colors, and dynamic navigation destinations.
class HomeQuickShortcutsWidget extends StatelessWidget {
  final HomeWidgetConfigModel config;
  final List<HomeShortcutModel> shortcuts;
  final bool isArabic;
  final ValueChanged<HomeShortcutModel> onShortcutTap;

  const HomeQuickShortcutsWidget({
    super.key,
    required this.config,
    required this.shortcuts,
    required this.isArabic,
    required this.onShortcutTap,
  });

  static IconData resolveIcon(String name) {
    switch (name) {
      case 'home_work':
        return Icons.home_work_rounded;
      case 'directions_car':
        return Icons.directions_car_rounded;
      case 'handyman':
        return Icons.handyman_rounded;
      case 'construction':
        return Icons.construction_rounded;
      case 'chair':
        return Icons.chair_rounded;
      case 'checkroom':
        return Icons.checkroom_rounded;
      case 'favorite':
        return Icons.favorite_rounded;
      case 'storefront':
        return Icons.storefront_rounded;
      case 'history':
        return Icons.history_rounded;
      case 'search':
        return Icons.search_rounded;
      case 'local_offer':
        return Icons.local_offer_rounded;
      case 'verified':
        return Icons.verified_rounded;
      default:
        return Icons.grid_view_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibleShortcuts = shortcuts.take(config.itemLimit).toList();
    if (visibleShortcuts.isEmpty) return const SizedBox.shrink();

    final hPad = context.horizontalScreenPadding;
    final isGrid = config.layout == 'grid';
    final columns = (config.settings['columns'] as num?)?.toInt() ?? 4;

    return Column(
      key: const Key('home_quick_shortcuts_widget'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DealOneSectionHeader(
          title: config.title(isArabic: isArabic),
        ),
        if (isGrid)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns.clamp(2, 4),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.92,
              ),
              itemCount: visibleShortcuts.length,
              itemBuilder: (context, index) => _ShortcutTile(
                shortcut: visibleShortcuts[index],
                isArabic: isArabic,
                onTap: () => onShortcutTap(visibleShortcuts[index]),
              ),
            ),
          )
        else
          SizedBox(
            height: 108,
            child: ListView.separated(
              padding: EdgeInsets.symmetric(horizontal: hPad),
              scrollDirection: Axis.horizontal,
              itemCount: visibleShortcuts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final sc = visibleShortcuts[index];
                final width = sc.size == 'large'
                    ? 124.0
                    : sc.size == 'small'
                        ? 82.0
                        : 98.0;
                return SizedBox(
                  width: width,
                  child: _ShortcutTile(
                    shortcut: sc,
                    isArabic: isArabic,
                    onTap: () => onShortcutTap(sc),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  final HomeShortcutModel shortcut;
  final bool isArabic;
  final VoidCallback onTap;

  const _ShortcutTile({
    required this.shortcut,
    required this.isArabic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = shortcut.resolvedBgColor;
    final fg = shortcut.resolvedTextColor;
    final hasImage =
        shortcut.imageUrl != null && shortcut.imageUrl!.trim().isNotEmpty;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('home_shortcut_${shortcut.id}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: hasImage
                    ? AppNetworkImage(
                        imageUrl: shortcut.imageUrl!,
                        fit: BoxFit.cover,
                      )
                    : Icon(
                        HomeQuickShortcutsWidget.resolveIcon(shortcut.iconName),
                        color: fg,
                        size: 22,
                      ),
              ),
              const SizedBox(height: 8),
              Text(
                shortcut.title(isArabic: isArabic),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
