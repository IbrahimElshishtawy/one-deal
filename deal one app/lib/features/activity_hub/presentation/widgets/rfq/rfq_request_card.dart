import 'package:material_ui/material_ui.dart';

import 'package:market_space/app/app_localization.dart';
import 'package:market_space/features/activity_hub/domain/entities/rfq_entity.dart';
import 'package:market_space/features/activity_hub/presentation/theme/activity_hub_theme.dart';
import 'package:market_space/features/activity_hub/presentation/utils/activity_hub_l10n.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/rfq/rfq_quotation_card.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/rfq/rfq_status_badge.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_action_button.dart';

class RfqRequestCard extends StatefulWidget {
  final RfqRequestEntity rfq;
  final void Function(String quotationId)? onAcceptQuotation;
  final void Function(String quotationId)? onRejectQuotation;
  final VoidCallback? onChatTap;

  const RfqRequestCard({
    super.key,
    required this.rfq,
    this.onAcceptQuotation,
    this.onRejectQuotation,
    this.onChatTap,
  });

  @override
  State<RfqRequestCard> createState() => _RfqRequestCardState();
}

class _RfqRequestCardState extends State<RfqRequestCard> {
  bool _expanded = false;

  RfqQuotationEntity? _lowestQuotation(List<RfqQuotationEntity> quotes) {
    if (quotes.isEmpty) return null;
    RfqQuotationEntity lowest = quotes.first;
    for (final q in quotes.skip(1)) {
      if (q.totalPrice < lowest.totalPrice) {
        lowest = q;
      }
    }
    return lowest;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalization.of(context);
    final isArabic = ActivityHubL10n.isArabic(context);
    final rfq = widget.rfq;
    final primaryText = ActivityHubTheme.textPrimaryOf(context);
    final secondaryText = ActivityHubTheme.textSecondaryOf(context);
    final borderColor = ActivityHubTheme.borderOf(context);
    final lowest = _lowestQuotation(rfq.quotations);

    final metaParts = <String>[
      if (rfq.materialsSummary.trim().isNotEmpty) rfq.materialsSummary.trim(),
      if (rfq.quantitySummary.trim().isNotEmpty) rfq.quantitySummary.trim(),
      if (rfq.deliveryLocation.trim().isNotEmpty) rfq.deliveryLocation.trim(),
    ];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ActivityHubTheme.cardSurfaceOf(context),
        borderRadius: BorderRadius.circular(ActivityHubTheme.cardRadius),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Category • #Reference  [Status]
          Row(
            children: [
              Expanded(
                child: Text(
                  '${isArabic ? 'مواد البناء' : 'Building Materials'} • #${rfq.referenceNumber}',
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
              RfqStatusBadge(status: rfq.status),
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
                  Icons.request_quote_outlined,
                  size: 22,
                  color: secondaryText,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rfq.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                    if (metaParts.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        metaParts.join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: secondaryText),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      rfq.quotationsCount > 0
                          ? (isArabic
                                ? '${rfq.quotationsCount} موردين قدموا أسعاراً'
                                : '${rfq.quotationsCount} suppliers submitted quotes')
                          : l10n.rfqItemsCountLabel(rfq.requestedItemsCount),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: secondaryText,
                      ),
                    ),
                    if (lowest != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        isArabic
                            ? 'أقل عرض: ${ActivityHubL10n.formatPrice(lowest.totalPrice, currency: lowest.currency, isArabic: true)}'
                            : 'Lowest quote: ${ActivityHubL10n.formatPrice(lowest.totalPrice, currency: lowest.currency, isArabic: false)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: ActivityHubTheme.accent,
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
          // Footer: Primary contextual action + Secondary Chat
          Row(
            children: [
              Expanded(
                child: ActivityActionButton(
                  label: l10n.rfqViewQuotationsAction,
                  icon: _expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  onPressed: () => setState(() => _expanded = !_expanded),
                ),
              ),
              if (widget.onChatTap != null) ...[
                const SizedBox(width: 8),
                ActivityActionButton(
                  label: ActivityHubL10n.chatActionLabel(context),
                  icon: Icons.chat_bubble_outline_rounded,
                  isOutlined: true,
                  onPressed: widget.onChatTap,
                ),
              ],
            ],
          ),
          if (_expanded) ...[
            const SizedBox(height: 10),
            if (rfq.quotations.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  l10n.rfqNoQuotationsYet,
                  style: TextStyle(fontSize: 12.5, color: secondaryText),
                ),
              )
            else
              Column(
                children: rfq.quotations
                    .map(
                      (q) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: RfqQuotationCard(
                          quotation: q,
                          onAccept: widget.onAcceptQuotation != null
                              ? () => widget.onAcceptQuotation!(q.id)
                              : null,
                          onReject: widget.onRejectQuotation != null
                              ? () => widget.onRejectQuotation!(q.id)
                              : null,
                        ),
                      ),
                    )
                    .toList(),
              ),
          ],
        ],
      ),
    );
  }
}
