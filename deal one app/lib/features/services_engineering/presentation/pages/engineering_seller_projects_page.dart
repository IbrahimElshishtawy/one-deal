import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/services_engineering/presentation/navigation/engineering_navigation_config.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';
import 'package:market_space/features/transactions/application/transaction_center_providers.dart';

/// Seller "My Projects" screen linking accepted Engineering Services agreements
/// directly to the Transaction Center project execution flow.
class EngineeringSellerProjectsPage extends ConsumerStatefulWidget {
  final bool embeddedInShell;
  final VoidCallback? onOpenDrawer;

  const EngineeringSellerProjectsPage({
    super.key,
    this.embeddedInShell = false,
    this.onOpenDrawer,
  });

  @override
  ConsumerState<EngineeringSellerProjectsPage> createState() =>
      _EngineeringSellerProjectsPageState();
}

class _EngineeringSellerProjectsPageState
    extends ConsumerState<EngineeringSellerProjectsPage>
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
          isArabic ? 'مشاريعي الهندسية' : 'My Projects',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: requestsAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: ServicesDarkTokens.amber),
          ),
          error: (err, _) => Center(
            child: ElevatedButton(
              onPressed: () => ref.invalidate(
                sellerIncomingRequestsProvider(
                  EngineeringNavigationConfig.sectionSlug,
                ),
              ),
              child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
            ),
          ),
          data: (allRequests) {
            final acceptedProjects =
                EngineeringNavigationConfig.filterEngineeringRequests(
                  allRequests,
                )
                    .where(
                      (req) =>
                          EngineeringNavigationConfig.classifySellerRequest(
                            req,
                          ) ==
                          EngineeringSellerRequestBucket.accepted,
                    )
                    .toList();

            if (acceptedProjects.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.architecture_rounded,
                        size: 44,
                        color: ServicesDarkTokens.textSecondary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isArabic
                            ? 'لا توجد مشاريع هندسية مقبولة حالياً'
                            : 'No accepted engineering projects yet',
                        style: const TextStyle(
                          color: ServicesDarkTokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.separated(
              key: const PageStorageKey<String>(
                'engineering_seller_projects_list',
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
              itemCount: acceptedProjects.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final project = acceptedProjects[index];
                return ListTile(
                  tileColor: ServicesDarkTokens.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: ServicesDarkTokens.border),
                  ),
                  leading: const Icon(
                    Icons.architecture_rounded,
                    color: ServicesDarkTokens.amber,
                  ),
                  title: Text(
                    project.title,
                    style: const TextStyle(
                      color: ServicesDarkTokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '#${project.reference}',
                    style: const TextStyle(
                      color: ServicesDarkTokens.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: ServicesDarkTokens.textSecondary,
                  ),
                  onTap: () => context.push(
                    RouteNames.engineeringProjectDetailFor(project.id),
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
