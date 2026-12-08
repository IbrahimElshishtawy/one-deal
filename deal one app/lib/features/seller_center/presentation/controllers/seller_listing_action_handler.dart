import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/application/providers/seller_center_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/ad_performance_sheet.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/ad_rejection_sheet.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/delete_listing_confirmation_widget.dart';

/// Outcome of executing a seller listing action.
enum SellerListingActionOutcome { none, updated, deleted }

/// Centralized UI orchestration for seller listing actions.
///
/// - Shared by the My Listings tab and the Seller Listing Detail page so both
///   behave identically.
/// - Never mutates listing status locally: every state change goes through the
///   backend via [MyAdsController], which refreshes list + stats only after the
///   server confirms success.
class SellerListingActionHandler {
  final BuildContext context;
  final WidgetRef ref;

  const SellerListingActionHandler({required this.context, required this.ref});

  bool get _isArabic => Directionality.of(context) == TextDirection.rtl;

  Future<bool> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
    bool isDanger = false,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(_isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  isDanger ? DealOneTokens.dangerRed : DealOneTokens.navy,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return ok == true;
  }

  void _snack(String message, {bool isError = false}) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? DealOneTokens.dangerRed : DealOneTokens.successGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _sheet(Widget child) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: DealOneTokens.cardSurfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => child,
    );
  }

  Future<SellerListingActionOutcome> openEdit(
    SellerListingItemEntity ad, {
    bool resubmit = false,
  }) async {
    final saved = await context.push<bool>(
      RouteNames.sellerListingEditFor(ad.id, resubmit: resubmit),
    );
    return saved == true
        ? SellerListingActionOutcome.updated
        : SellerListingActionOutcome.none;
  }

  Future<SellerListingActionOutcome> handle(
    SellerListingItemEntity ad,
    MyAdAction action,
  ) async {
    final ar = _isArabic;
    final controller = ref.read(myAdsControllerProvider.notifier);

    try {
      switch (action) {
        case MyAdAction.viewDetails:
          await context.push(RouteNames.sellerListingDetailFor(ad.id));
          return SellerListingActionOutcome.none;

        case MyAdAction.previewPublic:
          // Public buyer view inside the Seller Center branch (keeps navigation stack).
          await context.push('${RouteNames.sellerCenter}/listings/${ad.id}');
          return SellerListingActionOutcome.none;

        case MyAdAction.viewPerformance:
          await _sheet(AdPerformanceSheet(ad: ad));
          return SellerListingActionOutcome.none;

        case MyAdAction.viewRejection:
          await _sheet(
            AdRejectionSheet(
              ad: ad,
              onEditAndResubmit: () {
                if (ad.isAdminSuspended) return;
                openEdit(ad, resubmit: true);
              },
            ),
          );
          return SellerListingActionOutcome.none;

        case MyAdAction.viewInterestedBuyers:
          await _sheet(_InterestedBuyersSheet(listing: ad));
          return SellerListingActionOutcome.none;

        case MyAdAction.edit:
          return await openEdit(ad);

        case MyAdAction.submitForReview:
          await controller.submitForModeration(ad.id);
          _snack(ar ? 'تم إرسال المنشور للمراجعة' : 'Submitted for review');
          return SellerListingActionOutcome.updated;

        case MyAdAction.pause:
          if (!await _confirm(
            title: ar ? 'إيقاف المنشور مؤقتاً' : 'Pause Listing',
            message: ar
                ? 'سيتم إخفاء "${ad.title}" من نتائج البحث العامة حتى تعيد تفعيله.'
                : '"${ad.title}" will be hidden from public results until you activate it again.',
            confirmLabel: ar ? 'إيقاف' : 'Pause',
          )) {
            return SellerListingActionOutcome.none;
          }
          await controller.pauseAd(ad.id);
          _snack(ar ? 'تم إيقاف المنشور مؤقتاً' : 'Listing paused');
          return SellerListingActionOutcome.updated;

        case MyAdAction.resume:
          await controller.resumeAd(ad.id);
          _snack(ar ? 'تمت إعادة تفعيل المنشور' : 'Listing activated');
          return SellerListingActionOutcome.updated;

        case MyAdAction.renew:
          if (!await _confirm(
            title: ar ? 'تجديد المنشور' : 'Renew Listing',
            message: ar
                ? 'سيتم تمديد صلاحية "${ad.title}" ونشره مجدداً.'
                : 'The expiry of "${ad.title}" will be extended and it will be republished.',
            confirmLabel: ar ? 'تجديد' : 'Renew',
          )) {
            return SellerListingActionOutcome.none;
          }
          await controller.renewAd(ad.id);
          _snack(ar ? 'تم تجديد المنشور بنجاح' : 'Listing renewed');
          return SellerListingActionOutcome.updated;

        case MyAdAction.archive:
          if (!await _confirm(
            title: ar ? 'أرشفة المنشور' : 'Archive Listing',
            message: ar
                ? 'هل تريد أرشفة "${ad.title}"؟ لن يظهر للمشترين بعد الأرشفة.'
                : 'Archive "${ad.title}"? It will no longer be visible to buyers.',
            confirmLabel: ar ? 'أرشفة' : 'Archive',
          )) {
            return SellerListingActionOutcome.none;
          }
          await controller.archiveAd(ad.id);
          _snack(ar ? 'تمت أرشفة المنشور' : 'Listing archived');
          return SellerListingActionOutcome.updated;

        case MyAdAction.markSoldOrRented:
          final target = MyAdLifecycleRules.soldOrRentedTarget(ad);
          final isRent = target == 'rented';
          if (!await _confirm(
            title: isRent
                ? (ar ? 'تحديد كمؤجر' : 'Mark as Rented')
                : (ar ? 'تحديد كمباع / مكتمل' : 'Mark as Sold / Completed'),
            message: ar
                ? 'سيتم تحديث حالة "${ad.title}" وإلغاء أي معاينات أو حجوزات نشطة مرتبطة به تلقائياً.'
                : 'The status of "${ad.title}" will be updated and any active viewings linked to it will be cancelled.',
            confirmLabel: ar ? 'تأكيد' : 'Confirm',
          )) {
            return SellerListingActionOutcome.none;
          }
          await controller.updateAvailability(ad.id, target);
          _snack(
            isRent
                ? (ar ? 'تم تحديد المنشور كمؤجر' : 'Marked as rented')
                : (ar ? 'تم تحديد المنشور كمباع' : 'Marked as sold'),
          );
          return SellerListingActionOutcome.updated;

        case MyAdAction.markAvailable:
          await controller.updateAvailability(ad.id, 'available');
          _snack(ar ? 'تم تحديد المنشور كمتاح' : 'Marked as available');
          return SellerListingActionOutcome.updated;

        case MyAdAction.duplicateAsDraft:
          await controller.duplicateAd(ad.id);
          _snack(ar ? 'تم نسخ المنشور كمسودة جديدة' : 'Copied as a new draft');
          return SellerListingActionOutcome.updated;

        case MyAdAction.delete:
          final ok = await DeleteListingConfirmationWidget.show(
            context,
            listingTitle: ad.title,
          );
          if (!ok) return SellerListingActionOutcome.none;
          await controller.deleteAd(ad.id);
          _snack(ar ? 'تم حذف المنشور' : 'Listing deleted');
          return SellerListingActionOutcome.deleted;
      }
    } catch (err) {
      _snack(ErrorPresenter.present(err, isArabic: ar).message, isError: true);
      return SellerListingActionOutcome.none;
    }
  }
}

/// Real list of buyer conversations linked to a listing
/// (`GET /seller-center/conversations?listingId=`).
class _InterestedBuyersSheet extends ConsumerWidget {
  final SellerListingItemEntity listing;

  const _InterestedBuyersSheet({required this.listing});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final repo = ref.watch(sellerCenterRepositoryProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isArabic ? 'المشترون المهتمون' : 'Interested Buyers',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              listing.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.55,
              ),
              child: FutureBuilder<List<SellerInboxConversationEntity>>(
                future: repo.getSellerConversations(listingId: listing.id),
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snap.hasError) {
                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        ErrorPresenter.present(snap.error!, isArabic: isArabic)
                            .message,
                      ),
                    );
                  }
                  final items = snap.data ?? const [];
                  if (items.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        isArabic
                            ? 'لا توجد محادثات مرتبطة بهذا المنشور بعد.'
                            : 'No conversations linked to this listing yet.',
                      ),
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final c = items[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          child: Icon(Icons.person_outline_rounded),
                        ),
                        title: Text(
                          c.customerName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          c.lastMessageText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: c.unreadCount > 0
                            ? CircleAvatar(
                                radius: 11,
                                backgroundColor: DealOneTokens.amber,
                                child: Text(
                                  '${c.unreadCount}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.white,
                                  ),
                                ),
                              )
                            : null,
                        onTap: () {
                          Navigator.of(context).pop();
                          context.push('/conversations/${c.id}');
                        },
                      );
                    },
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
