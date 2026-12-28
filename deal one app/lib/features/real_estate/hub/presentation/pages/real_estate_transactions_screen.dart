import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/real_estate/hub/data/real_estate_hub_repository.dart';
import 'package:market_space/features/real_estate/offers/domain/offer_calculator.dart';

class RealEstateTransactionsScreen extends ConsumerStatefulWidget {
  const RealEstateTransactionsScreen({super.key});

  @override
  ConsumerState<RealEstateTransactionsScreen> createState() =>
      _RealEstateTransactionsScreenState();
}

class _RealEstateTransactionsScreenState
    extends ConsumerState<RealEstateTransactionsScreen> {
  static const _bg = Color(0xFF0F1115);
  static const _card = Color(0xFF1A1D21);
  static const _border = Color(0xFF2A2F36);
  static const _amber = Color(0xFFF59E0B);

  String? _status;

  @override
  Widget build(BuildContext context) {
    final asyncTx = ref.watch(reTransactionsProvider(_status));

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _card,
          title: const Text(
            'سجل المعاملات',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
        ),
        body: asyncTx.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'تعذر تحميل سجل المعاملات',
                  style: TextStyle(color: Colors.redAccent),
                ),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(reTransactionsProvider(_status)),
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
          data: (data) {
            final summary = data['summary'] is Map
                ? Map<String, dynamic>.from(data['summary'] as Map)
                : const <String, dynamic>{};
            final totalPaid = (summary['totalPaid'] as num?)?.toDouble() ?? 0;
            final pending = (summary['pendingAmount'] as num?)?.toDouble() ?? 0;
            final items = (data['items'] as List?)
                    ?.whereType<Map>()
                    .map((e) => Map<String, dynamic>.from(e))
                    .toList() ??
                const [];

            return Column(
              children: [
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'إجمالي المدفوعات',
                              style: TextStyle(
                                color: Colors.white60,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${OfferCalculator.formatThousands(totalPaid)} ج.م',
                              style: const TextStyle(
                                color: Colors.greenAccent,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'المعاملات المعلقة',
                              style: TextStyle(
                                color: Colors.white60,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${OfferCalculator.formatThousands(pending)} ج.م',
                              style: const TextStyle(
                                color: _amber,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _pill('الكل', null),
                      const SizedBox(width: 8),
                      _pill('مكتملة', 'COMPLETED'),
                      const SizedBox(width: 8),
                      _pill('قيد الانتظار', 'ACTIVE'),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: items.isEmpty
                      ? const Center(
                          child: Text(
                            'لا توجد معاملات عقارية حالياً',
                            style: TextStyle(color: Colors.white60),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, idx) {
                            final tx = items[idx];
                            final refCode = tx['reference']?.toString() ?? '';
                            final amount =
                                (tx['amount'] as num?)?.toDouble() ?? 0;
                            final status = tx['status']?.toString() ?? '';
                            return InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => showModalBottomSheet<void>(
                                context: context,
                                backgroundColor: _card,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(20),
                                  ),
                                ),
                                builder: (ctx) => Directionality(
                                  textDirection: TextDirection.rtl,
                                  child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'تفاصيل وإيصال المعاملة',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const Divider(
                                          color: Colors.white12,
                                          height: 22,
                                        ),
                                        Text(
                                          'المرجع: #$refCode',
                                          style: const TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'الحالة: $status',
                                          style: const TextStyle(
                                            color: Colors.white70,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'المبلغ: ${OfferCalculator.formatThousands(amount)} ج.م',
                                          style: const TextStyle(
                                            color: _amber,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: _card,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: _border),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '#$refCode',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
                                              fontFeatures: [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            status,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white60,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      '${OfferCalculator.formatThousands(amount)} ج.م',
                                      style: const TextStyle(
                                        color: _amber,
                                        fontWeight: FontWeight.w800,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _pill(String label, String? status) {
    final selected = _status == status;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: _amber,
      backgroundColor: _card,
      labelStyle: TextStyle(
        color: selected ? Colors.black : Colors.white70,
        fontWeight: FontWeight.w700,
      ),
      onSelected: (_) => setState(() => _status = status),
    );
  }
}
