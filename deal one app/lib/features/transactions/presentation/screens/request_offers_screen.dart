import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/transactions/application/transaction_center_providers.dart';
import 'package:market_space/features/transactions/domain/entities/transaction_center_entities.dart';

class RequestOffersScreen extends ConsumerWidget {
  final BuyerRequestEntity request;

  const RequestOffersScreen({super.key, required this.request});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offersAsync = ref.watch(requestOffersProvider(request.id));

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text('عروض ${request.reference}'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => ref.invalidate(requestOffersProvider(request.id)),
            ),
          ],
        ),
        body: offersAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
                  const SizedBox(height: 12),
                  Text('تعذر تحميل العروض: $err', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () =>
                        ref.invalidate(requestOffersProvider(request.id)),
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            ),
          ),
          data: (offers) {
            if (offers.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.local_offer_outlined, size: 56, color: Colors.grey),
                    SizedBox(height: 12),
                    Text('لم تصل عروض أسعار لهذا الطلب بعد'),
                  ],
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: offers.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _OfferComparisonCard(
                offer: offers[index],
                onAccept: () async {
                  final repo = ref.read(transactionCenterRepositoryProvider);
                  await repo.acceptOffer(offers[index].id);
                  ref.invalidate(requestOffersProvider(request.id));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم قبول العرض وبدء التعامل الرسمي')),
                    );
                  }
                },
                onCounter: () => _showCounterOfferSheet(context, ref, offers[index]),
              ),
            );
          },
        ),
      ),
    );
  }

  void _showCounterOfferSheet(
    BuildContext context,
    WidgetRef ref,
    OfferEntity offer,
  ) {
    final priceCtrl = TextEditingController(
      text: offer.subtotalAmount.toStringAsFixed(0),
    );
    final notesCtrl = TextEditingController();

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
              Text(
                'تقديم عرض مضاد (${offer.reference} - v${offer.offerVersion})',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('counter_price_field'),
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'السعر المضاد (${offer.currency})',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('counter_notes_field'),
                controller: notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'ملاحظات التفاوض'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('submit_counter_btn'),
                onPressed: () async {
                  final amount = double.tryParse(priceCtrl.text.trim());
                  if (amount == null || amount <= 0) return;
                  final repo = ref.read(transactionCenterRepositoryProvider);
                  await repo.counterOffer(
                    offerId: offer.id,
                    subtotalAmount: amount,
                    notes: notesCtrl.text,
                    idempotencyKey:
                        'cnt-${offer.id}-${DateTime.now().millisecondsSinceEpoch}',
                  );
                  ref.invalidate(requestOffersProvider(request.id));
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('إرسال العرض المضاد'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfferComparisonCard extends StatelessWidget {
  final OfferEntity offer;
  final VoidCallback onAccept;
  final VoidCallback onCounter;

  const _OfferComparisonCard({
    required this.offer,
    required this.onAccept,
    required this.onCounter,
  });

  @override
  Widget build(BuildContext context) {
    final isActionable = offer.status == 'SUBMITTED';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${offer.reference} (إصدار ${offer.offerVersion})',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Chip(label: Text(offer.status)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'الإجمالي: ${offer.totalAmount.toStringAsFixed(2)} ${offer.currency}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            if (offer.estimatedDays != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'مدة التنفيذ المتوقعة: ${offer.estimatedDays} أيام',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            if (offer.notes != null && offer.notes!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(offer.notes!),
              ),
            if (isActionable) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    key: Key('accept_offer_${offer.id}'),
                    onPressed: onAccept,
                    child: const Text('قبول العرض'),
                  ),
                  OutlinedButton(
                    key: Key('counter_offer_${offer.id}'),
                    onPressed: onCounter,
                    child: const Text('عرض مضاد'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
