import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/universal_listing/domain/entities/ule_attribute_data_type.dart';
import 'package:market_space/features/universal_listing/domain/entities/universal_listing_details.dart';

/// Pure, safe formatter for all 15 Backend `UleAttributeDataType` values.
/// Never executes or renders HTML/scripts; hides empty/invalid values.
class UleAttributeValueFormatter {
  const UleAttributeValueFormatter._();

  static final RegExp _htmlTagRegex = RegExp(r'<[^>]*>', multiLine: true);

  static String _sanitizeText(String input) {
    return input.replaceAll(_htmlTagRegex, '').trim();
  }

  static String? format(
    UleDynamicAttributeItem item, {
    bool isArabic = true,
  }) {
    final val = item.value;
    if (val == null) return null;

    switch (item.dataType) {
      case UleAttributeDataType.text:
      case UleAttributeDataType.longText:
      case UleAttributeDataType.singleSelect:
        final s = _sanitizeText(val.toString());
        return s.isEmpty ? null : s;

      case UleAttributeDataType.number:
        if (val is num) {
          final suffix = item.unit != null ? ' ${item.unit}' : '';
          return '${val.toInt()}$suffix';
        }
        final parsed = num.tryParse(val.toString());
        if (parsed == null) return null;
        final suffix = item.unit != null ? ' ${item.unit}' : '';
        return '${parsed.toInt()}$suffix';

      case UleAttributeDataType.decimal:
        final parsed = val is num ? val.toDouble() : double.tryParse(val.toString());
        if (parsed == null) return null;
        final formatted = parsed.toStringAsFixed(parsed.truncateToDouble() == parsed ? 0 : 2);
        final suffix = item.unit != null ? ' ${item.unit}' : '';
        return '$formatted$suffix';

      case UleAttributeDataType.boolean:
        if (val is! bool) return null;
        if (isArabic) return val ? 'نعم' : 'لا';
        return val ? 'Yes' : 'No';

      case UleAttributeDataType.multiSelect:
        if (val is! List) return null;
        final cleaned = val
            .map((e) => _sanitizeText(e.toString()))
            .where((e) => e.isNotEmpty)
            .toList();
        return cleaned.isEmpty ? null : cleaned.join(' • ');

      case UleAttributeDataType.date:
        final dt = DateTime.tryParse(val.toString());
        if (dt == null) return null;
        return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

      case UleAttributeDataType.dateRange:
        if (val is! Map) return null;
        final start = DateTime.tryParse((val['start'] ?? '').toString());
        final end = DateTime.tryParse((val['end'] ?? '').toString());
        if (start == null || end == null) return null;
        String fmt(DateTime d) =>
            '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
        return '${fmt(start)} → ${fmt(end)}';

      case UleAttributeDataType.measurement:
        if (val is! Map) return null;
        final numVal = val['value'];
        final unit = _sanitizeText((val['unit'] ?? item.unit ?? '').toString());
        if (numVal == null) return null;
        return '$numVal${unit.isNotEmpty ? ' $unit' : ''}';

      case UleAttributeDataType.dimensions:
        if (val is! Map) return null;
        final w = val['width'];
        final h = val['height'];
        final d = val['depth'];
        final unit = _sanitizeText((val['unit'] ?? item.unit ?? '').toString());
        if (w == null || h == null) return null;
        final dims = d != null ? '$w × $h × $d' : '$w × $h';
        return '$dims${unit.isNotEmpty ? ' $unit' : ''}';

      case UleAttributeDataType.location:
        if (val is! Map) return null;
        final addr = _sanitizeText((val['address'] ?? '').toString());
        if (addr.isNotEmpty) return addr;
        final lat = val['lat'];
        final lng = val['lng'];
        if (lat is num && lng is num) {
          return '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';
        }
        return null;

      case UleAttributeDataType.file:
      case UleAttributeDataType.image:
        final url = val is Map ? (val['url'] ?? '').toString() : val.toString();
        final uri = Uri.tryParse(url.trim());
        if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
          return null;
        }
        return item.dataType == UleAttributeDataType.image
            ? (isArabic ? 'عرض الصورة المرفقة' : 'View attached image')
            : (isArabic ? 'ملف مرفق' : 'Attached file');

      case UleAttributeDataType.url:
        final uri = Uri.tryParse(val.toString().trim());
        if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
          return null;
        }
        return uri.host;
    }
  }
}

class UleDynamicAttributesSection extends StatelessWidget {
  final UleDynamicAttributes attributes;

  const UleDynamicAttributesSection({
    super.key,
    required this.attributes,
  });

  @override
  Widget build(BuildContext context) {
    if (attributes.isEmpty) return const SizedBox.shrink();
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in attributes.groups)
          _AttributeGroupCard(
            title: isArabic ? group.nameAr : group.nameEn,
            items: group.items,
            isArabic: isArabic,
            theme: theme,
          ),
        if (attributes.ungrouped.isNotEmpty)
          _AttributeGroupCard(
            title: isArabic ? 'المواصفات والخصائص' : 'Specifications',
            items: attributes.ungrouped,
            isArabic: isArabic,
            theme: theme,
          ),
      ],
    );
  }
}

class _AttributeGroupCard extends StatelessWidget {
  final String title;
  final List<UleDynamicAttributeItem> items;
  final bool isArabic;
  final ThemeData theme;

  const _AttributeGroupCard({
    required this.title,
    required this.items,
    required this.isArabic,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final visibleRows = <MapEntry<String, String>>[];
    for (final item in items) {
      final formatted = UleAttributeValueFormatter.format(item, isArabic: isArabic);
      if (formatted != null && formatted.isNotEmpty) {
        final label = isArabic
            ? (item.labelAr.isNotEmpty ? item.labelAr : item.key)
            : (item.labelEn.isNotEmpty ? item.labelEn : item.key);
        visibleRows.add(MapEntry(label, formatted));
      }
    }

    if (visibleRows.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < visibleRows.length; i++) ...[
            if (i > 0)
              Divider(
                height: 16,
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.25),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    visibleRows[i].key,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: Text(
                    visibleRows[i].value,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
