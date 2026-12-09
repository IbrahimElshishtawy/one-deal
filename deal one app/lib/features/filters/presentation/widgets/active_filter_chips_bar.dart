import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/filters/domain/models/filter_models.dart';
import 'package:market_space/features/search/data/dto/search_dto.dart';

class ActiveFilterChipsBar extends StatelessWidget {
  final SearchQueryDto query;
  final PublishedFilterConfigModel? config;
  final void Function(SearchQueryDto updated) onChanged;
  final VoidCallback onClearAll;

  const ActiveFilterChipsBar({
    super.key,
    required this.query,
    required this.config,
    required this.onChanged,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final chips = <Widget>[];

    if (query.minPrice != null || query.maxPrice != null) {
      final label = isArabic
          ? 'السعر: ${query.minPrice?.toStringAsFixed(0) ?? '0'} - ${query.maxPrice?.toStringAsFixed(0) ?? '∞'}'
          : 'Price: ${query.minPrice?.toStringAsFixed(0) ?? '0'} - ${query.maxPrice?.toStringAsFixed(0) ?? '∞'}';
      chips.add(
        InputChip(
          label: Text(label),
          onDeleted: () => onChanged(
            query.copyWith(clearMinPrice: true, clearMaxPrice: true, page: 1),
          ),
        ),
      );
    }

    if (query.listingKind != null && query.listingKind!.isNotEmpty) {
      chips.add(
        InputChip(
          label: Text(query.listingKind!),
          onDeleted: () => onChanged(query.copyWith(clearListingKind: true, page: 1)),
        ),
      );
    }

    if (query.condition != null && query.condition!.isNotEmpty) {
      chips.add(
        InputChip(
          label: Text(query.condition!),
          onDeleted: () => onChanged(query.copyWith(clearCondition: true, page: 1)),
        ),
      );
    }

    if (query.verifiedSeller == true) {
      chips.add(
        InputChip(
          label: Text(isArabic ? 'بائع موثق' : 'Verified Seller'),
          onDeleted: () => onChanged(query.copyWith(clearVerifiedSeller: true, page: 1)),
        ),
      );
    }

    if (query.featured == true) {
      chips.add(
        InputChip(
          label: Text(isArabic ? 'مميز' : 'Featured'),
          onDeleted: () => onChanged(query.copyWith(clearFeatured: true, page: 1)),
        ),
      );
    }

    if (query.hasImages == true) {
      chips.add(
        InputChip(
          label: Text(isArabic ? 'بصور' : 'With Images'),
          onDeleted: () => onChanged(query.copyWith(clearHasImages: true, page: 1)),
        ),
      );
    }

    if (query.hasVideo == true) {
      chips.add(
        InputChip(
          label: Text(isArabic ? 'بفيديو' : 'With Video'),
          onDeleted: () => onChanged(query.copyWith(clearHasVideo: true, page: 1)),
        ),
      );
    }

    final defByKey = <String, FilterDefinitionModel>{
      for (final d in (config?.definitions ?? const <FilterDefinitionModel>[]))
        d.key: d,
    };

    for (final entry in query.dynamicFilters.entries) {
      final def = defByKey[entry.key];
      final title = def?.label(isArabic) ?? entry.key;
      final val = entry.value;
      String displayVal;
      if (val is Map) {
        displayVal = '${val['min'] ?? ''} - ${val['max'] ?? ''}';
      } else if (val is List) {
        displayVal = val.join(', ');
      } else if (val is bool) {
        displayVal = isArabic ? 'نعم' : 'Yes';
      } else {
        displayVal = val.toString();
      }
      chips.add(
        InputChip(
          label: Text('$title: $displayVal'),
          onDeleted: () {
            final next = Map<String, dynamic>.from(query.dynamicFilters)
              ..remove(entry.key);
            onChanged(query.copyWith(dynamicFilters: next, page: 1));
          },
        ),
      );
    }

    if (chips.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          ...chips.map((c) => Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: c,
              )),
          ActionChip(
            label: Text(isArabic ? 'مسح الكل' : 'Clear All'),
            onPressed: onClearAll,
          ),
        ],
      ),
    );
  }
}
