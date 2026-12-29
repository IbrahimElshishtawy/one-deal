import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/application/providers/rfq_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/rfq_entity.dart';
import 'package:market_space/features/building_materials/presentation/pages/create_building_materials_rfq_page.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Live backend detail provider (`GET /api/v1/rfqs/:id`) returning full RFQ
/// details and all supplier quotations.
final rfqDetailProvider = FutureProvider.autoDispose
    .family<RfqRequestEntity, String>((ref, rfqId) async {
      final repo = ref.watch(rfqRepositoryProvider);
      return repo.getRfqById(rfqId);
    });

/// Displays all supplier quotations for a specific Building Materials RFQ,
/// allows approving/rejecting quotations via `PATCH /api/v1/quotations/:id/status`,
/// and connects directly to supplier chat after approval.
class BuildingMaterialsRfqQuotationsPage extends ConsumerStatefulWidget {
  final String rfqId;
  final RfqRequestEntity? initialRfq;

  const BuildingMaterialsRfqQuotationsPage({
    super.key,
    required this.rfqId,
    this.initialRfq,
  });

  @override
  ConsumerState<BuildingMaterialsRfqQuotationsPage> createState() =>
      _BuildingMaterialsRfqQuotationsPageState();
}

class _BuildingMaterialsRfqQuotationsPageState
    extends ConsumerState<BuildingMaterialsRfqQuotationsPage> {
  String? _actingQuotationId;

  Future<void> _acceptQuotation(
    RfqRequestEntity rfq,
    RfqQuotationEntity quotation,
  ) async {
    if (_actingQuotationId != null) return;
    setState(() => _actingQuotationId = quotation.id);
    final ok = await ref
        .read(rfqProvider.notifier)
        .acceptQuotation(rfq.id, quotation.id);
    if (!mounted) return;
    setState(() => _actingQuotationId = null);

    if (ok) {
      ref.invalidate(rfqDetailProvider(widget.rfqId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تمت الموافقة على عرض ${quotation.supplierName} — يمكنك التواصل معه الآن',
          ),
          action: SnackBarAction(
            label: 'محادثة المورد',
            onPressed: () => context.push(RouteNames.conversations),
          ),
        ),
      );
    } else {
      final err = ref.read(rfqProvider).mutationError;
      final presented = ErrorPresenter.present(
        err ?? Exception('تعذر قبول عرض السعر'),
        isArabic: true,
      );
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(presented.message)));
    }
  }

  Future<void> _rejectQuotation(
    RfqRequestEntity rfq,
    RfqQuotationEntity quotation,
  ) async {
    if (_actingQuotationId != null) return;
    setState(() => _actingQuotationId = quotation.id);
    final ok = await ref
        .read(rfqProvider.notifier)
        .rejectQuotation(rfq.id, quotation.id);
    if (!mounted) return;
    setState(() => _actingQuotationId = null);

    if (ok) {
      ref.invalidate(rfqDetailProvider(widget.rfqId));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم رفض عرض السعر')),
      );
    } else {
      final err = ref.read(rfqProvider).mutationError;
      final presented = ErrorPresenter.present(
        err ?? Exception('تعذر رفض عرض السعر'),
        isArabic: true,
      );
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(presented.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(rfqDetailProvider(widget.rfqId));
    final rfq = detailAsync.valueOrNull ?? widget.initialRfq;

    return Scaffold(
      backgroundColor: MaterialsDarkTokens.canvas,
      appBar: AppBar(
        backgroundColor: MaterialsDarkTokens.surface,
        foregroundColor: MaterialsDarkTokens.textPrimary,
        elevation: 0,
        title: const Text(
          'عروض الأسعار والموافقة',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          if (rfq != null && rfq.canEdit)
            IconButton(
              tooltip: 'تعديل طلب التسعير',
              icon: const Icon(
                Icons.edit_outlined,
                color: MaterialsDarkTokens.amber,
              ),
              onPressed: () async {
                final updated =
                    await Navigator.of(context, rootNavigator: true).push<bool>(
                      MaterialPageRoute<bool>(
                        builder: (_) =>
                            CreateBuildingMaterialsRfqPage(existingRfq: rfq),
                      ),
                    );
                if (updated == true && mounted) {
                  ref.invalidate(rfqDetailProvider(widget.rfqId));
                  ref.read(rfqProvider.notifier).loadRfqs(refresh: true);
                }
              },
            ),
        ],
      ),
      body: detailAsync.isLoading && rfq == null
          ? const Center(
              child: CircularProgressIndicator(
                color: MaterialsDarkTokens.amber,
              ),
            )
          : rfq == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'تعذر تحميل تفاصيل طلب التسعير',
                    style: TextStyle(color: MaterialsDarkTokens.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: () =>
                        ref.invalidate(rfqDetailProvider(widget.rfqId)),
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              color: MaterialsDarkTokens.amber,
              onRefresh: () async {
                ref.invalidate(rfqDetailProvider(widget.rfqId));
                await ref.read(rfqDetailProvider(widget.rfqId).future);
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                children: [
                  _buildRfqSummaryCard(rfq),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Text(
                        'عروض الأسعار المستلمة',
                        style: TextStyle(
                          color: MaterialsDarkTokens.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: MaterialsDarkTokens.amber.withValues(
                            alpha: 0.16,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${rfq.quotations.length}',
                          style: const TextStyle(
                            color: MaterialsDarkTokens.amber,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (rfq.quotations.isEmpty)
                    _buildEmptyQuotationsCard()
                  else
                    ...rfq.quotations.map((q) => _buildQuotationCard(rfq, q)),
                ],
              ),
            ),
    );
  }

  Widget _buildRfqSummaryCard(RfqRequestEntity rfq) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MaterialsDarkTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MaterialsDarkTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  rfq.title,
                  style: const TextStyle(
                    color: MaterialsDarkTokens.textPrimary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (rfq.referenceNumber.isNotEmpty)
                Text(
                  rfq.referenceNumber,
                  style: const TextStyle(
                    color: MaterialsDarkTokens.amber,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          if (rfq.projectDescription != null &&
              rfq.projectDescription!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              rfq.projectDescription!,
              style: const TextStyle(
                color: MaterialsDarkTokens.textSecondary,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.inventory_2_outlined,
                    size: 14,
                    color: MaterialsDarkTokens.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${rfq.requestedItemsCount} بند',
                    style: const TextStyle(
                      color: MaterialsDarkTokens.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              if (rfq.deliveryLocation.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: MaterialsDarkTokens.amber,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      rfq.deliveryLocation,
                      style: const TextStyle(
                        color: MaterialsDarkTokens.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyQuotationsCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: MaterialsDarkTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MaterialsDarkTokens.border),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.hourglass_top_rounded,
            size: 40,
            color: MaterialsDarkTokens.amber,
          ),
          SizedBox(height: 10),
          Text(
            'في انتظار عروض أسعار الموردين',
            style: TextStyle(
              color: MaterialsDarkTokens.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'تم توزيع طلبك على الموردين المعتمدين، وستظهر العروض هنا فور استلامها لتتمكن من المقارنة والموافقة والتواصل مباشرةً مع المورد.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: MaterialsDarkTokens.textSecondary,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuotationCard(
    RfqRequestEntity rfq,
    RfqQuotationEntity quotation,
  ) {
    final normalizedStatus = quotation.rawStatus.toUpperCase();
    final isAccepted = normalizedStatus == 'ACCEPTED';
    final isRejected = normalizedStatus == 'REJECTED';
    final isBusy = _actingQuotationId == quotation.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MaterialsDarkTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isAccepted
              ? Colors.greenAccent.withValues(alpha: 0.6)
              : MaterialsDarkTokens.border,
          width: isAccepted ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.storefront_rounded,
                color: MaterialsDarkTokens.amber,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  quotation.supplierName.isNotEmpty
                      ? quotation.supplierName
                      : 'مورد معتمد',
                  style: const TextStyle(
                    color: MaterialsDarkTokens.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isAccepted
                      ? Colors.green.withValues(alpha: 0.18)
                      : isRejected
                      ? Colors.red.withValues(alpha: 0.18)
                      : MaterialsDarkTokens.amber.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isAccepted
                      ? 'تمت الموافقة'
                      : isRejected
                      ? 'مرفوض'
                      : 'بانتظار الموافقة',
                  style: TextStyle(
                    color: isAccepted
                        ? Colors.greenAccent
                        : isRejected
                        ? Colors.redAccent
                        : MaterialsDarkTokens.amber,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'إجمالي عرض السعر',
                style: TextStyle(
                  color: MaterialsDarkTokens.textSecondary,
                  fontSize: 12.5,
                ),
              ),
              Text(
                '${quotation.totalPrice.toStringAsFixed(0)} ${quotation.currency}',
                style: const TextStyle(
                  color: MaterialsDarkTokens.amber,
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                ),
              ),
            ],
          ),
          if (quotation.deliveryEstimate != null &&
              quotation.deliveryEstimate!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.local_shipping_outlined,
                  size: 14,
                  color: MaterialsDarkTokens.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  'مدة التوريد: ${quotation.deliveryEstimate}',
                  style: const TextStyle(
                    color: MaterialsDarkTokens.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
          if (quotation.notes != null && quotation.notes!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              quotation.notes!,
              style: const TextStyle(
                color: MaterialsDarkTokens.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (isAccepted) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => context.push(RouteNames.conversations),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.chat_bubble_rounded, size: 18),
                label: const Text(
                  'تواصل مع المورد الآن',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () =>
                    context.push(RouteNames.buyerTransactionCenter),
                style: OutlinedButton.styleFrom(
                  foregroundColor: MaterialsDarkTokens.textPrimary,
                  side: const BorderSide(color: MaterialsDarkTokens.border),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.handshake_outlined, size: 17),
                label: const Text('متابعة الاتفاق في مركز المعاملات'),
              ),
            ),
          ] else if (quotation.canAccept || quotation.canReject) ...[
            Row(
              children: [
                if (quotation.canReject) ...[
                  Expanded(
                    flex: 2,
                    child: OutlinedButton(
                      onPressed: isBusy
                          ? null
                          : () => _rejectQuotation(rfq, quotation),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.redAccent,
                        side: BorderSide(
                          color: Colors.redAccent.withValues(alpha: 0.5),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('رفض'),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                if (quotation.canAccept)
                  Expanded(
                    flex: 4,
                    child: FilledButton.icon(
                      onPressed: isBusy
                          ? null
                          : () => _acceptQuotation(rfq, quotation),
                      style: FilledButton.styleFrom(
                        backgroundColor: MaterialsDarkTokens.amber,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: isBusy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.black,
                              ),
                            )
                          : const Icon(Icons.check_circle_outline, size: 18),
                      label: Text(
                        isBusy ? 'جاري التأكيد...' : 'موافقة على العرض',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
