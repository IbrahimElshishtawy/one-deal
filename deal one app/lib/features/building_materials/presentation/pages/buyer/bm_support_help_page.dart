import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/building_materials/application/providers/bm_buyer_providers.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Page 20/23 — Support & Help Page (wired to `/support/faq` and `/support/tickets`)
class BuildingMaterialsSupportHelpPage extends ConsumerStatefulWidget {
  const BuildingMaterialsSupportHelpPage({super.key});

  @override
  ConsumerState<BuildingMaterialsSupportHelpPage> createState() =>
      _BuildingMaterialsSupportHelpPageState();
}

class _BuildingMaterialsSupportHelpPageState
    extends ConsumerState<BuildingMaterialsSupportHelpPage> {
  Future<void> _openCreateTicket() async {
    final subjectCtrl = TextEditingController();
    final msgCtrl = TextEditingController();

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MaterialsDarkTokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'فتح تذكرة دعم جديدة',
                style: TextStyle(
                  color: MaterialsDarkTokens.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: subjectCtrl,
                style: const TextStyle(color: MaterialsDarkTokens.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'عنوان المشكلة أو الاستفسار *',
                  filled: true,
                  fillColor: MaterialsDarkTokens.canvas,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: msgCtrl,
                maxLines: 4,
                style: const TextStyle(color: MaterialsDarkTokens.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'تفاصيل الطلب *',
                  filled: true,
                  fillColor: MaterialsDarkTokens.canvas,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: MaterialsDarkTokens.amber,
                  foregroundColor: Colors.black,
                ),
                onPressed: () {
                  if (subjectCtrl.text.trim().length < 4 ||
                      msgCtrl.text.trim().length < 10) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'يرجى إدخال عنوان (4 أحرف على الأقل) وتفاصيل (10 أحرف على الأقل).',
                        ),
                      ),
                    );
                    return;
                  }
                  Navigator.of(ctx).pop(true);
                },
                child: const Text(
                  'إرسال التذكرة',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (submitted == true && mounted) {
      try {
        await ref
            .read(bmBuyerRepositoryProvider)
            .createSupportTicket(
              subject: subjectCtrl.text.trim(),
              message: msgCtrl.text.trim(),
            );
        ref.invalidate(bmSupportTicketsProvider);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم إرسال تذكرة الدعم بنجاح.')),
          );
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تعذر إرسال التذكرة. حاول مجدداً.')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final faqsAsync = ref.watch(bmSupportFaqsProvider);
    final ticketsAsync = ref.watch(bmSupportTicketsProvider);

    return BmBuyerPageScaffold(
      title: 'الدعم والمساعدة',
      subtitle: 'الأسئلة الشائعة وتذاكر الدعم الفني لقسم مواد البناء',
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: MaterialsDarkTokens.amber,
        foregroundColor: Colors.black,
        onPressed: _openCreateTicket,
        icon: const Icon(Icons.support_agent_rounded),
        label: const Text(
          'تذكرة جديدة',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: RefreshIndicator(
        color: MaterialsDarkTokens.amber,
        onRefresh: () async {
          ref.invalidate(bmSupportFaqsProvider);
          ref.invalidate(bmSupportTicketsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
          children: [
            const Text(
              'تذاكر الدعم الخاصة بك',
              style: TextStyle(
                color: MaterialsDarkTokens.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 8),
            ticketsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: BmLoadingView(),
              ),
              error: (_, _) => BmErrorState(
                message: 'تعذر تحميل تذاكر الدعم.',
                onRetry: () => ref.invalidate(bmSupportTicketsProvider),
              ),
              data: (tickets) {
                if (tickets.isEmpty) {
                  return const BmSurfaceCard(
                    child: Text(
                      'لا توجد تذاكر دعم مفتوحة حالياً.',
                      style: TextStyle(
                        color: MaterialsDarkTokens.textSecondary,
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final t in tickets) ...[
                      BmSurfaceCard(
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                t.subject,
                                style: const TextStyle(
                                  color: MaterialsDarkTokens.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            BmStatusBadge(
                              label: t.status,
                              color: MaterialsDarkTokens.amber,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            const Text(
              'الأسئلة الشائعة',
              style: TextStyle(
                color: MaterialsDarkTokens.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 8),
            faqsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: BmLoadingView(),
              ),
              error: (_, _) => BmErrorState(
                message: 'تعذر تحميل الأسئلة الشائعة.',
                onRetry: () => ref.invalidate(bmSupportFaqsProvider),
              ),
              data: (faqs) {
                if (faqs.isEmpty) {
                  return const BmSurfaceCard(
                    child: Text(
                      'لا توجد أسئلة شائعة متاحة حالياً.',
                      style: TextStyle(
                        color: MaterialsDarkTokens.textSecondary,
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final faq in faqs) ...[
                      BmSurfaceCard(
                        padding: EdgeInsets.zero,
                        child: ExpansionTile(
                          iconColor: MaterialsDarkTokens.amber,
                          collapsedIconColor: MaterialsDarkTokens.textSecondary,
                          title: Text(
                            faq.question,
                            style: const TextStyle(
                              color: MaterialsDarkTokens.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            14,
                          ),
                          children: [
                            Text(
                              faq.answer,
                              style: const TextStyle(
                                color: MaterialsDarkTokens.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
