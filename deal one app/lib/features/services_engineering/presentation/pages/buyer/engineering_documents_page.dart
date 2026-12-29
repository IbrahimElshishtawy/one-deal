import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Unified Engineering Document Center (Phase 3).
///
/// Aggregates Agreements, Approved Quotes, and Payment Receipts from existing
/// Transaction Center tables via `/api/v1/engineering-services/documents`.
class EngineeringDocumentsPage extends ConsumerStatefulWidget {
  const EngineeringDocumentsPage({super.key});

  @override
  ConsumerState<EngineeringDocumentsPage> createState() =>
      _EngineeringDocumentsPageState();
}

class _EngineeringDocumentsPageState
    extends ConsumerState<EngineeringDocumentsPage> {
  String _selectedCategory = 'all';

  static const _categories = <(String, String, String)>[
    ('all', 'الكل', 'All'),
    ('agreement', 'الاتفاقات والعقود', 'Agreements'),
    ('quote', 'عروض الأسعار', 'Quotes'),
    ('payment', 'الفواتير والإيصالات', 'Payments'),
  ];

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final docsAsync = ref.watch(engineeringDocumentsProvider(_selectedCategory));

    return Scaffold(
      key: const Key('engineering_documents_page'),
      backgroundColor: ServicesDarkTokens.canvas,
      drawer: const ServicesDrawer(),
      appBar: AppBar(
        backgroundColor: ServicesDarkTokens.surface,
        foregroundColor: ServicesDarkTokens.textPrimary,
        elevation: 0,
        title: Text(
          isArabic ? 'الاتفاقات والمستندات' : 'Agreements & Documents',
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
                itemCount: _categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final (id, ar, en) = _categories[idx];
                  final selected = id == _selectedCategory;
                  return ChoiceChip(
                    key: Key('eng_doc_cat_$id'),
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
                    onSelected: (_) => setState(() => _selectedCategory = id),
                  );
                },
              ),
            ),
            Expanded(
              child: docsAsync.when(
                loading: () => ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: 3,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, _) => Container(
                    height: 84,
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
                            ? 'تعذر تحميل المستندات'
                            : 'Failed to load documents',
                        style: const TextStyle(
                          color: ServicesDarkTokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        key: const Key('eng_docs_retry_btn'),
                        onPressed: () => ref.invalidate(
                          engineeringDocumentsProvider(_selectedCategory),
                        ),
                        child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                      ),
                    ],
                  ),
                ),
                data: (docs) {
                  if (docs.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.description_outlined,
                              size: 46,
                              color: ServicesDarkTokens.textSecondary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              isArabic
                                  ? 'لا توجد مستندات في هذا التصنيف حالياً'
                                  : 'No documents in this category yet',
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
                      engineeringDocumentsProvider(_selectedCategory),
                    ),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: docs.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final doc = docs[index];
                        return InkWell(
                          key: Key('eng_doc_card_${doc.id}'),
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => context.push(
                            RouteNames.transactionDetailFor(doc.transactionId),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: ServicesDarkTokens.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: ServicesDarkTokens.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  doc.category == 'agreement'
                                      ? Icons.gavel_outlined
                                      : doc.category == 'payment'
                                          ? Icons.receipt_outlined
                                          : Icons.request_quote_outlined,
                                  color: ServicesDarkTokens.amber,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        doc.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: ServicesDarkTokens.textPrimary,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${doc.status} • v${doc.versionNumber} • ${doc.amount.toStringAsFixed(0)} ${doc.currency}',
                                        style: const TextStyle(
                                          color:
                                              ServicesDarkTokens.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: ServicesDarkTokens.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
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
