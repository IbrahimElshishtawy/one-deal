import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/navigation/drawer/config/categories/appliances_drawer.dart';
import 'package:market_space/features/appliances_decor/buyer_center/data/repositories/appliances_buyer_quick_actions_repository.dart';

final _appliancesSupportTicketsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return ref
      .read(appliancesBuyerQuickActionsRepositoryProvider)
      .listSupportTickets();
});

class AppliancesSupportScreen extends ConsumerWidget {
  const AppliancesSupportScreen({super.key});

  String _partyLabel(String party) {
    switch (party) {
      case 'AUTHORIZED_SERVICE_CENTER':
        return 'مركز الصيانة المعتمد';
      case 'SELLER_SUPPORT':
        return 'دعم البائع';
      default:
        return 'دعم Deal One';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_appliancesSupportTicketsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      drawer: const AppliancesDrawer(),
      appBar: AppBar(title: const Text('الدعم الفني')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreateTicketDialog(context, ref),
        icon: const Icon(Icons.add_comment_outlined),
        label: const Text('تذكرة جديدة'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(_appliancesSupportTicketsProvider),
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: FilledButton(
              onPressed: () => ref.invalidate(_appliancesSupportTicketsProvider),
              child: const Text('إعادة المحاولة'),
            ),
          ),
          data: (tickets) {
            if (tickets.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 64),
                  Icon(Icons.support_agent_rounded, size: 56),
                  SizedBox(height: 12),
                  Text('لا توجد تذاكر دعم فني حالياً', textAlign: TextAlign.center),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              itemCount: tickets.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final t = tickets[index];
                final status = (t['status'] ?? 'OPEN').toString();
                final party = (t['responsibleParty'] ?? 'DEAL_ONE_SUPPORT').toString();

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
                                (t['subject'] ?? '').toString(),
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            Chip(
                              label: Text(status),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'الجهة المسؤولة: ${_partyLabel(party)} • #${t['referenceNumber'] ?? ''}',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        Text((t['description'] ?? '').toString()),
                        if (t['responses'] is List && (t['responses'] as List).isNotEmpty) ...[
                          const Divider(height: 16),
                          ...(t['responses'] as List).take(3).whereType<Map>().map(
                                (r) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    '• ${r['sender'] == 'BUYER' ? 'أنت' : 'الدعم'}: ${r['message'] ?? ''}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ),
                              ),
                        ],
                        if (status != 'CLOSED') ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.tonalIcon(
                                onPressed: () => _openTicketChatSheet(
                                  context,
                                  ref,
                                  t,
                                ),
                                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                                label: const Text('محادثة الدعم'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  try {
                                    await ref
                                        .read(appliancesBuyerQuickActionsRepositoryProvider)
                                        .closeSupportTicket(t['id'].toString());
                                    ref.invalidate(_appliancesSupportTicketsProvider);
                                  } catch (_) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('تعذر إغلاق التذكرة'),
                                        ),
                                      );
                                    }
                                  }
                                },
                                icon: const Icon(Icons.check_circle_outline, size: 18),
                                label: const Text('إغلاق التذكرة'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _openCreateTicketDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final subjectCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String issueType = 'PRODUCT_ISSUE';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('فتح تذكرة دعم جديدة'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: issueType,
                  decoration: const InputDecoration(
                    labelText: 'نوع المشكلة',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'PRODUCT_ISSUE', child: Text('مشكلة في المنتج')),
                    DropdownMenuItem(value: 'DELIVERY_ISSUE', child: Text('مشكلة في التسليم')),
                    DropdownMenuItem(value: 'INSTALLATION_ISSUE', child: Text('مشكلة في التركيب')),
                    DropdownMenuItem(value: 'OPERATION_ISSUE', child: Text('مشكلة في التشغيل')),
                    DropdownMenuItem(value: 'WARRANTY_ISSUE', child: Text('مشكلة في الضمان')),
                    DropdownMenuItem(value: 'INVOICE_ISSUE', child: Text('مشكلة في الفاتورة')),
                    DropdownMenuItem(value: 'RETURN_ISSUE', child: Text('مشكلة في الإرجاع')),
                    DropdownMenuItem(value: 'APP_TECHNICAL', child: Text('مشكلة تقنية بالتطبيق')),
                  ],
                  onChanged: (v) => setState(() => issueType = v ?? issueType),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: subjectCtrl,
                  decoration: const InputDecoration(
                    labelText: 'عنوان المشكلة',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'تفاصيل المشكلة',
                    border: OutlineInputBorder(),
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
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('إرسال'),
            ),
          ],
        ),
      ),
    );

    if (ok == true &&
        subjectCtrl.text.trim().isNotEmpty &&
        descCtrl.text.trim().isNotEmpty) {
      await ref
          .read(appliancesBuyerQuickActionsRepositoryProvider)
          .createSupportTicket(
            subject: subjectCtrl.text.trim(),
            description: descCtrl.text.trim(),
            issueType: issueType,
          );
      ref.invalidate(_appliancesSupportTicketsProvider);
    }
  }

  Future<void> _openTicketChatSheet(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> ticket,
  ) async {
    final msgCtrl = TextEditingController();
    final ticketId = ticket['id'].toString();
    final messages = <Map<String, dynamic>>[
      {
        'sender': 'BUYER',
        'message': (ticket['description'] ?? '').toString(),
      },
      if (ticket['responses'] is List)
        ...(ticket['responses'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e)),
    ];
    bool sending = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final theme = Theme.of(ctx);
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                12 + MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: SizedBox(
                height: MediaQuery.of(ctx).size.height * 0.65,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'محادثة الدعم • #${ticket['referenceNumber'] ?? ''}',
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      'الجهة: ${_partyLabel((ticket['responsibleParty'] ?? '').toString())}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const Divider(height: 16),
                    Expanded(
                      child: ListView.builder(
                        itemCount: messages.length,
                        itemBuilder: (_, i) {
                          final m = messages[i];
                          final isBuyer = m['sender'] == 'BUYER';
                          return Align(
                            alignment: isBuyer
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isBuyer
                                    ? theme.colorScheme.primaryContainer
                                    : theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                (m['message'] ?? '').toString(),
                                style: TextStyle(
                                  color: isBuyer
                                      ? theme.colorScheme.onPrimaryContainer
                                      : theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: msgCtrl,
                            decoration: const InputDecoration(
                              hintText: 'اكتب رسالتك لفريق الدعم...',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          onPressed: sending
                              ? null
                              : () async {
                                  final text = msgCtrl.text.trim();
                                  if (text.isEmpty) return;
                                  setState(() => sending = true);
                                  try {
                                    await ref
                                        .read(appliancesBuyerQuickActionsRepositoryProvider)
                                        .replySupportTicket(ticketId, text);
                                    msgCtrl.clear();
                                    setState(() {
                                      messages.add({
                                        'sender': 'BUYER',
                                        'message': text,
                                      });
                                    });
                                    ref.invalidate(_appliancesSupportTicketsProvider);
                                  } catch (_) {
                                    if (ctx.mounted) {
                                      ScaffoldMessenger.of(ctx).showSnackBar(
                                        const SnackBar(
                                          content: Text('تعذر إرسال الرسالة'),
                                        ),
                                      );
                                    }
                                  } finally {
                                    setState(() => sending = false);
                                  }
                                },
                          icon: sending
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Icon(
                                  Icons.send_rounded,
                                  color: theme.colorScheme.onPrimary,
                                ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
