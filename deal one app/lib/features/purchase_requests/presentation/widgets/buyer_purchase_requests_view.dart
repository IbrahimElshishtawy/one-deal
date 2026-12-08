import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_navigation_shell.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/purchase_requests/application/providers/purchase_requests_providers.dart';

class BuyerPurchaseRequestsView extends ConsumerWidget {
  const BuyerPurchaseRequestsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final state = ref.watch(buyerPurchaseRequestsProvider);

    return state.when(
      loading: () => const Center(child: CircularProgressIndicator.adaptive()),
      error: (err, _) {
        final presented = ErrorPresenter.present(err, isArabic: isArabic);
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(presented.message, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () =>
                      ref.read(buyerPurchaseRequestsProvider.notifier).load(),
                  child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                ),
              ],
            ),
          ),
        );
      },
      data: (items) {
        if (items.isEmpty) {
          return RefreshIndicator(
            onRefresh: () =>
                ref.read(buyerPurchaseRequestsProvider.notifier).load(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 60),
                Icon(
                  Icons.shopping_bag_outlined,
                  size: 52,
                  color: AppColors.textMutedOf(context),
                ),
                const SizedBox(height: 12),
                Text(
                  isArabic
                      ? 'لا توجد طلبات شراء حالياً'
                      : 'No purchase requests yet',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () =>
              ref.read(buyerPurchaseRequestsProvider.notifier).load(),
          child: ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) {
              final req = items[index];
              final statusColor = req.status.color();
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => DealOneNavigationShellScope.pushListingDetail(
                  context,
                  req.listingId,
                ),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceOf(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderOf(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              req.listingTitle ?? req.reference,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              req.status.label(isArabic),
                              style: TextStyle(
                                color: statusColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${req.reference} • ${req.quantity} × ${req.unitPrice.toStringAsFixed(0)} ${req.currency}',
                        style: TextStyle(
                          color: AppColors.textMutedOf(context),
                          fontSize: 12.5,
                        ),
                      ),
                      if (req.sellerNotes != null &&
                          req.sellerNotes!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          isArabic
                              ? 'ملاحظة البائع: ${req.sellerNotes}'
                              : 'Seller note: ${req.sellerNotes}',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ],
                      if (req.rejectionReason != null &&
                          req.rejectionReason!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          isArabic
                              ? 'سبب الرفض: ${req.rejectionReason}'
                              : 'Rejection reason: ${req.rejectionReason}',
                          style: TextStyle(
                            color: AppColors.errorOf(context),
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                      if (req.status.canBuyerCancel) ...[
                        const SizedBox(height: 10),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: OutlinedButton(
                            onPressed: () async {
                              await ref
                                  .read(buyerPurchaseRequestsProvider.notifier)
                                  .cancelRequest(requestId: req.id);
                            },
                            child: Text(
                              isArabic ? 'إلغاء الطلب' : 'Cancel Request',
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
