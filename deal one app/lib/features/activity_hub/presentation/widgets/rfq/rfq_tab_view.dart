import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/app/app_localization.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/activity_hub/application/providers/activity_hub_provider.dart';
import 'package:market_space/features/activity_hub/application/providers/rfq_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/activity_hub/domain/entities/rfq_entity.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/rfq/rfq_create_sheet.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/rfq/rfq_empty_state.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/rfq/rfq_request_card.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_action_button.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_backend_notice_banner.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_error_widget.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_loading_widget.dart';

class RfqTabView extends ConsumerWidget {
  const RfqTabView({super.key});

  bool _matchesStatus(RfqStatus status, ActivityStatusFilter filter) {
    switch (filter) {
      case ActivityStatusFilter.all:
        return true;
      case ActivityStatusFilter.active:
        return status == RfqStatus.draft ||
            status == RfqStatus.submitted ||
            status == RfqStatus.underReview ||
            status == RfqStatus.quoted;
      case ActivityStatusFilter.completed:
        return status == RfqStatus.accepted;
      case ActivityStatusFilter.cancelled:
        return status == RfqStatus.rejected || status == RfqStatus.closed;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalization.of(context);
    final roleMode = ref.watch(effectiveActivityRoleProvider);
    final isSeller = roleMode == ActivityHubRoleMode.seller;
    final state = isSeller ? ref.watch(sellerRfqProvider) : ref.watch(rfqProvider);
    final query = ref
        .watch(activityHubControllerProvider.select((s) => s.searchQuery))
        .trim()
        .toLowerCase();
    final statusFilter = ref.watch(
      activityHubControllerProvider.select((s) => s.statusFilter),
    );
    final hPad = context.horizontalScreenPadding;

    Future<void> refresh() => isSeller
        ? ref.read(sellerRfqProvider.notifier).loadRfqs(refresh: true)
        : ref.read(rfqProvider.notifier).loadRfqs(refresh: true);

    return Column(
      children: [
        if (!state.isBackendSupported)
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 0),
            child: ActivityBackendNoticeBanner(
              message: l10n.rfqBackendUnavailableNotice,
            ),
          ),
        Expanded(
          child: state.items.when(
            loading: () => const ActivityLoadingWidget(),
            error: (err, _) => ActivityErrorWidget(
              error: err,
              onRetry: () => isSeller
                  ? ref.read(sellerRfqProvider.notifier).loadRfqs()
                  : ref.read(rfqProvider.notifier).loadRfqs(),
            ),
            data: (rfqs) {
              final filtered = rfqs.where((r) {
                if (!_matchesStatus(r.status, statusFilter)) return false;
                if (query.isNotEmpty) {
                  return r.title.toLowerCase().contains(query) ||
                      r.referenceNumber.toLowerCase().contains(query) ||
                      r.materialsSummary.toLowerCase().contains(query) ||
                      r.deliveryLocation.toLowerCase().contains(query);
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
                      RfqEmptyState(
                        isSellerMode: isSeller,
                        isFiltered: isFiltered && rfqs.isNotEmpty,
                        onCreateTap: isSeller
                            ? null
                            : () => RfqCreateSheet.show(context),
                        onResetFilters: () => ref
                            .read(activityHubControllerProvider.notifier)
                            .resetFilters(),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: refresh,
                child: ListView.separated(
                  padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 20),
                  itemCount: filtered.length + (isSeller ? 0 : 1),
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    if (!isSeller && index == 0) {
                      return Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: ActivityActionButton(
                          label: l10n.rfqCreateAction,
                          icon: Icons.add_rounded,
                          onPressed: () => RfqCreateSheet.show(context),
                        ),
                      );
                    }
                    final rfq = filtered[isSeller ? index : index - 1];
                    return RfqRequestCard(
                      rfq: rfq,
                      onAcceptQuotation: isSeller
                          ? null
                          : (qId) => ref
                                .read(rfqProvider.notifier)
                                .acceptQuotation(rfq.id, qId),
                      onRejectQuotation: isSeller
                          ? null
                          : (qId) => ref
                                .read(rfqProvider.notifier)
                                .rejectQuotation(rfq.id, qId),
                      onChatTap: () => context.push(RouteNames.conversations),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
