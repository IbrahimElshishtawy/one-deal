import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/navigation/presentation/widgets/deal_one_navigation_shell.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/activity_hub/application/providers/activity_hub_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/activity_hub/presentation/theme/activity_hub_theme.dart';
import 'package:market_space/features/activity_hub/presentation/utils/activity_hub_l10n.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_action_button.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_empty_widget.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_error_widget.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_loading_widget.dart';
import 'package:market_space/features/purchase_requests/application/providers/purchase_requests_providers.dart';
import 'package:market_space/features/purchase_requests/domain/entities/purchase_request_entity.dart';

/// Compact Action-First Negotiations & Purchase Requests tab view.
///
/// Switches cleanly between Buyer (`buyerPurchaseRequestsProvider`) and Seller
/// (`sellerPurchaseRequestsProvider`) data and actions based on [effectiveActivityRoleProvider].
class NegotiationsTabView extends ConsumerWidget {
  const NegotiationsTabView({super.key});

  bool _matchesStatus(
    PurchaseRequestStatus status,
    ActivityStatusFilter filter,
  ) {
    switch (filter) {
      case ActivityStatusFilter.all:
        return true;
      case ActivityStatusFilter.active:
        return status.isActive;
      case ActivityStatusFilter.completed:
        return status == PurchaseRequestStatus.completed;
      case ActivityStatusFilter.cancelled:
        return status == PurchaseRequestStatus.cancelled ||
            status == PurchaseRequestStatus.rejected;
    }
  }

  Future<void> _promptSellerReject(
    BuildContext context,
    WidgetRef ref,
    PurchaseRequestEntity req,
  ) async {
    final ar = ActivityHubL10n.isArabic(context);
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ar ? 'رفض الطلب' : 'Reject Request'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: ar ? 'سبب الرفض (اختياري)' : 'Reason (optional)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ar ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ar ? 'تأكيد الرفض' : 'Reject'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(sellerPurchaseRequestsProvider.notifier)
          .respond(
            requestId: req.id,
            action: 'REJECT',
            rejectionReason: controller.text,
          );
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ar = ActivityHubL10n.isArabic(context);
    final roleMode = ref.watch(effectiveActivityRoleProvider);
    final isSeller = roleMode == ActivityHubRoleMode.seller;
    final state = isSeller
        ? ref.watch(sellerPurchaseRequestsProvider)
        : ref.watch(buyerPurchaseRequestsProvider);
    final query = ref
        .watch(activityHubControllerProvider.select((s) => s.searchQuery))
        .trim()
        .toLowerCase();
    final statusFilter = ref.watch(
      activityHubControllerProvider.select((s) => s.statusFilter),
    );
    final hPad = context.horizontalScreenPadding;

    Future<void> refresh() => isSeller
        ? ref.read(sellerPurchaseRequestsProvider.notifier).load()
        : ref.read(buyerPurchaseRequestsProvider.notifier).load();

    return state.when(
      loading: () => const ActivityLoadingWidget(),
      error: (err, _) => ActivityErrorWidget(error: err, onRetry: refresh),
      data: (items) {
        final filtered = items.where((req) {
          if (!_matchesStatus(req.status, statusFilter)) return false;
          if (query.isNotEmpty) {
            return req.reference.toLowerCase().contains(query) ||
                (req.listingTitle?.toLowerCase().contains(query) ?? false) ||
                (req.buyerName?.toLowerCase().contains(query) ?? false) ||
                (req.sellerAccountName?.toLowerCase().contains(query) ?? false);
          }
          return true;
        }).toList();

        final isFiltered =
            query.isNotEmpty || statusFilter != ActivityStatusFilter.all;

        if (filtered.isEmpty) {
          return RefreshIndicator(
            onRefresh: refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 36),
                if (isFiltered && items.isNotEmpty)
                  ActivityEmptyWidget(
                    title: ActivityHubL10n.noMatchingResultsTitle(context),
                    message: ActivityHubL10n.noMatchingResultsMessage(context),
                    icon: Icons.search_off_rounded,
                    actionLabel: ActivityHubL10n.resetFiltersLabel(context),
                    onActionTap: () => ref
                        .read(activityHubControllerProvider.notifier)
                        .resetFilters(),
                  )
                else
                  ActivityEmptyWidget(
                    title: isSeller
                        ? (ar
                              ? 'لا توجد مفاوضات واردة حالياً'
                              : 'No incoming negotiations yet')
                        : (ar
                              ? 'لا توجد مفاوضات حالياً'
                              : 'No negotiations yet'),
                    message: isSeller
                        ? (ar
                              ? 'ستظهر هنا طلبات الشراء والمفاوضات من المشترين.'
                              : 'Incoming buyer purchase requests will appear here.')
                        : (ar
                              ? 'تابع طلبات الشراء والمفاوضات مع البائعين هنا.'
                              : 'Track your purchase requests and negotiations here.'),
                    icon: Icons.handshake_outlined,
                    actionLabel: isSeller
                        ? null
                        : (ar ? 'تصفح العروض' : 'Browse Offers'),
                    onActionTap: isSeller
                        ? null
                        : () => context.go(RouteNames.root),
                  ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: refresh,
          child: ListView.separated(
            padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 20),
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final req = filtered[index];
              return _NegotiationCard(
                request: req,
                isSeller: isSeller,
                onOpenListing: () =>
                    DealOneNavigationShellScope.pushListingDetail(
                      context,
                      req.listingId,
                    ),
                onChatTap: () => context.push(RouteNames.conversations),
                onBuyerCancel: !isSeller && req.status.canBuyerCancel
                    ? () => ref
                          .read(buyerPurchaseRequestsProvider.notifier)
                          .cancelRequest(requestId: req.id)
                    : null,
                onSellerConfirm: isSeller && req.status.canSellerConfirm
                    ? () => ref
                          .read(sellerPurchaseRequestsProvider.notifier)
                          .respond(requestId: req.id, action: 'CONFIRM')
                    : null,
                onSellerComplete: isSeller && req.status.canSellerComplete
                    ? () => ref
                          .read(sellerPurchaseRequestsProvider.notifier)
                          .respond(requestId: req.id, action: 'COMPLETE')
                    : null,
                onSellerReject: isSeller && req.status.canSellerReject
                    ? () => _promptSellerReject(context, ref, req)
                    : null,
              );
            },
          ),
        );
      },
    );
  }
}

class _NegotiationCard extends StatelessWidget {
  final PurchaseRequestEntity request;
  final bool isSeller;
  final VoidCallback onOpenListing;
  final VoidCallback onChatTap;
  final VoidCallback? onBuyerCancel;
  final VoidCallback? onSellerConfirm;
  final VoidCallback? onSellerComplete;
  final VoidCallback? onSellerReject;

  const _NegotiationCard({
    required this.request,
    required this.isSeller,
    required this.onOpenListing,
    required this.onChatTap,
    this.onBuyerCancel,
    this.onSellerConfirm,
    this.onSellerComplete,
    this.onSellerReject,
  });

  Color _statusColor(BuildContext context, PurchaseRequestStatus status) {
    switch (status) {
      case PurchaseRequestStatus.pendingSeller:
        return ActivityHubTheme.pendingOf(context);
      case PurchaseRequestStatus.confirmed:
      case PurchaseRequestStatus.completed:
        return ActivityHubTheme.successOf(context);
      case PurchaseRequestStatus.rejected:
      case PurchaseRequestStatus.cancelled:
        return ActivityHubTheme.errorOf(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = ActivityHubL10n.isArabic(context);
    final primaryText = ActivityHubTheme.textPrimaryOf(context);
    final secondaryText = ActivityHubTheme.textSecondaryOf(context);
    final borderColor = ActivityHubTheme.borderOf(context);
    final statusColor = _statusColor(context, request.status);
    final counterparty = isSeller
        ? request.buyerName
        : request.sellerAccountName;

    return Material(
      color: ActivityHubTheme.cardSurfaceOf(context),
      borderRadius: BorderRadius.circular(ActivityHubTheme.cardRadius),
      child: InkWell(
        onTap: onOpenListing,
        borderRadius: BorderRadius.circular(ActivityHubTheme.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(ActivityHubTheme.cardRadius),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Type • #Reference [Status]
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${ar ? 'مفاوضة' : 'Negotiation'} • #${request.reference}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: secondaryText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: ActivityHubTheme.statusTintOf(
                        context,
                        statusColor,
                      ),
                      borderRadius: BorderRadius.circular(
                        ActivityHubTheme.pillRadius,
                      ),
                    ),
                    child: Text(
                      request.status.label(ar),
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Main content
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: ActivityHubTheme.inputSurfaceOf(context),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: borderColor),
                    ),
                    child: Icon(
                      Icons.handshake_outlined,
                      size: 21,
                      color: secondaryText,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          request.listingTitle ?? request.reference,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: primaryText,
                          ),
                        ),
                        if (counterparty != null &&
                            counterparty.trim().isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            counterparty,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: secondaryText,
                            ),
                          ),
                        ],
                        const SizedBox(height: 5),
                        Text(
                          '${request.quantity} × ${ActivityHubL10n.formatPrice(request.unitPrice, currency: request.currency, isArabic: ar)}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: ActivityHubTheme.accent,
                          ),
                        ),
                        if (isSeller &&
                            request.buyerNotes != null &&
                            request.buyerNotes!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            ar
                                ? 'ملاحظة المشتري: ${request.buyerNotes}'
                                : 'Buyer note: ${request.buyerNotes}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: secondaryText,
                            ),
                          ),
                        ],
                        if (!isSeller &&
                            request.sellerNotes != null &&
                            request.sellerNotes!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            ar
                                ? 'ملاحظة البائع: ${request.sellerNotes}'
                                : 'Seller note: ${request.sellerNotes}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: secondaryText,
                            ),
                          ),
                        ],
                        if (request.rejectionReason != null &&
                            request.rejectionReason!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            ar
                                ? 'سبب الرفض: ${request.rejectionReason}'
                                : 'Rejection reason: ${request.rejectionReason}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: ActivityHubTheme.errorOf(context),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Divider(height: 1, color: borderColor),
              const SizedBox(height: 10),
              // Footer actions
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (isSeller && onSellerConfirm != null)
                    ActivityActionButton(
                      label: ar ? 'قبول' : 'Accept',
                      icon: Icons.check_rounded,
                      onPressed: onSellerConfirm,
                    ),
                  if (isSeller && onSellerComplete != null)
                    ActivityActionButton(
                      label: ar ? 'إتمام' : 'Complete',
                      icon: Icons.done_all_rounded,
                      isOutlined: onSellerConfirm != null,
                      onPressed: onSellerComplete,
                    ),
                  if (isSeller && onSellerReject != null)
                    ActivityActionButton(
                      label: ar ? 'رفض' : 'Reject',
                      icon: Icons.close_rounded,
                      isOutlined: true,
                      isDestructive: true,
                      onPressed: onSellerReject,
                    ),
                  if (!isSeller)
                    ActivityActionButton(
                      label: ar ? 'عرض الإعلان' : 'View Listing',
                      icon: Icons.open_in_new_rounded,
                      onPressed: onOpenListing,
                    ),
                  ActivityActionButton(
                    label: ActivityHubL10n.chatActionLabel(context),
                    icon: Icons.chat_bubble_outline_rounded,
                    isOutlined: true,
                    onPressed: onChatTap,
                  ),
                  if (!isSeller && onBuyerCancel != null)
                    ActivityActionButton(
                      label: ar ? 'إلغاء' : 'Cancel',
                      icon: Icons.cancel_outlined,
                      isOutlined: true,
                      isDestructive: true,
                      onPressed: onBuyerCancel,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
