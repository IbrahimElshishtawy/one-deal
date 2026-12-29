import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/transactions/application/transaction_center_providers.dart';
import 'package:market_space/features/transactions/domain/entities/transaction_center_entities.dart';
import 'package:market_space/features/transactions/presentation/screens/request_offers_screen.dart';

class BuyerTransactionCenterScreen extends ConsumerWidget {
  final String? initialSectionSlug;

  const BuyerTransactionCenterScreen({super.key, this.initialSectionSlug});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(myBuyerRequestsProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('مركز تعاملات المشتري'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => ref.invalidate(myBuyerRequestsProvider),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showCreateRequestSheet(context, ref),
          icon: const Icon(Icons.add),
          label: const Text('طلب احتياج جديد'),
        ),
        body: requestsAsync.when(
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
                Text('تعذر تحميل الطلبات: $err', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => ref.invalidate(myBuyerRequestsProvider),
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
                    Icon(Icons.inbox_outlined, size: 56, color: Colors.grey),
                    SizedBox(height: 12),
                    Text('لا توجد طلبات احتياج حالياً'),
                    SizedBox(height: 6),
                    Text(
                      'أنشئ طلبك الأول لاستقبال عروض متعددة من البائعين',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(myBuyerRequestsProvider),
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: requests.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) => _BuyerRequestCard(
                  request: requests[index],
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          RequestOffersScreen(request: requests[index]),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _showCreateRequestSheet(BuildContext context, WidgetRef ref) {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String selectedSection = initialSectionSlug ?? 'appliances-decor';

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
          child: StatefulBuilder(
            builder: (ctx, setState) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'إنشاء طلب احتياج مستقل',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedSection,
                  decoration: const InputDecoration(labelText: 'القسم'),
                  items: const [
                    DropdownMenuItem(
                      value: 'real-estate',
                      child: Text('العقارات والأراضي'),
                    ),
                    DropdownMenuItem(
                      value: 'appliances-decor',
                      child: Text('الأجهزة والديكور'),
                    ),
                    DropdownMenuItem(value: 'services', child: Text('الخدمات')),
                    DropdownMenuItem(
                      value: 'building-materials',
                      child: Text('مواد البناء'),
                    ),
                    DropdownMenuItem(value: 'cars', child: Text('السيارات')),
                    DropdownMenuItem(
                      value: 'fashion',
                      child: Text('الأزياء والملابس'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => selectedSection = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'عنوان الطلب'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'التفاصيل والمواصفات',
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    if (titleCtrl.text.trim().length < 3 ||
                        descCtrl.text.trim().length < 5) {
                      return;
                    }
                    final repo = ref.read(transactionCenterRepositoryProvider);
                    await repo.createBuyerRequest(
                      sectionSlug: selectedSection,
                      title: titleCtrl.text,
                      description: descCtrl.text,
                      idempotencyKey:
                          'br-${DateTime.now().millisecondsSinceEpoch}',
                    );
                    ref.invalidate(myBuyerRequestsProvider);
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: const Text('نشر الطلب'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BuyerRequestCard extends StatelessWidget {
  final BuyerRequestEntity request;
  final VoidCallback onTap;

  const _BuyerRequestCard({required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      request.reference,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Chip(label: Text(request.status)),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                request.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                request.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Text(
                'القسم: ${request.sectionSlug} · العروض المستلمة: ${request.offersCount}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
