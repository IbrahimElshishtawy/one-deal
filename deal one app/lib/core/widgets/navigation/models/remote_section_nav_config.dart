import 'package:material_ui/material_ui.dart';

/// Remote-configured navigation item for a specific Deal One section.
@immutable
class RemoteSectionNavItem {
  final String id;
  final String labelAr;
  final String labelEn;
  final String iconName;
  final String route;
  final int order;
  final bool enabled;
  final String visibility; // 'all' | 'buyer' | 'seller'

  const RemoteSectionNavItem({
    required this.id,
    required this.labelAr,
    required this.labelEn,
    required this.iconName,
    required this.route,
    this.order = 0,
    this.enabled = true,
    this.visibility = 'all',
  });

  factory RemoteSectionNavItem.fromJson(Map<String, dynamic> json) {
    return RemoteSectionNavItem(
      id: (json['id'] ?? '').toString(),
      labelAr: (json['labelAr'] ?? '').toString(),
      labelEn: (json['labelEn'] ?? '').toString(),
      iconName: (json['iconName'] ?? 'home').toString(),
      route: (json['route'] ?? '/').toString(),
      order: (json['order'] as num?)?.toInt() ?? 0,
      enabled: json['enabled'] != false,
      visibility: (json['visibility'] ?? 'all').toString().toLowerCase(),
    );
  }

  /// Safe, static icon lookup (no dynamic code execution).
  IconData resolveIcon({bool active = false}) {
    return switch (iconName.toLowerCase()) {
      'home' || 'dashboard' =>
        active ? Icons.home_rounded : Icons.home_outlined,
      'categories' || 'grid' =>
        active ? Icons.grid_view_rounded : Icons.grid_view_outlined,
      'map' => active ? Icons.map_rounded : Icons.map_outlined,
      'cart' || 'bag' =>
        active ? Icons.shopping_bag_rounded : Icons.shopping_bag_outlined,
      'store' || 'listings' || 'products' =>
        active ? Icons.storefront_rounded : Icons.storefront_outlined,
      'orders' => active ? Icons.assignment_rounded : Icons.assignment_outlined,
      'chat' => active ? Icons.chat_bubble_rounded : Icons.chat_bubble_outline,
      'add' => Icons.add_rounded,
      'favorite' => active ? Icons.favorite_rounded : Icons.favorite_outline,
      _ => active ? Icons.circle : Icons.circle_outlined,
    };
  }
}

/// Per-section navigation configuration published from Admin Dashboard.
@immutable
class RemoteSectionNavConfig {
  final String sectionId;
  final int version;
  final List<RemoteSectionNavItem> items;

  const RemoteSectionNavConfig({
    required this.sectionId,
    this.version = 1,
    this.items = const [],
  });

  factory RemoteSectionNavConfig.fromJson(
    String sectionId,
    Map<String, dynamic> json,
  ) {
    final rawItems = (json['items'] as List<dynamic>?) ?? const [];
    final items = rawItems
        .whereType<Map<String, dynamic>>()
        .map(RemoteSectionNavItem.fromJson)
        .where((i) => i.id.isNotEmpty && i.route.startsWith('/'))
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));

    return RemoteSectionNavConfig(
      sectionId: sectionId,
      version: (json['version'] as num?)?.toInt() ?? 1,
      items: items,
    );
  }
}
