import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/services_engineering/presentation/navigation/engineering_navigation_config.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';
import 'package:market_space/features/transactions/application/transaction_center_providers.dart';
import 'package:market_space/features/transactions/domain/entities/transaction_center_entities.dart';

/// Seller "Requests" primary work hub for Engineering Services.
///
/// Displays all 6 seller stages:
/// New Requests, Needs Quotation, Submitted Quotes,
/// Negotiations, Accepted, Rejected / Expired.
/// Backed by real [sellerIncomingRequestsProvider] strictly scoped to `services`.
class EngineeringSellerRequestsPage extends ConsumerStatefulWidget {
  final bool embeddedInShell;
  final VoidCallback? onOpenDrawer;

  const EngineeringSellerRequestsPage({
    super.key,
    this.embeddedInShell = false,
    this.onOpenDrawer,
  });

  @override
  ConsumerState<EngineeringSellerRequestsPage> createState() =>
      _EngineeringSellerRequestsPageState();
}

class _EngineeringSellerRequestsPageState
    extends ConsumerState<EngineeringSellerRequestsPage>
    with AutomaticKeepAliveClientMixin {
  EngineeringSellerRequestBucket _selectedBucket =
      EngineeringSellerRequestBucket.newRequests;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final requestsAsync = ref.watch(
      sellerIncomingRequestsProvider(EngineeringNavigationConfig.sectionSlug),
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
          isArabic ? 'طلبات الخدمات الواردة' : 'Requests',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          IconButton(
            tooltip: isArabic ? 'مركز معاملات البائع' : 'Seller Transactions',
            icon: const Icon(Icons.business_center_outlined),
            onPressed: () => context.push(RouteNames.sellerTransactionCenter),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SizedBox(
              height: 50,
              child: ListView.separated(
                key: const PageStorageKey<String>(
                  'engineering_seller_requests_buckets',
                ),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                itemCount: EngineeringSellerRequestBucket.values.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final bucket = EngineeringSellerRequestBucket.values[index];
                  final selected = bucket == _selectedBucket;
                  return ChoiceChip(
                    key: Key('seller_request_bucket_${bucket.id}'),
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
                loading: () => const Center(
                  child: CircularProgressIndicator(
                    color: ServicesDarkTokens.amber,
                  ),
                ),
                error: (err, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isArabic
                            ? 'تعذر تحميل الطلبات الواردة'
                            : 'Failed to load incoming requests',
                        style: const TextStyle(
                          color: ServicesDarkTokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () => ref.invalidate(
                          sellerIncomingRequestsProvider(
                            EngineeringNavigationConfig.sectionSlug,
                          ),
                        ),
                        child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                      ),
                    ],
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
                            EngineeringNavigationConfig.classifySellerRequest(
                              req,
                            ) ==
                            _selectedBucket,
                      )
                      .toList();

                  if (filtered.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          isArabic
                              ? 'لا توجد طلبات في "${_selectedBucket.labelAr}" حالياً'
                              : 'No requests in "${_selectedBucket.labelEn}" yet',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: ServicesDarkTokens.textSecondary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    color: ServicesDarkTokens.amber,
                    onRefresh: () async => ref.invalidate(
                      sellerIncomingRequestsProvider(
                        EngineeringNavigationConfig.sectionSlug,
                      ),
                    ),
                    child: ListView.separated(
                      key: PageStorageKey<String>(
                        'engineering_seller_requests_list_${_selectedBucket.id}',
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => _SellerRequestCard(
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
        ),
      ),
    );
  }
}

class _SellerRequestCard extends StatelessWidget {
  final BuyerRequestEntity request;
  final EngineeringSellerRequestBucket bucket;
  final bool isArabic;

  const _SellerRequestCard({
    required this.request,
    required this.bucket,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final isAccepted = bucket == EngineeringSellerRequestBucket.accepted;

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
              FilledButton.tonalIcon(
                onPressed: () {
                  if (isAccepted) {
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
                  isAccepted
                      ? Icons.architecture_rounded
                      : Icons.request_quote_outlined,
                  size: 16,
                ),
                label: Text(
                  isAccepted
                      ? (isArabic ? 'إدارة المشروع' : 'Manage Project')
                      : (isArabic ? 'تقديم / مراجعة عرض' : 'Quote / Negotiate'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
