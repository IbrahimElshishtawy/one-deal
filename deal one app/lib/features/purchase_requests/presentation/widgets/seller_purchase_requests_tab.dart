import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/purchase_requests/application/providers/purchase_requests_providers.dart';
import 'package:market_space/features/purchase_requests/domain/entities/purchase_request_entity.dart';

class SellerPurchaseRequestsTab extends ConsumerWidget {
  const SellerPurchaseRequestsTab({super.key});

  Future<void> _promptReject(
    BuildContext context,
    WidgetRef ref,
    PurchaseRequestEntity req,
  ) async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isArabic ? 'رفض طلب الشراء' : 'Reject Purchase Request'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: isArabic ? 'سبب الرفض (اختياري)' : 'Reason (optional)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isArabic ? 'تأكيد الرفض' : 'Reject'),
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
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final state = ref.watch(sellerPurchaseRequestsProvider);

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
                      ref.read(sellerPurchaseRequestsProvider.notifier).load(),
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
                ref.read(sellerPurchaseRequestsProvider.notifier).load(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 60),
                Icon(
                  Icons.inbox_outlined,
                  size: 52,
                  color: AppColors.textMutedOf(context),
                ),
                const SizedBox(height: 12),
                Text(
                  isArabic
                      ? 'لا توجد طلبات شراء واردة'
                      : 'No incoming purchase requests',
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
              ref.read(sellerPurchaseRequestsProvider.notifier).load(),
          child: ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) {
              final req = items[index];
              final statusColor = req.status.color();
              return Container(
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
                      '${req.reference} • ${req.buyerName ?? ''} • ${req.totalAmount.toStringAsFixed(0)} ${req.currency}',
                      style: TextStyle(
                        color: AppColors.textMutedOf(context),
                        fontSize: 12.5,
                      ),
                    ),
                    if (req.buyerNotes != null &&
                        req.buyerNotes!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        isArabic
                            ? 'ملاحظة المشتري: ${req.buyerNotes}'
                            : 'Buyer note: ${req.buyerNotes}',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ],
                    if (req.status.isActive) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (req.status.canSellerConfirm)
                            ElevatedButton(
                              onPressed: () => ref
                                  .read(sellerPurchaseRequestsProvider.notifier)
                                  .respond(
                                    requestId: req.id,
                                    action: 'CONFIRM',
                                  ),
                              child: Text(isArabic ? 'قبول' : 'Accept'),
                            ),
                          if (req.status.canSellerComplete)
                            OutlinedButton(
                              onPressed: () => ref
                                  .read(sellerPurchaseRequestsProvider.notifier)
                                  .respond(
                                    requestId: req.id,
                                    action: 'COMPLETE',
                                  ),
                              child: Text(isArabic ? 'إتمام' : 'Complete'),
                            ),
                          if (req.status.canSellerReject)
                            TextButton(
                              onPressed: () =>
                                  _promptReject(context, ref, req),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.errorOf(context),
                              ),
                              child: Text(isArabic ? 'رفض' : 'Reject'),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
