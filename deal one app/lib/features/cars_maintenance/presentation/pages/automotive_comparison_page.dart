import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/automotive_ecosystem_providers.dart';
import '../theme/automotive_dark_tokens.dart';

class AutomotiveComparisonPage extends ConsumerStatefulWidget {
  const AutomotiveComparisonPage({super.key, this.embeddedInShell = false});

  final bool embeddedInShell;

  @override
  ConsumerState<AutomotiveComparisonPage> createState() =>
      _AutomotiveComparisonPageState();
}

class _AutomotiveComparisonPageState
    extends ConsumerState<AutomotiveComparisonPage> {
  bool _onlyDifferences = false;

  bool get _isAr => Localizations.localeOf(context).languageCode == 'ar';

  static const _specLabels = <String, Map<String, String>>{
    'price': {'ar': 'السعر', 'en': 'Price'},
    'make': {'ar': 'الماركة', 'en': 'Make'},
    'model': {'ar': 'الموديل', 'en': 'Model'},
    'trim': {'ar': 'الفئة', 'en': 'Trim'},
    'year': {'ar': 'السنة', 'en': 'Year'},
    'mileage': {'ar': 'المسافة المقطوعة', 'en': 'Mileage'},
    'condition': {'ar': 'حالة السيارة', 'en': 'Condition'},
    'engine': {'ar': 'المحرك', 'en': 'Engine'},
    'transmission': {'ar': 'الفتيس', 'en': 'Transmission'},
    'fuelType': {'ar': 'نوع الوقود', 'en': 'Fuel Type'},
    'fuelConsumption': {'ar': 'استهلاك الوقود', 'en': 'Fuel Consumption'},
    'safety': {'ar': 'مواصفات الأمان', 'en': 'Safety'},
    'features': {'ar': 'التجهيزات والتكنولوجيا', 'en': 'Features'},
  };

  @override
  Widget build(BuildContext context) {
    final asyncComparison = ref.watch(automotiveComparisonProvider);

    return Scaffold(
      backgroundColor: AutomotiveDarkTokens.canvas,
      appBar: AppBar(
        backgroundColor: AutomotiveDarkTokens.surface,
        foregroundColor: AutomotiveDarkTokens.textPrimary,
        automaticallyImplyLeading: !widget.embeddedInShell,
        title: Text(_isAr ? 'مقارنة السيارات' : 'Car Comparison'),
        actions: [
          FilterChip(
            label: Text(_isAr ? 'الاختلافات فقط' : 'Diffs Only'),
            selected: _onlyDifferences,
            selectedColor: AutomotiveDarkTokens.amber,
            onSelected: (v) => setState(() => _onlyDifferences = v),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: asyncComparison.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(16),
          child: LinearProgressIndicator(color: AutomotiveDarkTokens.amber),
        ),
        error: (err, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _isAr ? 'تعذر تحميل المقارنة' : 'Failed to load comparison',
                style: const TextStyle(color: AutomotiveDarkTokens.textPrimary),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => ref.invalidate(automotiveComparisonProvider),
                child: Text(_isAr ? 'إعادة المحاولة' : 'Retry'),
              ),
            ],
          ),
        ),
        data: (data) {
          final maxCars = data['maxCars'] ?? 4;
          final items = (data['items'] as List<dynamic>? ?? const []);
          final diffs = (data['differences'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toSet();
          final specsOrder = (data['specsOrder'] as List<dynamic>? ??
                  _specLabels.keys.toList())
              .map((e) => e.toString())
              .where((k) => !_onlyDifferences || diffs.contains(k))
              .toList();

          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.compare_arrows,
                        size: 56, color: AutomotiveDarkTokens.amber),
                    const SizedBox(height: 12),
                    Text(
                      _isAr
                          ? 'لم تقم بإضافة سيارات للمقارنة بعد (الحد الأقصى $maxCars سيارات)'
                          : 'No cars in comparison yet (Max $maxCars cars)',
                      style: const TextStyle(
                        color: AutomotiveDarkTokens.textPrimary,
                        fontSize: 15,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isAr
                      ? 'السيارات المختارة (${items.length}/$maxCars)'
                      : 'Selected Cars (${items.length}/$maxCars)',
                  style: const TextStyle(
                    color: AutomotiveDarkTokens.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(
                        AutomotiveDarkTokens.surfaceElevated),
                    dataRowColor:
                        WidgetStateProperty.all(AutomotiveDarkTokens.surface),
                    columns: [
                      DataColumn(
                        label: Text(
                          _isAr ? 'المواصفة' : 'Spec',
                          style: const TextStyle(
                            color: AutomotiveDarkTokens.amber,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      for (final raw in items)
                        DataColumn(
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                onTap: () => context.push(
                                    '/listings/${(raw as Map)['listingId']}'),
                                child: Text(
                                  (raw as Map)['title']?.toString() ?? '',
                                  style: const TextStyle(
                                    color: AutomotiveDarkTokens.textPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close,
                                    size: 16,
                                    color: AutomotiveDarkTokens.sosAccent),
                                onPressed: () async {
                                  await ref
                                      .read(
                                          automotiveEcosystemDatasourceProvider)
                                      .removeComparisonCar(
                                          raw['listingId'].toString());
                                  ref.invalidate(automotiveComparisonProvider);
                                },
                              ),
                            ],
                          ),
                        ),
                    ],
                    rows: [
                      for (final specKey in specsOrder)
                        DataRow(
                          color: diffs.contains(specKey)
                              ? WidgetStateProperty.all(
                                  AutomotiveDarkTokens.amber
                                      .withValues(alpha: 0.08),
                                )
                              : null,
                          cells: [
                            DataCell(
                              Text(
                                _isAr
                                    ? (_specLabels[specKey]?['ar'] ?? specKey)
                                    : (_specLabels[specKey]?['en'] ?? specKey),
                                style: TextStyle(
                                  color: diffs.contains(specKey)
                                      ? AutomotiveDarkTokens.amber
                                      : AutomotiveDarkTokens.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            for (final raw in items)
                              DataCell(
                                Text(
                                  ((raw as Map)['specs']
                                              as Map<String, dynamic>?)?[specKey]
                                          ?.toString() ??
                                      '—',
                                  style: const TextStyle(
                                    color: AutomotiveDarkTokens.textPrimary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
