import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/settings/application/providers/user_settings_providers.dart';
import 'package:market_space/features/settings/presentation/widgets/support/evidence_attachment_picker.dart';

/// Dedicated Submit a Complaint page covering marketplace issues with evidence attachments.
class SubmitComplaintPage extends ConsumerStatefulWidget {
  final String? initialListingId;
  final String? initialUserId;
  final String? initialConversationId;

  const SubmitComplaintPage({
    super.key,
    this.initialListingId,
    this.initialUserId,
    this.initialConversationId,
  });

  @override
  ConsumerState<SubmitComplaintPage> createState() =>
      _SubmitComplaintPageState();
}

class _SubmitComplaintPageState extends ConsumerState<SubmitComplaintPage> {
  static final _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _listingIdController = TextEditingController();
  final _userIdController = TextEditingController();
  final _conversationIdController = TextEditingController();

  String _subCategory = 'fraud';
  List<UploadedAttachmentItem> _attachments = const [];
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialListingId != null) {
      _listingIdController.text = widget.initialListingId!;
    }
    if (widget.initialUserId != null) {
      _userIdController.text = widget.initialUserId!;
    }
    if (widget.initialConversationId != null) {
      _conversationIdController.text = widget.initialConversationId!;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _listingIdController.dispose();
    _userIdController.dispose();
    _conversationIdController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;

    final isArabic = Directionality.of(context) == TextDirection.rtl;
    setState(() => _submitting = true);

    try {
      final created = await ref
          .read(userSettingsRepositoryProvider)
          .createSupportTicket(
            subject: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            category: 'complaint',
            subCategory: _subCategory,
            relatedListingId: _listingIdController.text.trim().isEmpty
                ? null
                : _listingIdController.text.trim(),
            relatedUserId: _userIdController.text.trim().isEmpty
                ? null
                : _userIdController.text.trim(),
            relatedConversationId: _conversationIdController.text.trim().isEmpty
                ? null
                : _conversationIdController.text.trim(),
            attachments: _attachments.map((e) => e.publicUrl).toList(),
          );

      ref.invalidate(supportTicketsProvider);
      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: DealOneTokens.successGreen,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isArabic ? 'تم استلام الشكوى بنجاح' : 'Complaint Submitted',
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isArabic
                    ? 'تم تسجيل شكواك وسيقوم فريق المراجعة بفحصها والرد عليك.'
                    : 'Your complaint has been recorded and will be reviewed by our moderation team.',
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: DealOneTokens.softTileBgOf(ctx),
                  borderRadius: AppRadii.sm,
                ),
                child: Row(
                  children: [
                    Text(
                      isArabic ? 'الرقم المرجعي: ' : 'Reference: ',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Expanded(
                      child: SelectableText(
                        created.referenceNumber,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                if (context.canPop()) context.pop();
              },
              child: Text(isArabic ? 'إغلاق' : 'Close'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: DealOneTokens.navy,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                context.pushReplacement(
                  RouteNames.supportRequestDetailsFor(created.id),
                );
              },
              child: Text(
                isArabic ? 'عرض تفاصيل الشكوى' : 'View Complaint Details',
              ),
            ),
          ],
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
      if (mounted) setState(() => _submitting = false);
    }
  }

  String? _optionalUuidValidator(String? value, bool isArabic) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return null;
    if (!_uuidRegex.hasMatch(trimmed)) {
      return isArabic
          ? 'صيغة المعرّف غير صحيحة (UUID)'
          : 'Invalid ID format (UUID expected)';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;

    final categories = <(String, String)>[
      (
        'fraud',
        isArabic ? 'احتيال أو نشاط مريب' : 'Fraud or Suspicious Activity',
      ),
      (
        'misleading_listing',
        isArabic ? 'إعلان مضلل أو غير مطابق' : 'Misleading Listing',
      ),
      ('seller_complaint', isArabic ? 'شكوى ضد بائع' : 'Seller Complaint'),
      ('buyer_complaint', isArabic ? 'شكوى ضد مشتري' : 'Buyer Complaint'),
      ('harassment', isArabic ? 'مضايقة أو إساءة' : 'Harassment or Abuse'),
      (
        'marketplace_dispute',
        isArabic ? 'نزاع في معاملة' : 'Marketplace Dispute',
      ),
      ('other', isArabic ? 'شكوى أخرى' : 'Other Complaint'),
    ];

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic ? 'تقديم شكوى' : 'Submit a Complaint',
              showBackButton: true,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  hPad,
                  AppSpacing.md,
                  hPad,
                  AppSpacing.xxxl,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: DealOneTokens.cardDecoration(context),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              isArabic ? 'نوع الشكوى' : 'Complaint Category',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: DealOneTokens.textPrimaryOf(context),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            DropdownButtonFormField<String>(
                              initialValue: _subCategory,
                              decoration: _fieldDecoration(context),
                              items: categories
                                  .map(
                                    (c) => DropdownMenuItem(
                                      value: c.$1,
                                      child: Text(c.$2),
                                    ),
                                  )
                                  .toList(),
                              onChanged: _submitting
                                  ? null
                                  : (v) {
                                      if (v != null) {
                                        setState(() => _subCategory = v);
                                      }
                                    },
                            ),
                            const SizedBox(height: AppSpacing.md),

                            TextFormField(
                              controller: _titleController,
                              enabled: !_submitting,
                              maxLength: 200,
                              decoration: _fieldDecoration(
                                context,
                                label: isArabic
                                    ? 'عنوان الشكوى'
                                    : 'Complaint Title',
                                hint: isArabic
                                    ? 'ملخص مختصر للمشكلة'
                                    : 'Brief summary of your complaint',
                              ),
                              validator: (v) {
                                if (v == null || v.trim().length < 4) {
                                  return isArabic
                                      ? 'يرجى إدخال عنوان واضح (4 أحرف على الأقل)'
                                      : 'Please enter a clear title (min 4 characters)';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: AppSpacing.md),

                            TextFormField(
                              controller: _descriptionController,
                              enabled: !_submitting,
                              minLines: 4,
                              maxLines: 8,
                              maxLength: 3000,
                              decoration: _fieldDecoration(
                                context,
                                label: isArabic
                                    ? 'تفاصيل الشكوى'
                                    : 'Complaint Details',
                                hint: isArabic
                                    ? 'اشرح ما حدث بدقة مع التواريخ والتفاصيل المهمة...'
                                    : 'Explain what happened clearly with relevant dates and details...',
                              ),
                              validator: (v) {
                                if (v == null || v.trim().length < 10) {
                                  return isArabic
                                      ? 'يرجى كتابة وصف تفصيلي (10 أحرف على الأقل)'
                                      : 'Please provide at least 10 characters';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: AppSpacing.md),

                            TextFormField(
                              controller: _listingIdController,
                              enabled: !_submitting,
                              decoration: _fieldDecoration(
                                context,
                                label: isArabic
                                    ? 'معرّف الإعلان المرتبط (اختياري)'
                                    : 'Related Listing ID (Optional)',
                                hint: 'UUID',
                              ),
                              validator: (v) =>
                                  _optionalUuidValidator(v, isArabic),
                            ),
                            const SizedBox(height: AppSpacing.md),

                            TextFormField(
                              controller: _userIdController,
                              enabled: !_submitting,
                              decoration: _fieldDecoration(
                                context,
                                label: isArabic
                                    ? 'معرّف البائع أو المستخدم (اختياري)'
                                    : 'Related Seller / User ID (Optional)',
                                hint: 'UUID',
                              ),
                              validator: (v) =>
                                  _optionalUuidValidator(v, isArabic),
                            ),
                            const SizedBox(height: AppSpacing.md),

                            TextFormField(
                              controller: _conversationIdController,
                              enabled: !_submitting,
                              decoration: _fieldDecoration(
                                context,
                                label: isArabic
                                    ? 'معرّف المحادثة المرتبطة (اختياري)'
                                    : 'Related Chat ID (Optional)',
                                hint: 'UUID',
                              ),
                              validator: (v) =>
                                  _optionalUuidValidator(v, isArabic),
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            EvidenceAttachmentPicker(
                              attachments: _attachments,
                              label: isArabic
                                  ? 'إرفاق أدلة أو لقطات شاشة (اختياري)'
                                  : 'Attach Evidence or Screenshots (Optional)',
                              onChanged: (list) =>
                                  setState(() => _attachments = list),
                            ),
                            const SizedBox(height: AppSpacing.xl),

                            ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: DealOneTokens.buttonMinHeight,
                              ),
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: DealOneTokens.navy,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: AppRadii.md,
                                  ),
                                ),
                                onPressed: _submitting ? null : _submit,
                                icon: _submitting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.send_rounded, size: 18),
                                label: Text(
                                  isArabic
                                      ? 'إرسال الشكوى'
                                      : 'Submit Complaint',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(
    BuildContext context, {
    String? label,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: DealOneTokens.inputFillOf(context),
      border: OutlineInputBorder(
        borderRadius: AppRadii.md,
        borderSide: BorderSide(color: DealOneTokens.cardBorderOf(context)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadii.md,
        borderSide: BorderSide(color: DealOneTokens.cardBorderOf(context)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadii.md,
        borderSide: BorderSide(
          color: DealOneTokens.primaryAccentOf(context),
          width: 1.5,
        ),
      ),
    );
  }
}
