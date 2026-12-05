import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/settings/application/providers/user_settings_providers.dart';
import 'package:market_space/features/settings/domain/entities/user_settings_entities.dart';
import 'package:market_space/features/settings/presentation/widgets/support/support_response_bubble.dart';
import 'package:market_space/features/settings/presentation/widgets/support/support_status_badge.dart';
import 'package:market_space/features/settings/presentation/widgets/support/support_timeline_item.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Complete Details page for Complaints, Technical Issue Reports, and General Support Tickets.
/// Shows reference number, status, full metadata, attachments, diagnostics, status timeline,
/// support responses thread, user reply composer, and close-request action.
class SupportRequestDetailsPage extends ConsumerStatefulWidget {
  final String ticketId;

  const SupportRequestDetailsPage({super.key, required this.ticketId});

  @override
  ConsumerState<SupportRequestDetailsPage> createState() =>
      _SupportRequestDetailsPageState();
}

class _SupportRequestDetailsPageState
    extends ConsumerState<SupportRequestDetailsPage> {
  final _replyController = TextEditingController();
  bool _sendingReply = false;
  bool _closing = false;

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  Future<void> _sendReply() async {
    final text = _replyController.text.trim();
    if (text.length < 2 || _sendingReply) return;

    final isArabic = Directionality.of(context) == TextDirection.rtl;
    setState(() => _sendingReply = true);

    try {
      await ref
          .read(userSettingsRepositoryProvider)
          .replyToSupportTicket(ticketId: widget.ticketId, message: text);
      _replyController.clear();
      ref.invalidate(supportTicketDetailProvider(widget.ticketId));
      ref.invalidate(supportTicketsProvider);
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: DealOneTokens.dangerRed,
          content: Text(
            ErrorPresenter.present(err, isArabic: isArabic).message,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _sendingReply = false);
    }
  }

  Future<void> _confirmClose() async {
    if (_closing) return;
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isArabic ? 'إغلاق الطلب' : 'Close Request'),
        content: Text(
          isArabic
              ? 'هل أنت متأكد من إغلاق هذا الطلب؟ لن تتمكن من إضافة ردود بعد الإغلاق.'
              : 'Are you sure you want to close this request? You will not be able to add replies afterwards.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: DealOneTokens.navy,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isArabic ? 'تأكيد الإغلاق' : 'Close Request'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _closing = true);

    try {
      await ref
          .read(userSettingsRepositoryProvider)
          .closeSupportTicket(widget.ticketId);
      ref.invalidate(supportTicketDetailProvider(widget.ticketId));
      ref.invalidate(supportTicketsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic ? 'تم إغلاق الطلب بنجاح' : 'Request closed successfully',
          ),
        ),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: DealOneTokens.dangerRed,
          content: Text(
            ErrorPresenter.present(err, isArabic: isArabic).message,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _closing = false);
    }
  }

  String _headerTitle(SupportTicketEntity? ticket, bool isArabic) {
    final cat = ticket?.category.toLowerCase();
    if (cat == 'complaint') {
      return isArabic ? 'تفاصيل الشكوى' : 'Complaint Details';
    }
    if (cat == 'technical') {
      return isArabic ? 'تفاصيل المشكلة التقنية' : 'Technical Issue Details';
    }
    return isArabic ? 'تفاصيل طلب الدعم' : 'Support Request Details';
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final ticketAsync = ref.watch(supportTicketDetailProvider(widget.ticketId));
    final dateFmt = DateFormat('yyyy-MM-dd HH:mm');

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: _headerTitle(ticketAsync.valueOrNull, isArabic),
              showBackButton: true,
            ),
            Expanded(
              child: RefreshIndicator(
                color: DealOneTokens.navy,
                onRefresh: () async {
                  ref.invalidate(supportTicketDetailProvider(widget.ticketId));
                },
                child: ticketAsync.when(
                  loading: () => const Center(child: DealOneDotLoader()),
                  error: (err, _) => Padding(
                    padding: EdgeInsets.all(hPad),
                    child: DealOneErrorStateView(
                      error: err,
                      onRetry: () => ref.invalidate(
                        supportTicketDetailProvider(widget.ticketId),
                      ),
                    ),
                  ),
                  data: (ticket) {
                    final isClosed = ticket.status.toUpperCase() == 'CLOSED';
                    return ListView(
                      padding: EdgeInsets.fromLTRB(
                        hPad,
                        AppSpacing.md,
                        hPad,
                        AppSpacing.xxxl,
                      ),
                      children: [
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 640),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Summary card
                                Container(
                                  padding: const EdgeInsets.all(AppSpacing.lg),
                                  decoration: DealOneTokens.cardDecoration(
                                    context,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: InkWell(
                                              onTap: () {
                                                Clipboard.setData(
                                                  ClipboardData(
                                                    text:
                                                        ticket.referenceNumber,
                                                  ),
                                                );
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                          isArabic
                                                              ? 'تم نسخ الرقم المرجعي'
                                                              : 'Reference number copied',
                                                        ),
                                                      ),
                                                    );
                                              },
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      ticket.referenceNumber,
                                                      style: TextStyle(
                                                        fontSize: 12.5,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color:
                                                            DealOneTokens.primaryAccentOf(
                                                              context,
                                                            ),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Icon(
                                                    Icons.copy_rounded,
                                                    size: 14,
                                                    color:
                                                        DealOneTokens.textSecondaryOf(
                                                          context,
                                                        ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          SupportStatusBadge(
                                            status: ticket.status,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                      Text(
                                        ticket.subject,
                                        style: TextStyle(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w800,
                                          color: DealOneTokens.textPrimaryOf(
                                            context,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        isArabic
                                            ? 'تاريخ التقديم: ${dateFmt.format(ticket.createdAt.toLocal())}'
                                            : 'Submitted: ${dateFmt.format(ticket.createdAt.toLocal())}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: DealOneTokens.textSecondaryOf(
                                            context,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      Text(
                                        ticket.description,
                                        style: TextStyle(
                                          fontSize: 14,
                                          height: 1.55,
                                          color: DealOneTokens.textPrimaryOf(
                                            context,
                                          ),
                                        ),
                                      ),
                                      if (ticket.relatedListingTitle !=
                                          null) ...[
                                        const SizedBox(height: AppSpacing.md),
                                        _InfoBlock(
                                          label: isArabic
                                              ? 'الإعلان المرتبط'
                                              : 'Related Listing',
                                          value: ticket.relatedListingTitle!,
                                        ),
                                      ],
                                      if (ticket.stepsToReproduce != null &&
                                          ticket
                                              .stepsToReproduce!
                                              .isNotEmpty) ...[
                                        const SizedBox(height: AppSpacing.md),
                                        _InfoBlock(
                                          label: isArabic
                                              ? 'خطوات التكرار'
                                              : 'Steps to Reproduce',
                                          value: ticket.stepsToReproduce!,
                                        ),
                                      ],
                                      if (ticket.expectedBehavior != null &&
                                          ticket
                                              .expectedBehavior!
                                              .isNotEmpty) ...[
                                        const SizedBox(height: AppSpacing.sm),
                                        _InfoBlock(
                                          label: isArabic
                                              ? 'السلوك المتوقع'
                                              : 'Expected Behavior',
                                          value: ticket.expectedBehavior!,
                                        ),
                                      ],
                                      if (ticket.actualBehavior != null &&
                                          ticket
                                              .actualBehavior!
                                              .isNotEmpty) ...[
                                        const SizedBox(height: AppSpacing.sm),
                                        _InfoBlock(
                                          label: isArabic
                                              ? 'السلوك الفعلي'
                                              : 'Actual Behavior',
                                          value: ticket.actualBehavior!,
                                        ),
                                      ],
                                      if (ticket.deviceInfo != null &&
                                          ticket.deviceInfo!.isNotEmpty) ...[
                                        const SizedBox(height: AppSpacing.md),
                                        _InfoBlock(
                                          label: isArabic
                                              ? 'بيانات التشخيص'
                                              : 'Diagnostic Metadata',
                                          value: ticket.deviceInfo!.entries
                                              .where((e) => e.value != null)
                                              .map(
                                                (e) => '${e.key}: ${e.value}',
                                              )
                                              .join(' • '),
                                        ),
                                      ],
                                      if (ticket.attachments.isNotEmpty) ...[
                                        const SizedBox(height: AppSpacing.md),
                                        Text(
                                          isArabic ? 'المرفقات' : 'Attachments',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: DealOneTokens.textPrimaryOf(
                                              context,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: AppSpacing.xs),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: ticket.attachments
                                              .map(
                                                (url) => ClipRRect(
                                                  borderRadius: AppRadii.sm,
                                                  child: AppNetworkImage(
                                                    imageUrl: url,
                                                    width: 84,
                                                    height: 84,
                                                    fit: BoxFit.cover,
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),

                                // Status History
                                if (ticket.statusHistory.isNotEmpty) ...[
                                  const SizedBox(height: AppSpacing.lg),
                                  Container(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.lg,
                                    ),
                                    decoration: DealOneTokens.cardDecoration(
                                      context,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          isArabic
                                              ? 'سجل حالة الطلب'
                                              : 'Status History',
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w800,
                                            color: DealOneTokens.textPrimaryOf(
                                              context,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: AppSpacing.md),
                                        for (
                                          var i = 0;
                                          i < ticket.statusHistory.length;
                                          i++
                                        )
                                          SupportTimelineItem(
                                            item: ticket.statusHistory[i],
                                            isLast:
                                                i ==
                                                ticket.statusHistory.length - 1,
                                          ),
                                      ],
                                    ),
                                  ),
                                ],

                                // Responses thread
                                const SizedBox(height: AppSpacing.lg),
                                Container(
                                  padding: const EdgeInsets.all(AppSpacing.lg),
                                  decoration: DealOneTokens.cardDecoration(
                                    context,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        isArabic
                                            ? 'الردود والمتابعة'
                                            : 'Responses & Follow-up',
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                          color: DealOneTokens.textPrimaryOf(
                                            context,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      if (ticket.responses.isEmpty)
                                        Text(
                                          isArabic
                                              ? 'لا توجد ردود حتى الآن. سيقوم فريق الدعم بالرد عليك قريباً.'
                                              : 'No responses yet. Our support team will get back to you soon.',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color:
                                                DealOneTokens.textSecondaryOf(
                                                  context,
                                                ),
                                          ),
                                        )
                                      else
                                        ...ticket.responses.map(
                                          (r) => SupportResponseBubble(
                                            response: r,
                                          ),
                                        ),

                                      if (!isClosed) ...[
                                        const SizedBox(height: AppSpacing.md),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: TextField(
                                                controller: _replyController,
                                                enabled: !_sendingReply,
                                                minLines: 1,
                                                maxLines: 4,
                                                decoration: InputDecoration(
                                                  hintText: isArabic
                                                      ? 'أضف رداً أو تفاصيل إضافية...'
                                                      : 'Add a follow-up message...',
                                                  filled: true,
                                                  fillColor:
                                                      DealOneTokens.inputFillOf(
                                                        context,
                                                      ),
                                                  border: OutlineInputBorder(
                                                    borderRadius: AppRadii.md,
                                                    borderSide: BorderSide(
                                                      color:
                                                          DealOneTokens.cardBorderOf(
                                                            context,
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            IconButton.filled(
                                              style: IconButton.styleFrom(
                                                backgroundColor:
                                                    DealOneTokens.navy,
                                                foregroundColor: Colors.white,
                                              ),
                                              onPressed: _sendingReply
                                                  ? null
                                                  : _sendReply,
                                              icon: _sendingReply
                                                  ? const SizedBox(
                                                      width: 18,
                                                      height: 18,
                                                      child:
                                                          CircularProgressIndicator(
                                                            strokeWidth: 2,
                                                            color: Colors.white,
                                                          ),
                                                    )
                                                  : const Icon(
                                                      Icons.send_rounded,
                                                    ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: AppSpacing.md),
                                        OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor:
                                                DealOneTokens.textSecondaryOf(
                                                  context,
                                                ),
                                            shape: const RoundedRectangleBorder(
                                              borderRadius: AppRadii.md,
                                            ),
                                          ),
                                          onPressed: _closing
                                              ? null
                                              : _confirmClose,
                                          icon: const Icon(
                                            Icons.check_circle_outline_rounded,
                                            size: 18,
                                          ),
                                          label: Text(
                                            isArabic
                                                ? 'إغلاق الطلب'
                                                : 'Close Request',
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoBlock extends StatelessWidget {
  final String label;
  final String value;

  const _InfoBlock({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: DealOneTokens.softTileBgOf(context),
        borderRadius: AppRadii.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: DealOneTokens.textSecondaryOf(context),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: DealOneTokens.textPrimaryOf(context),
            ),
          ),
        ],
      ),
    );
  }
}
