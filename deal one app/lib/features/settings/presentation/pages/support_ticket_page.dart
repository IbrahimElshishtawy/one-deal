import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/settings/application/providers/user_settings_providers.dart';

/// Create a new Support Ticket / Complaint / Technical Issue Report via
/// `POST /support/tickets`.
class SupportTicketPage extends ConsumerStatefulWidget {
  final String initialCategory;
  final String? initialListingId;

  const SupportTicketPage({
    super.key,
    this.initialCategory = 'general',
    this.initialListingId,
  });

  @override
  ConsumerState<SupportTicketPage> createState() => _SupportTicketPageState();
}

class _SupportTicketPageState extends ConsumerState<SupportTicketPage> {
  final _formKey = GlobalKey<FormState>();
  final _subjectCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final _listingIdCtrl = TextEditingController();

  late String _category;
  bool _submitting = false;

  static const _categories = [
    'general',
    'complaint',
    'technical',
    'listing',
    'account',
    'verification',
  ];

  @override
  void initState() {
    super.initState();
    _category = _categories.contains(widget.initialCategory)
        ? widget.initialCategory
        : 'general';
    if (widget.initialListingId != null) {
      _listingIdCtrl.text = widget.initialListingId!;
    }
  }

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _descriptionCtrl.dispose();
    _listingIdCtrl.dispose();
    super.dispose();
  }

  String _categoryLabel(String cat, bool isArabic) {
    return switch (cat) {
      'complaint' => isArabic ? 'شكوى' : 'Complaint',
      'technical' => isArabic ? 'مشكلة تقنية' : 'Technical Issue',
      'listing' => isArabic ? 'بلاغ عن إعلان' : 'Listing Issue',
      'account' => isArabic ? 'الحساب والأمان' : 'Account & Security',
      'verification' =>
        isArabic ? 'التوثيق وحساب البائع' : 'Seller Verification',
      _ => isArabic ? 'استفسار عام' : 'General Support',
    };
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    setState(() => _submitting = true);

    try {
      await ref
          .read(userSettingsRepositoryProvider)
          .createSupportTicket(
            subject: _subjectCtrl.text.trim(),
            description: _descriptionCtrl.text.trim(),
            category: _category,
            relatedListingId: _listingIdCtrl.text.trim().isEmpty
                ? null
                : _listingIdCtrl.text.trim(),
          );
      ref.invalidate(supportTicketsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم إرسال تذكرة الدعم بنجاح وسيتم مراجعتها قريباً'
                : 'Support ticket submitted successfully',
          ),
        ),
      );
      if (context.canPop()) context.pop();
    } catch (err) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ErrorPresenter.present(err, isArabic: isArabic).message,
          ),
          backgroundColor: DealOneTokens.dangerRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic ? 'إنشاء تذكرة دعم' : 'New Support Ticket',
              showBackButton: true,
            ),
            Expanded(
              child: ListView(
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
                      child: Form(
                        key: _formKey,
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: DealOneTokens.cardDecoration(context),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                isArabic ? 'التصنيف' : 'Category',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: DealOneTokens.textPrimaryOf(context),
                                ),
                              ),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<String>(
                                initialValue: _category,
                                decoration: const InputDecoration(
                                  border: OutlineInputBorder(
                                    borderRadius: AppRadii.md,
                                  ),
                                ),
                                items: _categories
                                    .map(
                                      (cat) => DropdownMenuItem<String>(
                                        value: cat,
                                        child: Text(
                                          _categoryLabel(cat, isArabic),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: _submitting
                                    ? null
                                    : (v) {
                                        if (v != null) {
                                          setState(() => _category = v);
                                        }
                                      },
                              ),
                              const SizedBox(height: AppSpacing.md),
                              TextFormField(
                                key: const Key('support_ticket_subject_field'),
                                controller: _subjectCtrl,
                                enabled: !_submitting,
                                maxLength: 200,
                                decoration: InputDecoration(
                                  labelText: isArabic ? 'العنوان' : 'Subject',
                                  border: const OutlineInputBorder(
                                    borderRadius: AppRadii.md,
                                  ),
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().length < 4) {
                                    return isArabic
                                        ? 'يرجى إدخال عنوان واضح (4 أحرف على الأقل)'
                                        : 'Please enter a subject (min 4 characters)';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: AppSpacing.md),
                              TextFormField(
                                key: const Key(
                                  'support_ticket_description_field',
                                ),
                                controller: _descriptionCtrl,
                                enabled: !_submitting,
                                minLines: 4,
                                maxLines: 8,
                                maxLength: 3000,
                                decoration: InputDecoration(
                                  labelText: isArabic
                                      ? 'تفاصيل المشكلة أو الشكوى'
                                      : 'Description',
                                  alignLabelWithHint: true,
                                  border: const OutlineInputBorder(
                                    borderRadius: AppRadii.md,
                                  ),
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().length < 10) {
                                    return isArabic
                                        ? 'يرجى كتابة تفاصيل كافية (10 أحرف على الأقل)'
                                        : 'Please provide at least 10 characters';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: AppSpacing.md),
                              TextFormField(
                                controller: _listingIdCtrl,
                                enabled: !_submitting,
                                decoration: InputDecoration(
                                  labelText: isArabic
                                      ? 'معرّف الإعلان المرتبط (اختياري)'
                                      : 'Related Listing ID (Optional)',
                                  border: const OutlineInputBorder(
                                    borderRadius: AppRadii.md,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              FilledButton.icon(
                                key: const Key('support_ticket_submit_button'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: DealOneTokens.navy,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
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
                                  isArabic ? 'إرسال التذكرة' : 'Submit Ticket',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
