import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/widgets/home/models/widget_config_model.dart';
import 'package:market_space/core/widgets/home/registry/widget_registry.dart';
import 'package:market_space/core/widgets/navigation/state/widget_config_providers.dart';

/// Renders all enabled, visibility-matched registered widgets for [sectionId]
/// in their Admin-configured order. Degrades gracefully when offline or empty.
class SectionWidgetRenderer extends ConsumerWidget {
  final String sectionId;
  final bool isSellerMode;
  final bool isApprovedSeller;

  const SectionWidgetRenderer({
    super.key,
    required this.sectionId,
    this.isSellerMode = false,
    this.isApprovedSeller = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final widgets = ref.watch(sectionWidgetsProvider(sectionId));
    final visible = widgets
        .where(
          (w) =>
              w.enabled &&
              DealOneWidgetRegistry.isRegistered(w.widgetType) &&
              w.visibilityRules.isVisibleFor(
                isSellerMode: isSellerMode,
                isApprovedSeller: isApprovedSeller,
              ),
        )
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));

    if (visible.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final AppWidgetConfig cfg in visible)
          KeyedSubtree(
            key: ValueKey('section_widget_${cfg.sectionId}_${cfg.id}'),
            child: DealOneWidgetRegistry.build(context, cfg),
          ),
      ],
    );
  }
}
