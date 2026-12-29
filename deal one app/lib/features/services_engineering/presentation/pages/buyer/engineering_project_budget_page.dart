import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Engineering Project Budget Center (Phase 5).
///
/// Supports direct deep-link via `projectId` or project picker when opened
/// from the Buyer Drawer. Separates Estimated, Agreed, Paid, Pending,
/// Approved Additional Costs, and Remaining Balance.
class EngineeringProjectBudgetPage extends ConsumerStatefulWidget {
  final String? initialProjectId;

  const EngineeringProjectBudgetPage({
    super.key,
    this.initialProjectId,
  });

  @override
  ConsumerState<EngineeringProjectBudgetPage> createState() =>
      _EngineeringProjectBudgetPageState();
}

class _EngineeringProjectBudgetPageState
    extends ConsumerState<EngineeringProjectBudgetPage> {
  String? _selectedProjectId;

  @override
  void initState() {
    super.initState();
    _selectedProjectId = widget.initialProjectId;
  }

  Future<void> _decideOrder(
    String projectId,
    String orderId,
    String decision,
    int version,
  ) async {
    await ref.read(engineeringBuyerRepositoryProvider).decideChangeOrder(
          projectId: projectId,
          changeOrderId: orderId,
          decision: decision,
          reason: decision == 'REJECT' ? 'غير معتمد ضمن الميزانية' : null,
          expectedVersion: version,
        );
    ref.invalidate(engineeringProjectBudgetProvider(projectId));
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final projectsAsync = _selectedProjectId == null
        ? ref.watch(engineeringProjectsProvider)
        : null;

    if (_selectedProjectId == null && projectsAsync != null) {
      return Scaffold(
        key: const Key('engineering_project_budget_page'),
        backgroundColor: ServicesDarkTokens.canvas,
        drawer: const ServicesDrawer(),
        appBar: AppBar(
          backgroundColor: ServicesDarkTokens.surface,
          foregroundColor: ServicesDarkTokens.textPrimary,
          elevation: 0,
          title: Text(
            isArabic ? 'ميزانية وتكاليف مشاريعي' : 'Project Budgets & Costs',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
        body: projectsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: ElevatedButton(
              onPressed: () => ref.invalidate(engineeringProjectsProvider),
              child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
            ),
          ),
          data: (projects) {
            if (projects.isEmpty) {
              return Center(
                child: Text(
                  isArabic
                      ? 'أنشئ مشروعاً هندسياً أولاً لعرض ميزانيته'
                      : 'Create an engineering project first to view its budget',
                  style: const TextStyle(
                    color: ServicesDarkTokens.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: projects.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, idx) {
                final p = projects[idx];
                return ListTile(
                  tileColor: ServicesDarkTokens.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: ServicesDarkTokens.border),
                  ),
                  title: Text(
                    p.name,
                    style: const TextStyle(
                      color: ServicesDarkTokens.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: ServicesDarkTokens.amber,
                  ),
                  onTap: () => setState(() => _selectedProjectId = p.id),
                );
              },
            );
          },
        ),
      );
    }

    final projectId = _selectedProjectId!;
    final budgetAsync = ref.watch(engineeringProjectBudgetProvider(projectId));

    return Scaffold(
      key: const Key('engineering_project_budget_page'),
      backgroundColor: ServicesDarkTokens.canvas,
      drawer: const ServicesDrawer(),
      appBar: AppBar(
        backgroundColor: ServicesDarkTokens.surface,
        foregroundColor: ServicesDarkTokens.textPrimary,
        elevation: 0,
        title: Text(
          isArabic ? 'ميزانية وتكاليف المشروع' : 'Project Budget & Costs',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: budgetAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: ElevatedButton(
              onPressed: () =>
                  ref.invalidate(engineeringProjectBudgetProvider(projectId)),
              child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
            ),
          ),
          data: (summary) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _KpiTile(
                    label: isArabic ? 'الميزانية التقديرية' : 'Estimated',
                    value:
                        '${summary.originalEstimatedBudget.toStringAsFixed(0)} ${summary.currency}',
                  ),
                  _KpiTile(
                    label: isArabic ? 'قيمة الاتفاقات' : 'Agreed Contracts',
                    value:
                        '${summary.agreedContractsTotal.toStringAsFixed(0)} ${summary.currency}',
                  ),
                  _KpiTile(
                    label: isArabic ? 'المدفوع فعلياً' : 'Paid',
                    value:
                        '${summary.paidAmount.toStringAsFixed(0)} ${summary.currency}',
                    highlight: true,
                  ),
                  _KpiTile(
                    label: isArabic ? 'المدفوعات المعلقة' : 'Pending',
                    value:
                        '${summary.pendingPaymentAmount.toStringAsFixed(0)} ${summary.currency}',
                  ),
                  _KpiTile(
                    label: isArabic ? 'تكاليف إضافية معتمدة' : 'Approved Extra',
                    value:
                        '${summary.approvedAdditionalCosts.toStringAsFixed(0)} ${summary.currency}',
                  ),
                  _KpiTile(
                    label: isArabic ? 'المتبقي' : 'Remaining',
                    value:
                        '${summary.remainingBalance.toStringAsFixed(0)} ${summary.currency}',
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                isArabic
                    ? 'طلبات التغيير والتكاليف الإضافية'
                    : 'Change Orders & Additional Costs',
                style: const TextStyle(
                  color: ServicesDarkTokens.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              if (summary.changeOrders.isEmpty)
                Text(
                  isArabic
                      ? 'لا توجد طلبات تكلفة إضافية حالياً'
                      : 'No change orders yet',
                  style: const TextStyle(
                    color: ServicesDarkTokens.textSecondary,
                  ),
                )
              else
                ...summary.changeOrders.map((order) {
                  final isPending = order.status == 'PENDING_APPROVAL';
                  return Container(
                    key: Key('eng_change_order_${order.id}'),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: ServicesDarkTokens.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: ServicesDarkTokens.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                order.title,
                                style: const TextStyle(
                                  color: ServicesDarkTokens.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              '${order.amount.toStringAsFixed(0)} ${order.currency}',
                              style: const TextStyle(
                                color: ServicesDarkTokens.amber,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${order.status} • ${order.reason}',
                          style: const TextStyle(
                            color: ServicesDarkTokens.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                        if (isPending) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              FilledButton(
                                key: Key('eng_co_approve_${order.id}'),
                                onPressed: () => _decideOrder(
                                  projectId,
                                  order.id,
                                  'APPROVE',
                                  order.version,
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: ServicesDarkTokens.amber,
                                  foregroundColor: Colors.black,
                                ),
                                child: Text(isArabic ? 'موافقة' : 'Approve'),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                key: Key('eng_co_reject_${order.id}'),
                                onPressed: () => _decideOrder(
                                  projectId,
                                  order.id,
                                  'REJECT',
                                  order.version,
                                ),
                                child: Text(isArabic ? 'رفض' : 'Reject'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _KpiTile({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 162,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ServicesDarkTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlight ? ServicesDarkTokens.amber : ServicesDarkTokens.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: ServicesDarkTokens.textSecondary,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: highlight
                  ? ServicesDarkTokens.amber
                  : ServicesDarkTokens.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
