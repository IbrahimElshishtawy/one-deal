import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/security/auth_action_guard.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';
import 'package:market_space/features/purchase_requests/application/providers/purchase_requests_providers.dart';

class PurchaseRequestSheet extends ConsumerStatefulWidget {
  final ListingItem listing;

  const PurchaseRequestSheet({super.key, required this.listing});

  static Future<void> show(BuildContext context, {required ListingItem listing}) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PurchaseRequestSheet(listing: listing),
    );
  }

  @override
  ConsumerState<PurchaseRequestSheet> createState() =>
      _PurchaseRequestSheetState();
}

class _PurchaseRequestSheetState extends ConsumerState<PurchaseRequestSheet> {
  final _notesController = TextEditingController();
  int _quantity = 1;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final session = ref.read(sessionProvider);
    if (!session.isAuthenticated) {
      Navigator.of(context).pop();
      AuthActionGuard.showGuestAuthSheet(context);
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final created = await ref
          .read(buyerPurchaseRequestsProvider.notifier)
          .createRequest(
            listingId: widget.listing.id,
            quantity: _quantity,
            buyerNotes: _notesController.text,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم إرسال طلب الشراء بنجاح (${created.reference})'
                : 'Purchase request sent (${created.reference})',
          ),
          action: SnackBarAction(
            label: isArabic ? 'طلباتي' : 'My Orders',
            onPressed: () => context.go(RouteNames.activityHub),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final presented = ErrorPresenter.present(e, isArabic: isArabic);
      setState(() {
        _submitting = false;
        _error = presented.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final total = widget.listing.price * _quantity;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderOf(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isArabic ? 'إرسال طلب شراء' : 'Send Purchase Request',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            widget.listing.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppColors.textMutedOf(context)),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isArabic ? 'الكمية' : 'Quantity',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Row(
                children: [
                  IconButton(
                    onPressed: _quantity > 1 && !_submitting
                        ? () => setState(() => _quantity--)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text(
                    '$_quantity',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  IconButton(
                    onPressed: !_submitting
                        ? () => setState(() => _quantity++)
                        : null,
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceSecondaryOf(context),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isArabic ? 'الإجمالي المتفق عليه' : 'Agreed Total',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${total.toStringAsFixed(0)} ${widget.listing.currency}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesController,
            maxLines: 3,
            enabled: !_submitting,
            decoration: InputDecoration(
              labelText: isArabic
                  ? 'ملاحظات للبائع (اختياري)'
                  : 'Notes for seller (optional)',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: TextStyle(
                color: AppColors.errorOf(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _submitting ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryOf(context),
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.primaryOf(
                  context,
                ).withValues(alpha: 0.72),
                disabledForegroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _submitting
                    ? Row(
                        key: const ValueKey('loading'),
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            isArabic
                                ? 'جاري إرسال الطلب...'
                                : 'Sending request...',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      )
                    : Row(
                        key: const ValueKey('idle'),
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.send_rounded, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            isArabic
                                ? 'تأكيد إرسال الطلب'
                                : 'Submit Purchase Request',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
