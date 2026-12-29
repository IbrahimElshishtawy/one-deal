import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/services_engineering/presentation/navigation/engineering_navigation_config.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';
import 'package:market_space/features/transactions/application/transaction_center_providers.dart';
import 'package:market_space/features/transactions/domain/entities/transaction_center_entities.dart';

/// Buyer "My Requests" hub for Engineering Services.
///
/// Displays all 8 lifecycle stages:
/// New Requests, Awaiting Quotes, Received Quotes, Negotiations,
/// Pending Approval, Accepted / In Progress, Completed, Cancelled.
/// Backed by real [myBuyerRequestsProvider] strictly scoped to `services`.
class EngineeringBuyerRequestsPage extends ConsumerStatefulWidget {
  final bool embeddedInShell;
  final VoidCallback? onOpenDrawer;

  const EngineeringBuyerRequestsPage({
    super.key,
    this.embeddedInShell = false,
    this.onOpenDrawer,
  });

  @override
  ConsumerState<EngineeringBuyerRequestsPage> createState() =>
      _EngineeringBuyerRequestsPageState();
}

class _EngineeringBuyerRequestsPageState
    extends ConsumerState<EngineeringBuyerRequestsPage>
    with AutomaticKeepAliveClientMixin {
  EngineeringBuyerRequestBucket _selectedBucket =
      EngineeringBuyerRequestBucket.newRequests;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final requestsAsync = ref.watch(myBuyerRequestsProvider);

    final body = Column(
      children: [
        // 8-status horizontal filter strip
        SizedBox(
          height: 50,
          child: ListView.separated(
            key: const PageStorageKey<String>(
              'engineering_buyer_requests_buckets',
            ),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: EngineeringBuyerRequestBucket.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final bucket = EngineeringBuyerRequestBucket.values[index];
              final selected = bucket == _selectedBucket;
              return ChoiceChip(
                key: Key('buyer_request_bucket_${bucket.id}'),
                label: Text(bucket.localizedLabel(isArabic)),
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
                side: BorderSide(
                  color: selected
                      ? ServicesDarkTokens.amber
                      : ServicesDarkTokens.border,
                ),
                onSelected: (_) => setState(() => _selectedBucket = bucket),
              );
            },
          ),
        ),
        Expanded(
          child: requestsAsync.when(
            loading: () => ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: 4,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, _) => Container(
                height: 104,
                decoration: BoxDecoration(
                  color: ServicesDarkTokens.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: ServicesDarkTokens.border),
                ),
              ),
            ),
            error: (err, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isArabic
                          ? 'تعذر تحميل طلبات الخدمات الهندسية'
                          : 'Failed to load engineering requests',
                      style: const TextStyle(
                        color: ServicesDarkTokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => ref.invalidate(myBuyerRequestsProvider),
                      child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                    ),
                  ],
                ),
              ),
            ),
            data: (allRequests) {
              final engineeringOnly =
                  EngineeringNavigationConfig.filterEngineeringRequests(
                    allRequests,
                  );
              final filtered = engineeringOnly
                  .where(
                    (req) =>
                        EngineeringNavigationConfig.classifyBuyerRequest(req) ==
                        _selectedBucket,
                  )
                  .toList();

              if (filtered.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.receipt_long_outlined,
                          size: 44,
                          color: ServicesDarkTokens.textSecondary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          isArabic
                              ? 'لا توجد طلبات في "${_selectedBucket.labelAr}" حالياً'
                              : 'No requests in "${_selectedBucket.labelEn}" yet',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: ServicesDarkTokens.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: () => context.push(
                            '${RouteNames.buyerTransactionCenter}?section=services',
                          ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(
                            isArabic
                                ? 'إنشاء طلب خدمة هندسية'
                                : 'Create Engineering Request',
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return RefreshIndicator(
                color: ServicesDarkTokens.amber,
                onRefresh: () async => ref.invalidate(myBuyerRequestsProvider),
                child: ListView.separated(
                  key: PageStorageKey<String>(
                    'engineering_buyer_requests_list_${_selectedBucket.id}',
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => _BuyerRequestCard(
                    request: filtered[index],
                    bucket: _selectedBucket,
                    isArabic: isArabic,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: ServicesDarkTokens.canvas,
      drawer: widget.embeddedInShell ? null : const ServicesDrawer(),
      appBar: AppBar(
        backgroundColor: ServicesDarkTokens.surface,
        foregroundColor: ServicesDarkTokens.textPrimary,
        elevation: 0,
        leading: widget.onOpenDrawer != null
            ? IconButton(
                icon: const Icon(Icons.menu_rounded),
                onPressed: widget.onOpenDrawer,
              )
            : null,
        title: Text(
          isArabic ? 'طلباتي الهندسية' : 'My Requests',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          IconButton(
            tooltip: isArabic ? 'مركز المعاملات' : 'Transaction Center',
            icon: const Icon(Icons.account_balance_wallet_outlined),
            onPressed: () => context.push(
              '${RouteNames.buyerTransactionCenter}?section=services',
            ),
          ),
        ],
      ),
      body: SafeArea(bottom: false, child: body),
    );
  }
}

class _BuyerRequestCard extends StatelessWidget {
  final BuyerRequestEntity request;
  final EngineeringBuyerRequestBucket bucket;
  final bool isArabic;

  const _BuyerRequestCard({
    required this.request,
    required this.bucket,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final isProjectStage =
        bucket == EngineeringBuyerRequestBucket.accepted ||
        bucket == EngineeringBuyerRequestBucket.inProgress ||
        bucket == EngineeringBuyerRequestBucket.completed;

    return Container(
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
                  request.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ServicesDarkTokens.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: ServicesDarkTokens.amber.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  bucket.localizedLabel(isArabic),
                  style: const TextStyle(
                    color: ServicesDarkTokens.amber,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (request.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              request.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: ServicesDarkTokens.textSecondary,
                fontSize: 12.5,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '#${request.reference}',
                style: const TextStyle(
                  color: ServicesDarkTokens.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () {
                  if (isProjectStage) {
                    context.push(
                      RouteNames.engineeringProjectDetailFor(request.id),
                    );
                  } else {
                    context.push(
                      RouteNames.engineeringQuoteDetailFor(request.id),
                    );
                  }
                },
                icon: Icon(
                  isProjectStage
                      ? Icons.architecture_rounded
                      : Icons.request_quote_outlined,
                  size: 16,
                ),
                label: Text(
                  isProjectStage
                      ? (isArabic ? 'فتح المشروع' : 'Open Project')
                      : (isArabic
                            ? 'عروض الأسعار (${request.offersCount})'
                            : 'Quotes (${request.offersCount})'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
