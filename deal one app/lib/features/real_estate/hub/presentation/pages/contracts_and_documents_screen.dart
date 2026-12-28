import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/real_estate/hub/data/real_estate_hub_repository.dart';

class ContractsAndDocumentsScreen extends ConsumerStatefulWidget {
  const ContractsAndDocumentsScreen({super.key});

  @override
  ConsumerState<ContractsAndDocumentsScreen> createState() =>
      _ContractsAndDocumentsScreenState();
}

class _ContractsAndDocumentsScreenState
    extends ConsumerState<ContractsAndDocumentsScreen> {
  static const _bg = Color(0xFF0F1115);
  static const _card = Color(0xFF1A1D21);
  static const _border = Color(0xFF2A2F36);
  static const _amber = Color(0xFFF59E0B);

  String? _category;

  @override
  Widget build(BuildContext context) {
    final asyncDocs = ref.watch(reDocumentsProvider(_category));

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _card,
          title: const Text(
            'العقود والمستندات',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
        ),
        body: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  _pill('الكل', null),
                  const SizedBox(width: 8),
                  _pill('عقود حجز', 'reservation'),
                  const SizedBox(width: 8),
                  _pill('عقود بيع/إيجار', 'contract'),
                  const SizedBox(width: 8),
                  _pill('إيصالات', 'receipt'),
                ],
              ),
            ),
            Expanded(
              child: asyncDocs.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'تعذر تحميل العقود والمستندات',
                        style: TextStyle(color: Colors.redAccent),
                      ),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(reDocumentsProvider(_category)),
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return const Center(
                      child: Text(
                        'لا توجد عقود أو مستندات حالياً',
                        style: TextStyle(color: Colors.white60),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, idx) {
                      final doc = items[idx];
                      final title = doc['title']?.toString() ?? 'مستند عقاري';
                      final refCode = doc['reference']?.toString() ?? '';
                      final status = doc['status']?.toString() ?? 'CONFIRMED';
                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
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
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(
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
                                    'الرقم المرجعي: #$refCode',
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'الحالة: $status',
                                    style: const TextStyle(
                                      color: _amber,
                                      fontWeight: FontWeight.w700,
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
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _border),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.description_rounded,
                                color: _amber,
                                size: 28,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '#$refCode • $status',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white60,
                                        fontSize: 12,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_left_rounded,
                                color: Colors.white38,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(String label, String? cat) {
    final selected = _category == cat;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: _amber,
      backgroundColor: _card,
      labelStyle: TextStyle(
        color: selected ? Colors.black : Colors.white70,
        fontWeight: FontWeight.w700,
      ),
      onSelected: (_) => setState(() => _category = cat),
    );
  }
}
