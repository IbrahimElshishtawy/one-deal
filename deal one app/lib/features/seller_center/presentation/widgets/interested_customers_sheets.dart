import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/features/seller_center/domain/entities/property_workspace_models.dart';

enum OutreachMode { specialOffer, viewingInvite }

/// Dark-theme Bottom Sheet for initiating a single proactive outreach
/// (Special Offer or Viewing Invitation) to a buyer who favorited the property.
class FavoriteOutreachBottomSheet extends StatefulWidget {
  final InterestedFavoriteItem favorite;
  final String currency;
  final bool isArabic;
  final Future<String> Function({
    required String message,
    double? offerPrice,
    required String idempotencyKey,
  }) onSubmit;

  const FavoriteOutreachBottomSheet({
    super.key,
    required this.favorite,
    required this.currency,
    required this.isArabic,
    required this.onSubmit,
  });

  static Future<String?> show(
    BuildContext context, {
    required InterestedFavoriteItem favorite,
    required String currency,
    required bool isArabic,
    required Future<String> Function({
      required String message,
      double? offerPrice,
      required String idempotencyKey,
    }) onSubmit,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1A1D21),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => FavoriteOutreachBottomSheet(
        favorite: favorite,
        currency: currency,
        isArabic: isArabic,
        onSubmit: onSubmit,
      ),
    );
  }

  @override
  State<FavoriteOutreachBottomSheet> createState() =>
      _FavoriteOutreachBottomSheetState();
}

class _FavoriteOutreachBottomSheetState
    extends State<FavoriteOutreachBottomSheet> {
  static const _bg = Color(0xFF111315);
  static const _border = Color(0xFF2A2F36);
  static const _primary = Color(0xFFF59E0B);
  static const _textPrimary = Color(0xFFF9FAFB);
  static const _textSecondary = Color(0xFF9CA3AF);
  static const _errorColor = Color(0xFFEF4444);

  late final TextEditingController _messageCtrl;
  final TextEditingController _priceCtrl = TextEditingController();
  OutreachMode _mode = OutreachMode.specialOffer;
  bool _submitting = false;
  String? _errorMessage;
  late final String _idempotencyKey;

  @override
  void initState() {
    super.initState();
    _idempotencyKey =
        'outreach-${widget.favorite.buyerUserId}-${DateTime.now().microsecondsSinceEpoch}';
    _messageCtrl = TextEditingController(
      text: _defaultMessageFor(OutreachMode.specialOffer),
    );
  }

  String _defaultMessageFor(OutreachMode mode) {
    if (mode == OutreachMode.viewingInvite) {
      return widget.isArabic
          ? 'مرحباً، لاحظت اهتمامك بالعقار وأدعوك لحجز معاينة في الوقت المناسب لك.'
          : 'Hello, I noticed your interest in this property and would like to invite you to schedule a viewing.';
    }
    return widget.isArabic
        ? 'مرحباً، لاحظت اهتمامك بالعقار وأود مشاركتك عرضاً خاصاً.'
        : 'Hello, I noticed your interest in this property and would like to share a special offer.';
  }

  @override
  void dispose() {
    _messageCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  void _selectMode(OutreachMode mode) {
    if (_submitting || _mode == mode) return;
    setState(() {
      _mode = mode;
      _errorMessage = null;
      _messageCtrl.text = _defaultMessageFor(mode);
    });
  }

  Future<void> _handleSubmit() async {
    if (_submitting) return;
    final msg = _messageCtrl.text.trim();
    if (msg.isEmpty) {
      setState(() {
        _errorMessage = widget.isArabic
            ? 'يرجى كتابة رسالة قبل الإرسال'
            : 'Please enter a message before sending';
      });
      return;
    }

    final rawPrice = _priceCtrl.text.trim();
    double? parsedPrice;
    if (_mode == OutreachMode.specialOffer && rawPrice.isNotEmpty) {
      parsedPrice = double.tryParse(rawPrice);
      if (parsedPrice == null || parsedPrice <= 0) {
        setState(() {
          _errorMessage = widget.isArabic
              ? 'يرجى إدخال سعر عرض صحيح'
              : 'Please enter a valid offer price';
        });
        return;
      }
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final convId = await widget.onSubmit(
        message: msg,
        offerPrice: parsedPrice,
        idempotencyKey: _idempotencyKey,
      );
      if (!mounted) return;
      Navigator.of(context).pop(convId);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMessage = ErrorPresenter.present(
          e,
          isArabic: widget.isArabic,
        ).message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = widget.isArabic;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: _bg,
                  child: Text(
                    widget.favorite.buyerDisplayName.isNotEmpty
                        ? widget.favorite.buyerDisplayName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: _primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ar ? 'مبادرة تواصل مع العميل' : 'Reach Out to Buyer',
                        style: const TextStyle(
                          color: _textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        widget.favorite.buyerDisplayName,
                        style: const TextStyle(
                          color: _textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              ar
                  ? 'يمكنك إرسال رسالة مبادرة واحدة فقط حفاظاً على خصوصية العميل.'
                  : 'You can send one proactive message to respect buyer privacy.',
              style: const TextStyle(color: _textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 12),
            SegmentedButton<OutreachMode>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: OutreachMode.specialOffer,
                  label: Text(ar ? 'عرض خاص' : 'Special Offer'),
                ),
                ButtonSegment(
                  value: OutreachMode.viewingInvite,
                  label: Text(ar ? 'دعوة معاينة' : 'Viewing Invite'),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (s) => _selectMode(s.first),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('outreach_message_field'),
              controller: _messageCtrl,
              enabled: !_submitting,
              maxLines: 3,
              style: const TextStyle(color: _textPrimary, fontSize: 13.5),
              decoration: InputDecoration(
                labelText: ar ? 'الرسالة' : 'Message',
                labelStyle: const TextStyle(color: _textSecondary),
                filled: true,
                fillColor: _bg,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _primary),
                ),
              ),
            ),
            if (_mode == OutreachMode.specialOffer) ...[
              const SizedBox(height: 10),
              TextField(
                key: const Key('outreach_price_field'),
                controller: _priceCtrl,
                enabled: !_submitting,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: _textPrimary, fontSize: 13.5),
                decoration: InputDecoration(
                  labelText: ar
                      ? 'سعر العرض الخاص (اختياري - ${widget.currency})'
                      : 'Special offer price (optional - ${widget.currency})',
                  labelStyle: const TextStyle(color: _textSecondary),
                  filled: true,
                  fillColor: _bg,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _primary),
                  ),
                ),
              ),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _errorColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _errorColor.withValues(alpha: 0.4)),
                ),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: _errorColor, fontSize: 12.5),
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                key: const Key('outreach_submit_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: _primary,
                  foregroundColor: _bg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _submitting ? null : _handleSubmit,
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: _bg,
                        ),
                      )
                    : Text(
                        _mode == OutreachMode.viewingInvite
                            ? (ar ? 'إرسال دعوة المعاينة' : 'Send Viewing Invite')
                            : (ar ? 'إرسال العرض الخاص' : 'Send Special Offer'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dark-theme Bottom Sheet showing viewing request details and actions:
/// Accept, Suggest Another Time, Reject, Open Chat.
class ViewingActionBottomSheet extends StatefulWidget {
  final InterestedViewingItem viewing;
  final bool isArabic;
  final String formattedDate;
  final Future<void> Function()? onAccept;
  final Future<void> Function()? onReject;
  final VoidCallback onSuggestAnotherTime;
  final VoidCallback onOpenChat;

  const ViewingActionBottomSheet({
    super.key,
    required this.viewing,
    required this.isArabic,
    required this.formattedDate,
    this.onAccept,
    this.onReject,
    required this.onSuggestAnotherTime,
    required this.onOpenChat,
  });

  static Future<void> show(
    BuildContext context, {
    required InterestedViewingItem viewing,
    required bool isArabic,
    required String formattedDate,
    Future<void> Function()? onAccept,
    Future<void> Function()? onReject,
    required VoidCallback onSuggestAnotherTime,
    required VoidCallback onOpenChat,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1A1D21),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ViewingActionBottomSheet(
        viewing: viewing,
        isArabic: isArabic,
        formattedDate: formattedDate,
        onAccept: onAccept,
        onReject: onReject,
        onSuggestAnotherTime: onSuggestAnotherTime,
        onOpenChat: onOpenChat,
      ),
    );
  }

  @override
  State<ViewingActionBottomSheet> createState() =>
      _ViewingActionBottomSheetState();
}

class _ViewingActionBottomSheetState extends State<ViewingActionBottomSheet> {
  static const _bg = Color(0xFF111315);
  static const _border = Color(0xFF2A2F36);
  static const _primary = Color(0xFFF59E0B);
  static const _secondary = Color(0xFF3B82F6);
  static const _textPrimary = Color(0xFFF9FAFB);
  static const _textSecondary = Color(0xFF9CA3AF);
  static const _success = Color(0xFF22C55E);
  static const _error = Color(0xFFEF4444);

  bool _busy = false;
  String? _errorMsg;

  Future<void> _runAction(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _errorMsg = null;
    });
    try {
      await action();
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _errorMsg = ErrorPresenter.present(
          e,
          isArabic: widget.isArabic,
        ).message;
      });
    }
  }

  String _localizedStatus(String raw, bool ar) {
    return switch (raw.toLowerCase().trim()) {
      'pending' => ar ? 'قيد الانتظار' : 'Pending',
      'confirmed' => ar ? 'مؤكدة' : 'Confirmed',
      'completed' => ar ? 'مكتملة' : 'Completed',
      'rejected' => ar ? 'مرفوضة' : 'Rejected',
      'cancelled' => ar ? 'ملغاة' : 'Cancelled',
      _ => raw,
    };
  }

  @override
  Widget build(BuildContext context) {
    final ar = widget.isArabic;
    final v = widget.viewing;
    final statusLower = v.status.toLowerCase().trim();
    final isIndividual = v.type == 'individual';
    final canAccept =
        isIndividual && statusLower == 'pending' && widget.onAccept != null;
    final canReject = isIndividual &&
        (statusLower == 'pending' || statusLower == 'confirmed') &&
        widget.onReject != null;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.event_available_rounded, color: _secondary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        v.buyerDisplayName,
                        style: const TextStyle(
                          color: _textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        isIndividual
                            ? (ar ? 'طلب معاينة فردية' : 'Individual Viewing')
                            : (ar ? 'معاينة جماعية (Open House)' : 'Open House'),
                        style: const TextStyle(
                          color: _textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _secondary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _localizedStatus(v.status, ar),
                    style: const TextStyle(
                      color: _secondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: _textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        widget.formattedDate,
                        style: const TextStyle(
                          color: _textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  if (v.notes != null && v.notes!.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      v.notes!,
                      style: const TextStyle(
                        color: _textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                  if (v.rejectionReason != null &&
                      v.rejectionReason!.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      v.rejectionReason!,
                      style: const TextStyle(color: _error, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
            if (_errorMsg != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMsg!,
                style: const TextStyle(color: _error, fontSize: 12.5),
              ),
            ],
            const SizedBox(height: 14),
            if (canAccept || canReject)
              Row(
                children: [
                  if (canAccept)
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('viewing_action_accept'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _success,
                          foregroundColor: _bg,
                        ),
                        onPressed: _busy ? null : () => _runAction(widget.onAccept!),
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: Text(ar ? 'قبول' : 'Accept'),
                      ),
                    ),
                  if (canAccept && canReject) const SizedBox(width: 8),
                  if (canReject)
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('viewing_action_reject'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _error,
                          side: const BorderSide(color: _error),
                        ),
                        onPressed: _busy ? null : () => _runAction(widget.onReject!),
                        icon: const Icon(Icons.close_rounded, size: 18),
                        label: Text(ar ? 'رفض' : 'Reject'),
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('viewing_action_suggest_time'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _primary,
                      side: const BorderSide(color: _primary),
                    ),
                    onPressed: _busy
                        ? null
                        : () {
                            Navigator.of(context).pop();
                            widget.onSuggestAnotherTime();
                          },
                    icon: const Icon(Icons.edit_calendar_outlined, size: 18),
                    label: Text(ar ? 'اقتراح موعد آخر' : 'Suggest Time'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('viewing_action_open_chat'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _secondary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _busy
                        ? null
                        : () {
                            Navigator.of(context).pop();
                            widget.onOpenChat();
                          },
                    icon: const Icon(Icons.chat_bubble_outline, size: 18),
                    label: Text(ar ? 'فتح المحادثة' : 'Open Chat'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
