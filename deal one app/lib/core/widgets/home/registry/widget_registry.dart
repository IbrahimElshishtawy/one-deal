import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/widgets/home/models/widget_config_model.dart';

typedef AppWidgetBuilder = Widget Function(
  BuildContext context,
  AppWidgetConfig config,
);

/// Central registry mapping server-configured `widgetType` identifiers
/// to pre-registered, type-safe Flutter widgets.
///
/// Never executes dynamic code; unknown or malformed configs degrade safely.
class DealOneWidgetRegistry {
  DealOneWidgetRegistry._();

  static final Map<String, AppWidgetBuilder> _builders = {
    'promo_banner': _buildPromoBanner,
    'announcement_strip': _buildAnnouncementStrip,
  };

  /// Register or override a known Flutter widget builder by [widgetType].
  static void register(String widgetType, AppWidgetBuilder builder) {
    _builders[widgetType] = builder;
  }

  static bool isRegistered(String widgetType) =>
      _builders.containsKey(widgetType);

  static List<String> get registeredTypes =>
      List.unmodifiable(_builders.keys);

  /// Safely renders [config] if registered and enabled, otherwise returns
  /// [SizedBox.shrink] (graceful degradation without crashing the screen).
  static Widget build(BuildContext context, AppWidgetConfig config) {
    if (!config.enabled) return const SizedBox.shrink();
    final builder = _builders[config.widgetType];
    if (builder == null) {
      return const SizedBox.shrink();
    }
    try {
      return builder(context, config);
    } catch (_) {
      return const SizedBox.shrink();
    }
  }

  static Widget _buildPromoBanner(
    BuildContext context,
    AppWidgetConfig config,
  ) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final title = isArabic
        ? (config.content['titleAr'] ?? config.titleAr).toString()
        : (config.content['titleEn'] ?? config.titleEn).toString();
    final subtitle = isArabic
        ? (config.content['subtitleAr'] ?? '').toString()
        : (config.content['subtitleEn'] ?? '').toString();
    if (title.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }

  static Widget _buildAnnouncementStrip(
    BuildContext context,
    AppWidgetConfig config,
  ) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final text = isArabic
        ? (config.content['textAr'] ?? config.titleAr).toString()
        : (config.content['textEn'] ?? config.titleEn).toString();
    if (text.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onPrimaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
