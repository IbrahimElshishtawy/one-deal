import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/widgets/home/models/widget_config_model.dart';
import 'package:market_space/core/widgets/navigation/models/remote_section_nav_config.dart';

/// Combined remote Navigation & Widget configuration snapshot with
/// guaranteed offline fallback (empty maps -> local defaults).
class RemoteNavigationAndWidgetsSnapshot {
  final int version;
  final Map<String, RemoteSectionNavConfig> sectionNavigations;
  final List<AppWidgetConfig> sectionWidgets;

  const RemoteNavigationAndWidgetsSnapshot({
    this.version = 0,
    this.sectionNavigations = const {},
    this.sectionWidgets = const [],
  });

  static const empty = RemoteNavigationAndWidgetsSnapshot();

  factory RemoteNavigationAndWidgetsSnapshot.fromAppConfigPayload(
    Map<String, dynamic> payload,
  ) {
    final navMap = <String, RemoteSectionNavConfig>{};
    final rawNavs = payload['sectionNavigations'];
    if (rawNavs is Map<String, dynamic>) {
      rawNavs.forEach((sectionId, value) {
        if (value is Map<String, dynamic>) {
          navMap[sectionId] = RemoteSectionNavConfig.fromJson(sectionId, value);
        }
      });
    }
    // Also support existing AppConfigSnapshot format: navigation.sectionNavs
    final navigationBlock = payload['navigation'];
    if (navigationBlock is Map<String, dynamic>) {
      final sectionNavs = navigationBlock['sectionNavs'];
      if (sectionNavs is Map<String, dynamic>) {
        sectionNavs.forEach((sectionId, items) {
          if (items is List && !navMap.containsKey(sectionId)) {
            navMap[sectionId] = RemoteSectionNavConfig.fromJson(sectionId, {
              'version': payload['version'] ?? 1,
              'items': items,
            });
          }
        });
      }
    }

    final widgets = <AppWidgetConfig>[];
    final rawWidgets = payload['sectionWidgets'];
    if (rawWidgets is List) {
      for (final entry in rawWidgets) {
        if (entry is Map<String, dynamic>) {
          final parsed = AppWidgetConfig.fromJson(entry);
          if (parsed.id.isNotEmpty && parsed.widgetType.isNotEmpty) {
            widgets.add(parsed);
          }
        }
      }
    }

    return RemoteNavigationAndWidgetsSnapshot(
      version: (payload['version'] as num?)?.toInt() ?? 0,
      sectionNavigations: navMap,
      sectionWidgets: widgets,
    );
  }
}

/// Fetches active Navigation & Widget configuration from `/app-config`.
/// Never blocks app startup and degrades cleanly to local defaults offline.
final remoteNavAndWidgetsProvider =
    FutureProvider<RemoteNavigationAndWidgetsSnapshot>((ref) async {
      try {
        final apiClient = ref.read(apiClientProvider);
        final response = await apiClient.get<dynamic>('/app-config');
        final raw = response.data;
        final payload = raw is Map<String, dynamic>
            ? (raw['data'] is Map<String, dynamic>
                  ? raw['data'] as Map<String, dynamic>
                  : raw)
            : null;
        if (payload != null) {
          return RemoteNavigationAndWidgetsSnapshot.fromAppConfigPayload(
            payload,
          );
        }
      } catch (_) {
        // Offline / network error: degrade gracefully to local defaults.
      }
      return RemoteNavigationAndWidgetsSnapshot.empty;
    });

/// Active registered widgets for a specific [sectionId] (or 'all' shared widgets).
final sectionWidgetsProvider =
    Provider.family<List<AppWidgetConfig>, String>((ref, sectionId) {
      final snapshot =
          ref.watch(remoteNavAndWidgetsProvider).valueOrNull ??
          RemoteNavigationAndWidgetsSnapshot.empty;
      return snapshot.sectionWidgets
          .where((w) => w.sectionId == sectionId || w.sectionId == 'all')
          .toList(growable: false);
    });

/// Active remote navigation config for [sectionId], or null when using local defaults.
final remoteSectionNavProvider =
    Provider.family<RemoteSectionNavConfig?, String>((ref, sectionId) {
      final snapshot =
          ref.watch(remoteNavAndWidgetsProvider).valueOrNull ??
          RemoteNavigationAndWidgetsSnapshot.empty;
      return snapshot.sectionNavigations[sectionId];
    });
