import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/business_center/domain/entities/business_center_entities.dart';
import 'package:market_space/features/business_center/presentation/providers/business_center_overview_provider.dart';
import 'package:market_space/features/business_center/presentation/widgets/common/business_center_state_widgets.dart';

class BusinessCenterQuickActions extends ConsumerWidget {
  const BusinessCenterQuickActions({super.key});

  IconData _iconFor(String id) {
    switch (id) {
      case 'add_listing':
      case 'add_product':
      case 'add_service':
        return Icons.add_circle_outline_rounded;
      case 'manage_listings':
        return Icons.list_alt_rounded;
      case 'view_inquiries':
        return Icons.inbox_outlined;
      case 'view_analytics':
        return Icons.insights_rounded;
      default:
        return Icons.storefront_rounded;
    }
  }

  void _handleAction(BuildContext context, BusinessQuickActionEntity action) {
    final slug = action.sectionSlug ?? 'real-estate';
    switch (action.id) {
      case 'add_listing':
        context.push(RouteNames.createListingFor(slug, listingKind: 'sale'));
      case 'add_product':
        context.push(RouteNames.createListingFor(slug, listingKind: 'product'));
      case 'add_service':
        context.push(RouteNames.createListingFor(slug, listingKind: 'service'));
      case 'manage_listings':
        context.push('${RouteNames.sellerCenter}?tab=1');
      case 'view_inquiries':
        context.push(RouteNames.conversations);
      case 'manage_activities':
        context.push(RouteNames.myMemberships);
      case 'view_analytics':
        context.push('${RouteNames.sellerCenter}?tab=6');
      default:
        context.push(RouteNames.myMemberships);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final overviewAsync = ref.watch(businessCenterOverviewProvider);

    return BusinessCenterSectionShell(
      key: const Key('business_center_quick_actions'),
      title: isArabic ? 'إجراءات سريعة' : 'Quick Actions',
      icon: Icons.bolt_rounded,
      child: overviewAsync.when(
        loading: () => const BusinessCenterLoadingWidget(),
        error: (_, _) => BusinessCenterErrorWidget(
          message: isArabic
              ? 'تعذر تحميل الإجراءات المتاحة'
              : 'Could not load quick actions',
          onRetry: () => ref.invalidate(businessCenterOverviewProvider),
        ),
        data: (overview) {
          if (overview.quickActions.isEmpty) {
            return BusinessCenterEmptyWidget(
              icon: Icons.lock_outline_rounded,
              title: isArabic
                  ? 'لا توجد إجراءات مفعّلة بعد'
                  : 'No actions enabled yet',
            );
          }

          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: overview.quickActions.map((action) {
              return ActionChip(
                key: Key('quick_action_${action.id}'),
                avatar: Icon(_iconFor(action.id), size: 16),
                label: Text(
                  action.label(isArabic),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
                onPressed: () => _handleAction(context, action),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
