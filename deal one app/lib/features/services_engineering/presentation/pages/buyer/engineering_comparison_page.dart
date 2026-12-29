import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Engineering Comparison Screen (Phase 3 carry-over closed in Phase 4).
///
/// Backed by `POST /api/v1/engineering-services/comparisons` supporting
/// Services, Approved Providers (Engineers/Offices), and Same-Request Offers.
class EngineeringComparisonPage extends ConsumerStatefulWidget {
  final String initialTargetType;
  final List<String> initialIds;

  const EngineeringComparisonPage({
    super.key,
    this.initialTargetType = 'services',
    this.initialIds = const [],
  });

  @override
  ConsumerState<EngineeringComparisonPage> createState() =>
      _EngineeringComparisonPageState();
}

class _EngineeringComparisonPageState
    extends ConsumerState<EngineeringComparisonPage> {
  late String _targetType;
  late List<String> _selectedIds;
  final _idController = TextEditingController();
  List<EngineeringComparisonItemEntity> _results = const [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _targetType = widget.initialTargetType;
    _selectedIds = List<String>.from(widget.initialIds);
    if (_selectedIds.length >= 2) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _runComparison());
    }
  }

  @override
  void dispose() {
    _idController.dispose();
    super.dispose();
  }

  Future<void> _runComparison() async {
    if (_selectedIds.length < 2) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await ref
          .read(engineeringBuyerRepositoryProvider)
          .compareItems(targetType: _targetType, ids: _selectedIds);
      if (mounted) {
        setState(() {
          _results = items;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  void _addId() {
    final id = _idController.text.trim();
    if (id.isEmpty || _selectedIds.contains(id) || _selectedIds.length >= 4) {
      return;
    }
    setState(() {
      _selectedIds.add(id);
      _idController.clear();
    });
    if (_selectedIds.length >= 2) {
      _runComparison();
    }
  }

  void _removeId(String id) {
    setState(() {
      _selectedIds.remove(id);
      _results = _results.where((e) => e.id != id).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Scaffold(
      key: const Key('engineering_comparison_page'),
      backgroundColor: ServicesDarkTokens.canvas,
      drawer: const ServicesDrawer(),
      appBar: AppBar(
        backgroundColor: ServicesDarkTokens.surface,
        foregroundColor: ServicesDarkTokens.textPrimary,
        elevation: 0,
        title: Text(
          isArabic ? 'مقارنة الخدمات الهندسية' : 'Engineering Comparison',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: 'services',
                    label: Text(isArabic ? 'الخدمات' : 'Services'),
                  ),
                  ButtonSegment(
                    value: 'providers',
                    label: Text(isArabic ? 'المهندسون والمكاتب' : 'Providers'),
                  ),
                  ButtonSegment(
                    value: 'offers',
                    label: Text(isArabic ? 'عروض الأسعار' : 'Offers'),
                  ),
                ],
                selected: {_targetType},
                onSelectionChanged: (set) {
                  setState(() {
                    _targetType = set.first;
                    _selectedIds = [];
                    _results = const [];
                    _error = null;
                  });
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('eng_compare_id_input'),
                      controller: _idController,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: isArabic
                            ? 'أضف معرّف عنصر للمقارنة (2 إلى 4)'
                            : 'Add item ID to compare (2 to 4)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    key: const Key('eng_compare_add_btn'),
                    onPressed: _addId,
                    style: FilledButton.styleFrom(
                      backgroundColor: ServicesDarkTokens.amber,
                      foregroundColor: Colors.black,
                    ),
                    child: Text(isArabic ? 'إضافة' : 'Add'),
                  ),
                ],
              ),
            ),
            if (_selectedIds.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Wrap(
                  spacing: 8,
                  children: _selectedIds
                      .map(
                        (id) => InputChip(
                          key: Key('eng_compare_chip_$id'),
                          label: Text(id.length > 10 ? id.substring(0, 10) : id),
                          onDeleted: () => _removeId(id),
                        ),
                      )
                      .toList(),
                ),
              ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isArabic
                                      ? 'تعذر إجراء المقارنة، تأكد من توافق العناصر'
                                      : 'Unable to compare items; verify compatibility',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: ServicesDarkTokens.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                ElevatedButton(
                                  key: const Key('eng_compare_retry_btn'),
                                  onPressed: _runComparison,
                                  child: Text(
                                    isArabic ? 'إعادة المحاولة' : 'Retry',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : _results.isEmpty
                          ? Center(
                              child: Text(
                                isArabic
                                    ? 'اختر عنصرين على الأقل لبدء المقارنة الهندسية'
                                    : 'Select at least 2 items to compare',
                                style: const TextStyle(
                                  color: ServicesDarkTokens.textSecondary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: _results.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (_, idx) {
                                final item = _results[idx];
                                return Container(
                                  key: Key('eng_compare_result_${item.id}'),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: ServicesDarkTokens.surface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: ServicesDarkTokens.border,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item.title,
                                              style: const TextStyle(
                                                color: ServicesDarkTokens
                                                    .textPrimary,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 14.5,
                                              ),
                                            ),
                                          ),
                                          if (item.price != null)
                                            Text(
                                              '${item.price!.toStringAsFixed(0)} ${item.currency}',
                                              style: const TextStyle(
                                                color: ServicesDarkTokens.amber,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                        ],
                                      ),
                                      if (item.subtitle != null) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          item.subtitle!,
                                          style: const TextStyle(
                                            color: ServicesDarkTokens
                                                .textSecondary,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ],
                                      if (item.location != null &&
                                          item.location!.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          item.location!,
                                          style: const TextStyle(
                                            color: ServicesDarkTokens
                                                .textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
