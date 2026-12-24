import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/transactions/application/transaction_center_providers.dart';
import 'package:market_space/features/transactions/domain/entities/transaction_center_entities.dart';

class SellerTransactionCenterScreen extends ConsumerWidget {
  final String? sectionSlug;

  const SellerTransactionCenterScreen({super.key, this.sectionSlug});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final incomingAsync = ref.watch(
      sellerIncomingRequestsProvider(sectionSlug),
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('مركز تعاملات البائع'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () =>
                  ref.invalidate(sellerIncomingRequestsProvider(sectionSlug)),
            ),
          ],
        ),
        body: incomingAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 48,
                  color: Colors.redAccent,
                ),
                const SizedBox(height: 12),
                Text(
                  'تعذر تحميل طلبات المشترين: $err',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => ref.invalidate(
                    sellerIncomingRequestsProvider(sectionSlug),
                  ),
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
          data: (requests) {
            if (requests.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.storefront_outlined,
                      size: 56,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 12),
                    Text('لا توجد طلبات مشترين متاحة في أقسامك حالياً'),
                  ],
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async =>
                  ref.invalidate(sellerIncomingRequestsProvider(sectionSlug)),
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: requests.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) => _SellerIncomingRequestCard(
                  request: requests[index],
                  onSubmitOffer: () =>
                      _showSubmitOfferSheet(context, ref, requests[index]),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _showSubmitOfferSheet(
    BuildContext context,
    WidgetRef ref,
    BuyerRequestEntity request,
  ) {
    final priceCtrl = TextEditingController();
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
                'تقديم عرض سعر لـ ${request.reference}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'السعر المقترح (${request.currency})',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'ملاحظات وشروط العرض',
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  final amount = double.tryParse(priceCtrl.text.trim());
                  if (amount == null || amount <= 0) return;
                  final repo = ref.read(transactionCenterRepositoryProvider);
                  await repo.submitSellerOffer(
                    buyerRequestId: request.id,
                    subtotalAmount: amount,
                    notes: notesCtrl.text,
                    idempotencyKey:
                        'of-${request.id}-${DateTime.now().millisecondsSinceEpoch}',
                  );
                  ref.invalidate(sellerIncomingRequestsProvider(sectionSlug));
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('إرسال العرض'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SellerIncomingRequestCard extends StatelessWidget {
  final BuyerRequestEntity request;
  final VoidCallback onSubmitOffer;

  const _SellerIncomingRequestCard({
    required this.request,
    required this.onSubmitOffer,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              request.title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              request.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.tonal(
                onPressed: onSubmitOffer,
                child: const Text('تقديم عرض سعر'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
