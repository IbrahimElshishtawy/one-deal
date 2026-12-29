import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/universal_listing/domain/entities/universal_listing_details.dart';
import 'package:market_space/features/universal_listing/presentation/widgets/ule_dynamic_attribute_renderer.dart';

/// Reads formatted attribute values from `UniversalListingDetails.dynamicAttributes`
/// strictly from the keys provided by Backend for the current section.
class UleSectionAttributeLookup {
  final Map<String, UleDynamicAttributeItem> _byKey;

  UleSectionAttributeLookup._(this._byKey);

  factory UleSectionAttributeLookup.from(UniversalListingDetails details) {
    final map = <String, UleDynamicAttributeItem>{};
    for (final group in details.dynamicAttributes.groups) {
      for (final item in group.items) {
        map[item.key.toLowerCase()] = item;
      }
    }
    for (final item in details.dynamicAttributes.ungrouped) {
      map[item.key.toLowerCase()] = item;
    }
    return UleSectionAttributeLookup._(map);
  }

  String? formatted(List<String> candidateKeys, {bool isArabic = true}) {
    for (final key in candidateKeys) {
      final item = _byKey[key.toLowerCase()];
      if (item != null) {
        final f = UleAttributeValueFormatter.format(item, isArabic: isArabic);
        if (f != null && f.isNotEmpty) return f;
      }
    }
    return null;
  }

  List<String> stringList(List<String> candidateKeys) {
    for (final key in candidateKeys) {
      final item = _byKey[key.toLowerCase()];
      if (item != null && item.value is List) {
        return (item.value as List)
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
    }
    return const [];
  }
}

class UleSectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const UleSectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class UleSpecPillGrid extends StatelessWidget {
  final List<({String label, String value, IconData icon})> specs;

  const UleSpecPillGrid({super.key, required this.specs});

  @override
  Widget build(BuildContext context) {
    if (specs.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final s in specs)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(s.icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      s.label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      s.value,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
