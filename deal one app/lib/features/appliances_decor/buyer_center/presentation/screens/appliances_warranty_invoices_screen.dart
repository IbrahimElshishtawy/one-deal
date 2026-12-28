import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/navigation/drawer/config/categories/appliances_drawer.dart';
import 'package:market_space/features/appliances_decor/buyer_center/data/repositories/appliances_buyer_quick_actions_repository.dart';

final _appliancesInvoicesProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return ref.read(appliancesBuyerQuickActionsRepositoryProvider).listInvoices();
});

final _appliancesWarrantiesProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return ref.read(appliancesBuyerQuickActionsRepositoryProvider).listWarranties();
});

class AppliancesWarrantyInvoicesScreen extends ConsumerWidget {
  const AppliancesWarrantyInvoicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        drawer: const AppliancesDrawer(),
        appBar: AppBar(
          title: const Text('الضمان والفواتير'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.verified_user_outlined), text: 'الضمانات'),
              Tab(icon: Icon(Icons.receipt_long_outlined), text: 'الفواتير'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _WarrantiesTab(),
            _InvoicesTab(),
          ],
        ),
      ),
    );
  }
}

class _WarrantiesTab extends ConsumerWidget {
  const _WarrantiesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_appliancesWarrantiesProvider);
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(_appliancesWarrantiesProvider),
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('تعذر تحميل الضمانات'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref.invalidate(_appliancesWarrantiesProvider),
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: const [
                SizedBox(height: 64),
                Icon(Icons.verified_user_outlined, size: 56),
                SizedBox(height: 12),
                Text('لا توجد ضمانات مسجلة بعد', textAlign: TextAlign.center),
              ],
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final w = items[index];
              final status = (w['effectiveStatus'] ?? w['status'] ?? 'ACTIVE').toString();
              final isExpired = w['isExpired'] == true || status == 'EXPIRED';
              final isExpiringSoon = w['isExpiringSoon'] == true || status == 'EXPIRING_SOON';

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
                              (w['warrantyType'] ?? 'ضمان معتمد').toString(),
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          Chip(
                            label: Text(
                              isExpired
                                  ? 'منتهي'
                                  : isExpiringSoon
                                      ? 'يقترب من الانتهاء'
                                      : status == 'CLAIMED'
                                          ? 'مطالبة مفتوحة'
                                          : 'ساري',
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('الجهة المسؤولة: ${w['providerName'] ?? '-'}'),
                      Text('ينتهي في: ${(w['expiresAt'] ?? '').toString().split('T').first}'),
                      const SizedBox(height: 10),
                      if (!isExpired && status != 'CLAIMED' && status != 'VOID')
                        FilledButton.icon(
                          onPressed: () => _openClaimDialog(context, ref, w['id'].toString()),
                          icon: const Icon(Icons.build_circle_outlined, size: 18),
                          label: const Text('بدء مطالبة ضمان'),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _openClaimDialog(
    BuildContext context,
    WidgetRef ref,
    String warrantyId,
  ) async {
    final controller = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('بدء مطالبة ضمان'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'وصف العطل أو المشكلة',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('إرسال المطالبة'),
          ),
        ],
      ),
    );
    if (submitted == true && controller.text.trim().isNotEmpty) {
      await ref
          .read(appliancesBuyerQuickActionsRepositoryProvider)
          .claimWarranty(warrantyId, controller.text.trim());
      ref.invalidate(_appliancesWarrantiesProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم فتح مطالبة الضمان بنجاح')),
        );
      }
    }
  }
}

class _InvoicesTab extends ConsumerWidget {
  const _InvoicesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_appliancesInvoicesProvider);
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(_appliancesInvoicesProvider),
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: FilledButton(
            onPressed: () => ref.invalidate(_appliancesInvoicesProvider),
            child: const Text('إعادة المحاولة'),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: const [
                SizedBox(height: 64),
                Icon(Icons.receipt_long_outlined, size: 56),
                SizedBox(height: 12),
                Text('لا توجد فواتير صادرة بعد', textAlign: TextAlign.center),
              ],
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final inv = items[index];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.receipt_long_rounded),
                  title: Text(
                    'فاتورة #${inv['invoiceNumber'] ?? ''}',
                    style: theme.textTheme.titleSmall,
                  ),
                  subtitle: Text(
                    'التاريخ: ${(inv['issuedAt'] ?? '').toString().split('T').first}\n'
                    'الإجمالي: ${inv['totalAmount'] ?? 0} ${inv['currency'] ?? 'EGP'}',
                  ),
                  isThreeLine: true,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
