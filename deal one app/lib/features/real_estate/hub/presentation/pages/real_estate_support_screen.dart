import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/real_estate/hub/data/real_estate_hub_repository.dart';

class RealEstateSupportScreen extends ConsumerStatefulWidget {
  const RealEstateSupportScreen({super.key});

  @override
  ConsumerState<RealEstateSupportScreen> createState() =>
      _RealEstateSupportScreenState();
}

class _RealEstateSupportScreenState
    extends ConsumerState<RealEstateSupportScreen> {
  static const _bg = Color(0xFF0F1115);
  static const _card = Color(0xFF1A1D21);
  static const _border = Color(0xFF2A2F36);
  static const _amber = Color(0xFFF59E0B);

  Future<void> _openCreateTicketDialog() async {
    final subjectCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    String category = 'real_estate_listing';

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: _card,
          title: const Text(
            'فتح تذكرة دعم جديدة',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: subjectCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'عنوان المشكلة',
                    labelStyle: TextStyle(color: Colors.white60),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: msgCtrl,
                  maxLines: 3,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'تفاصيل المشكلة',
                    labelStyle: TextStyle(color: Colors.white60),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _amber,
                foregroundColor: Colors.black,
              ),
              onPressed: () async {
                if (subjectCtrl.text.trim().isEmpty ||
                    msgCtrl.text.trim().isEmpty) {
                  return;
                }
                await ref
                    .read(realEstateHubRepositoryProvider)
                    .createSupportTicket(
                      subject: subjectCtrl.text.trim(),
                      message: msgCtrl.text.trim(),
                      category: category,
                    );
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('إرسال'),
            ),
          ],
        ),
      ),
    );

    if (submitted == true) {
      ref.invalidate(reSupportTicketsProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncTickets = ref.watch(reSupportTicketsProvider);
    final asyncFaqs = ref.watch(reSupportFaqsProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _card,
          title: const Text(
            'الدعم الفني',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _amber,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _openCreateTicketDialog,
                icon: const Icon(Icons.add_rounded),
                label: const Text(
                  'فتح تذكرة دعم جديدة',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'تذاكري',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            asyncTickets.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const Text(
                'تعذر تحميل التذاكر حالياً',
                style: TextStyle(color: Colors.redAccent),
              ),
              data: (tickets) {
                if (tickets.isEmpty) {
                  return const Text(
                    'لا توجد تذاكر دعم حالياً',
                    style: TextStyle(color: Colors.white60),
                  );
                }
                return Column(
                  children: tickets.map((t) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              t['subject']?.toString() ?? 'تذكرة دعم',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            t['status']?.toString() ?? 'OPEN',
                            style: const TextStyle(
                              color: _amber,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 20),
            const Text(
              'الأسئلة الشائعة',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            asyncFaqs.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (faqs) => Column(
                children: faqs.map((f) {
                  return Card(
                    color: _card,
                    child: ExpansionTile(
                      title: Text(
                        f['question']?.toString() ?? '',
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            f['answer']?.toString() ?? '',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
