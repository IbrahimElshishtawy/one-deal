import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Engineering Disputes Center (Phase 7).
///
/// Backed by `/api/v1/engineering-services/disputes` (reusing existing
/// `TransactionDispute` strictly scoped to `sectionSlug = services`).
class EngineeringDisputesPage extends ConsumerWidget {
  const EngineeringDisputesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final disputesAsync = ref.watch(engineeringDisputesProvider);

    return Scaffold(
      key: const Key('engineering_disputes_page'),
      backgroundColor: ServicesDarkTokens.canvas,
      drawer: const ServicesDrawer(),
      appBar: AppBar(
        backgroundColor: ServicesDarkTokens.surface,
        foregroundColor: ServicesDarkTokens.textPrimary,
        elevation: 0,
        title: Text(
          isArabic ? 'النزاعات والشكاوى الهندسية' : 'Engineering Disputes',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: disputesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: ElevatedButton(
              onPressed: () => ref.invalidate(engineeringDisputesProvider),
              child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
            ),
          ),
          data: (disputes) {
            if (disputes.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.gavel_rounded,
                        size: 46,
                        color: ServicesDarkTokens.textSecondary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isArabic
                            ? 'لا توجد نزاعات مسجلة على تعاملاتك الهندسية'
                            : 'No disputes on your engineering transactions',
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

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: disputes.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, idx) {
                final d = disputes[idx];
                return InkWell(
                  key: Key('eng_dispute_card_${d.id}'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => context.push(
                    RouteNames.transactionDetailFor(d.transactionId),
                  ),
                  child: Container(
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
                                '${d.reference} • ${d.category}',
                                style: const TextStyle(
                                  color: ServicesDarkTokens.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              d.status,
                              style: const TextStyle(
                                color: ServicesDarkTokens.amber,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          d.reason,
                          style: const TextStyle(
                            color: ServicesDarkTokens.textSecondary,
                            fontSize: 13,
                          ),
                        ),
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
}
