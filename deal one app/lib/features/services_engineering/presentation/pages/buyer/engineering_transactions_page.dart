import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Section-isolated Engineering Transactions Center (Phase 3).
///
/// Backed by `/api/v1/engineering-services/transactions` (`sectionSlug=services`)
/// and opens full Transaction Details in the existing Transaction Center.
class EngineeringTransactionsPage extends ConsumerStatefulWidget {
  const EngineeringTransactionsPage({super.key});

  @override
  ConsumerState<EngineeringTransactionsPage> createState() =>
      _EngineeringTransactionsPageState();
}

class _EngineeringTransactionsPageState
    extends ConsumerState<EngineeringTransactionsPage> {
  String _selectedBucket = 'all';

  static const _buckets = <(String, String, String)>[
    ('all', 'الكل', 'All'),
    ('pending', 'بانتظار الرد', 'Pending'),
    ('quoted', 'عروض الأسعار', 'Quoted'),
    ('negotiating', 'قيد التفاوض', 'Negotiating'),
    ('awaiting_agreement', 'بانتظار الاتفاق', 'Awaiting Agreement'),
    ('in_progress', 'قيد التنفيذ', 'In Progress'),
    ('completed', 'مكتملة', 'Completed'),
    ('cancelled', 'ملغاة', 'Cancelled'),
    ('disputed', 'بها نزاع', 'Disputed'),
  ];

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final txAsync = ref.watch(engineeringTransactionsProvider(_selectedBucket));

    return Scaffold(
      key: const Key('engineering_transactions_page'),
      backgroundColor: ServicesDarkTokens.canvas,
      drawer: const ServicesDrawer(),
      appBar: AppBar(
        backgroundColor: ServicesDarkTokens.surface,
        foregroundColor: ServicesDarkTokens.textPrimary,
        elevation: 0,
        title: Text(
          isArabic ? 'سجل التعاملات الهندسية' : 'Engineering Transactions',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 50,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                itemCount: _buckets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final (id, ar, en) = _buckets[idx];
                  final selected = id == _selectedBucket;
                  return ChoiceChip(
                    key: Key('eng_tx_bucket_$id'),
                    label: Text(isArabic ? ar : en),
                    selected: selected,
                    selectedColor: ServicesDarkTokens.amber,
                    backgroundColor: ServicesDarkTokens.surface,
                    labelStyle: TextStyle(
                      color: selected
                          ? Colors.black
                          : ServicesDarkTokens.textPrimary,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setState(() => _selectedBucket = id),
                  );
                },
              ),
            ),
            Expanded(
              child: txAsync.when(
                loading: () => ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: 3,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, _) => Container(
                    height: 96,
                    decoration: BoxDecoration(
                      color: ServicesDarkTokens.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: ServicesDarkTokens.border),
                    ),
                  ),
                ),
                error: (_, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isArabic
                            ? 'تعذر تحميل التعاملات الهندسية'
                            : 'Failed to load engineering transactions',
                        style: const TextStyle(
                          color: ServicesDarkTokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        key: const Key('eng_tx_retry_btn'),
                        onPressed: () => ref.invalidate(
                          engineeringTransactionsProvider(_selectedBucket),
                        ),
                        child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                      ),
                    ],
                  ),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.receipt_long_outlined,
                              size: 46,
                              color: ServicesDarkTokens.textSecondary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              isArabic
                                  ? 'لا توجد تعاملات هندسية في هذه الحالة حالياً'
                                  : 'No engineering transactions in this status',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: ServicesDarkTokens.textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    color: ServicesDarkTokens.amber,
                    onRefresh: () async => ref.invalidate(
                      engineeringTransactionsProvider(_selectedBucket),
                    ),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) => _TransactionCard(
                        item: items[index],
                        isArabic: isArabic,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final EngineeringTransactionSummaryEntity item;
  final bool isArabic;

  const _TransactionCard({required this.item, required this.isArabic});

  @override
  Widget build(BuildContext context) {
    final shortId = item.id.length > 8 ? item.id.substring(0, 8) : item.id;
    return InkWell(
      key: Key('eng_tx_card_${item.id}'),
      borderRadius: BorderRadius.circular(14),
      onTap: () => context.push(RouteNames.transactionDetailFor(item.id)),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: ServicesDarkTokens.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: item.isDisputed
                ? const Color(0xFFEF4444)
                : ServicesDarkTokens.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    isArabic ? 'تعامل هندسي #$shortId' : 'Transaction #$shortId',
                    style: const TextStyle(
                      color: ServicesDarkTokens.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: ServicesDarkTokens.amber.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    item.currentStatus,
                    style: const TextStyle(
                      color: ServicesDarkTokens.amber,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 10,
              runSpacing: 4,
              children: [
                if (item.agreedAmount != null)
                  Text(
                    '${item.agreedAmount!.toStringAsFixed(0)} ${item.currency}',
                    style: const TextStyle(
                      color: ServicesDarkTokens.amber,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                if (item.paymentStatus != null)
                  Text(
                    isArabic
                        ? 'الدفع: ${item.paymentStatus}'
                        : 'Payment: ${item.paymentStatus}',
                    style: const TextStyle(
                      color: ServicesDarkTokens.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                if (item.agreementStatus != null)
                  Text(
                    isArabic
                        ? 'الاتفاق: ${item.agreementStatus}'
                        : 'Agreement: ${item.agreementStatus}',
                    style: const TextStyle(
                      color: ServicesDarkTokens.textSecondary,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
