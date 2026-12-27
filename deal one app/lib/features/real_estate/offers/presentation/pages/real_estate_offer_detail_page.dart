import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/real_estate/offers/data/repositories/real_estate_offers_repository.dart';
import 'package:market_space/features/real_estate/offers/presentation/pages/submit_purchase_offer_page.dart';
import 'package:market_space/features/real_estate/offers/presentation/pages/submit_rental_offer_page.dart';
import 'package:market_space/features/real_estate/offers/presentation/providers/real_estate_offers_provider.dart';

class RealEstateOfferDetailPage extends ConsumerStatefulWidget {
  final String workflowId;
  const RealEstateOfferDetailPage({super.key, required this.workflowId});

  @override
  ConsumerState<RealEstateOfferDetailPage> createState() =>
      _RealEstateOfferDetailPageState();
}

class _RealEstateOfferDetailPageState
    extends ConsumerState<RealEstateOfferDetailPage> {
  bool _isActing = false;

  Future<void> _runAction(Future<void> Function() action) async {
    if (_isActing) return;
    setState(() => _isActing = true);
    try {
      await action();
      ref.invalidate(realEstateOfferDetailProvider(widget.workflowId));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تنفيذ الإجراء: $e')),
      );
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncDetail = ref.watch(realEstateOfferDetailProvider(widget.workflowId));
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0E1116),
        appBar: AppBar(
          backgroundColor: const Color(0xFF151922),
          title: const Text(
            'تفاصيل العرض والتفاوض',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
        ),
        body: asyncDetail.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Text('خطأ: $e', style: const TextStyle(color: Colors.redAccent)),
          ),
          data: (wf) {
            final repo = ref.read(realEstateOffersRepositoryProvider);
            final isTerminal = const {
              'AGREEMENT_REACHED',
              'REJECTED',
              'WITHDRAWN',
              'EXPIRED',
              'CANCELLED',
            }.contains(wf.currentStatus);

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF151922),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wf.listingTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'النوع: ${wf.isPurchase ? 'شراء' : 'إيجار'} • الحالة: ${wf.currentStatus}',
                        style: const TextStyle(color: Color(0xFFF5A623)),
                      ),
                      if (wf.commerceTransactionId != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'تم التحويل إلى معاملة رقم: ${wf.commerceTransactionId}',
                            style: const TextStyle(
                              color: Colors.greenAccent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (!isTerminal)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _isActing
                            ? null
                            : () => _runAction(() async {
                                  await repo.acceptOffer(wf.id);
                                }),
                        child: const Text('قبول العرض'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF5A623),
                          foregroundColor: Colors.black,
                        ),
                        onPressed: _isActing
                            ? null
                            : () async {
                                await Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => wf.isPurchase
                                        ? SubmitPurchaseOfferPage(
                                            listingId: wf.listingId,
                                            listingTitle: wf.listingTitle,
                                            listedPrice: wf.purchaseOffers.isNotEmpty
                                                ? wf.purchaseOffers.first.proposedPrice
                                                : 0,
                                            counterWorkflowId: wf.id,
                                          )
                                        : SubmitRentalOfferPage(
                                            listingId: wf.listingId,
                                            listingTitle: wf.listingTitle,
                                            listedRent: wf.rentalOffers.isNotEmpty
                                                ? wf.rentalOffers.first.proposedRent
                                                : 0,
                                            counterWorkflowId: wf.id,
                                          ),
                                  ),
                                );
                                ref.invalidate(
                                  realEstateOfferDetailProvider(widget.workflowId),
                                );
                              },
                        child: const Text('عرض مقابل'),
                      ),
                      OutlinedButton(
                        onPressed: _isActing
                            ? null
                            : () => _runAction(() async {
                                  await repo.rejectOffer(wf.id);
                                }),
                        child: const Text('رفض'),
                      ),
                      OutlinedButton(
                        onPressed: _isActing
                            ? null
                            : () => _runAction(() async {
                                  await repo.withdrawOffer(wf.id);
                                }),
                        child: const Text('سحب العرض'),
                      ),
                    ],
                  ),
                const SizedBox(height: 20),
                const Text(
                  'سجل نسخ العروض والتفاوض',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                if (wf.isPurchase)
                  for (final v in wf.purchaseOffers)
                    ListTile(
                      tileColor: const Color(0xFF151922),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      title: Text(
                        'نسخة #${v.versionNumber} — ${v.proposedPrice.toStringAsFixed(0)} ${v.currency} (${v.paymentMethod})',
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                      ),
                      subtitle: Text(
                        'بواسطة: ${v.offeredByRole} • الحالة: ${v.status}',
                        style: const TextStyle(color: Colors.white60, fontSize: 12),
                      ),
                    ),
                if (wf.isRental)
                  for (final v in wf.rentalOffers)
                    ListTile(
                      tileColor: const Color(0xFF151922),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      title: Text(
                        'نسخة #${v.versionNumber} — ${v.proposedRent.toStringAsFixed(0)} ${v.currency} (${v.rentalPeriodType})',
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                      ),
                      subtitle: Text(
                        'بواسطة: ${v.offeredByRole} • المدة: ${v.leaseDurationMonths} شهر • الحالة: ${v.status}',
                        style: const TextStyle(color: Colors.white60, fontSize: 12),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}
