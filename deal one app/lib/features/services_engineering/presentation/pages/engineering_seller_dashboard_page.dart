import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/services_engineering/presentation/navigation/engineering_navigation_config.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';
import 'package:market_space/features/transactions/application/transaction_center_providers.dart';

/// Seller Dashboard for Engineering Services providers.
class EngineeringSellerDashboardPage extends ConsumerStatefulWidget {
  final bool embeddedInShell;
  final VoidCallback? onOpenDrawer;

  const EngineeringSellerDashboardPage({
    super.key,
    this.embeddedInShell = false,
    this.onOpenDrawer,
  });

  @override
  ConsumerState<EngineeringSellerDashboardPage> createState() =>
      _EngineeringSellerDashboardPageState();
}

class _EngineeringSellerDashboardPageState
    extends ConsumerState<EngineeringSellerDashboardPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final requestsAsync = ref.watch(
      sellerIncomingRequestsProvider(EngineeringNavigationConfig.sectionSlug),
    );

    final requests = EngineeringNavigationConfig.filterEngineeringRequests(
      requestsAsync.valueOrNull ?? const [],
    );
    final needsQuoteCount = requests
        .where(
          (r) =>
              EngineeringNavigationConfig.classifySellerRequest(r) ==
                  EngineeringSellerRequestBucket.newRequests ||
              EngineeringNavigationConfig.classifySellerRequest(r) ==
                  EngineeringSellerRequestBucket.needsQuotation,
        )
        .length;
    final acceptedProjectsCount = requests
        .where(
          (r) =>
              EngineeringNavigationConfig.classifySellerRequest(r) ==
              EngineeringSellerRequestBucket.accepted,
        )
        .length;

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
          isArabic ? 'لوحة تحكم الخدمات الهندسية' : 'Engineering Dashboard',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          key: const PageStorageKey<String>('engineering_seller_dashboard'),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
          children: [
            Row(
              children: [
                Expanded(
                  child: _KpiTile(
                    label: isArabic ? 'طلبات تحتاج تسعير' : 'Needs Quotation',
                    value: '$needsQuoteCount',
                    icon: Icons.request_quote_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _KpiTile(
                    label: isArabic ? 'مشاريع نشطة' : 'Active Projects',
                    value: '$acceptedProjectsCount',
                    icon: Icons.architecture_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => context.push(
                RouteNames.createListingFor(
                  EngineeringNavigationConfig.sectionSlug,
                  listingKind: 'service',
                ),
              ),
              icon: const Icon(Icons.add_rounded),
              label: Text(
                isArabic ? 'إضافة خدمة هندسية جديدة' : 'Add Engineering Service',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _KpiTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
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
          Icon(icon, color: ServicesDarkTokens.amber, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: ServicesDarkTokens.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: ServicesDarkTokens.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
