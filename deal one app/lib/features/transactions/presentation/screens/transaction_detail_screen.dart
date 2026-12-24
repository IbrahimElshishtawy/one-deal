import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/transactions/application/transaction_center_providers.dart';

class TransactionDetailScreen extends ConsumerWidget {
  final String transactionId;
  final String sectionSlug;
  final String currentStepKey;
  final String mainStatus;
  final String? fulfillmentId;

  const TransactionDetailScreen({
    super.key,
    required this.transactionId,
    required this.sectionSlug,
    required this.currentStepKey,
    required this.mainStatus,
    this.fulfillmentId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workflowAsync = ref.watch(activeWorkflowProvider(sectionSlug));

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('تفاصيل التعامل'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'رقم التعامل: ${transactionId.length > 8 ? transactionId.substring(0, 8) : transactionId}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Chip(label: Text(mainStatus)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'القسم: $sectionSlug · الخطوة الحالية: $currentStepKey',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'مسار العمل الديناميكي (Workflow Timeline)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            workflowAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Text('تعذر تحميل مسار العمل: $err'),
              data: (wf) => Column(
                children: wf.steps.map((step) {
                  final isCurrent = step.stepKey == currentStepKey;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      isCurrent
                          ? Icons.radio_button_checked
                          : Icons.check_circle_outline,
                      color: isCurrent ? Colors.amber : Colors.grey,
                    ),
                    title: Text(
                      step.nameAr.isNotEmpty ? step.nameAr : step.nameEn,
                      style: TextStyle(
                        fontWeight:
                            isCurrent ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    subtitle: Text(step.mappedMainStatus),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (fulfillmentId != null)
                  FilledButton.icon(
                    key: const Key('confirm_delivery_btn'),
                    onPressed: () async {
                      final repo =
                          ref.read(transactionCenterRepositoryProvider);
                      await repo.confirmDelivery(fulfillmentId!);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('تم تأكيد الاستلام وإغلاق التعامل بنجاح'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.verified_outlined),
                    label: const Text('تأكيد الاستلام'),
                  ),
                OutlinedButton.icon(
                  key: const Key('open_dispute_btn'),
                  onPressed: () => _showOpenDisputeSheet(context),
                  icon: const Icon(Icons.gavel_outlined),
                  label: const Text('فتح نزاع'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showOpenDisputeSheet(BuildContext context) {
    final reasonCtrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'فتح نزاع رسمي على التعامل',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('dispute_reason_field'),
                controller: reasonCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'سبب النزاع (10 أحرف على الأقل)',
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('submit_dispute_btn'),
                onPressed: () {
                  if (reasonCtrl.text.trim().length < 10) return;
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context)
                    ..clearSnackBars()
                    ..showSnackBar(
                      const SnackBar(
                        content: Text('تم تسجيل النزاع للمراجعة الإدارية'),
                      ),
                    );
                },
                child: const Text('إرسال النزاع'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
