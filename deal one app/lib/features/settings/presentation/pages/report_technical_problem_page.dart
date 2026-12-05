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
import 'package:market_space/features/settings/presentation/utils/device_diagnostics_collector.dart';
import 'package:market_space/features/settings/presentation/widgets/support/evidence_attachment_picker.dart';

/// Dedicated Report a Technical Problem page with structured reproduction fields,
/// screenshot upload, and automatic safe device/app diagnostics collection.
class ReportTechnicalProblemPage extends ConsumerStatefulWidget {
  const ReportTechnicalProblemPage({super.key});

  @override
  ConsumerState<ReportTechnicalProblemPage> createState() =>
      _ReportTechnicalProblemPageState();
}

class _ReportTechnicalProblemPageState
    extends ConsumerState<ReportTechnicalProblemPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _stepsController = TextEditingController();
  final _expectedController = TextEditingController();
  final _actualController = TextEditingController();

  String _subCategory = 'app_crash';
  List<UploadedAttachmentItem> _attachments = const [];
  Map<String, dynamic>? _diagnostics;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadDiagnostics());
  }

  Future<void> _loadDiagnostics() async {
    if (!mounted) return;
    final locale = Localizations.localeOf(context).languageCode;
    final info = await DeviceDiagnosticsCollector.collect(localeCode: locale);
    if (mounted) {
      setState(() => _diagnostics = info);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _stepsController.dispose();
    _expectedController.dispose();
    _actualController.dispose();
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
            category: 'technical',
            subCategory: _subCategory,
            stepsToReproduce: _stepsController.text.trim().isEmpty
                ? null
                : _stepsController.text.trim(),
            expectedBehavior: _expectedController.text.trim().isEmpty
                ? null
                : _expectedController.text.trim(),
            actualBehavior: _actualController.text.trim().isEmpty
                ? null
                : _actualController.text.trim(),
            deviceInfo: _diagnostics,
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
                  isArabic ? 'تم إرسال البلاغ التقني' : 'Technical Report Sent',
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
                    ? 'شكراً لإبلاغنا! تم تسجيل بلاغك مع بيانات التشخيص الآمنة.'
                    : 'Thank you for reporting! Your ticket was created with safe diagnostic metadata.',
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
                      isArabic ? 'رقم التذكرة: ' : 'Ticket Ref: ',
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
                isArabic ? 'عرض تفاصيل البلاغ' : 'View Issue Details',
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

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;

    final categories = <(String, String)>[
      ('app_crash', isArabic ? 'توقف مفاجئ للتطبيق' : 'App Crash / Freeze'),
      (
        'performance',
        isArabic ? 'بطء أو مشاكل في الأداء' : 'Performance / Lag',
      ),
      (
        'login_auth',
        isArabic ? 'مشكلة في تسجيل الدخول أو الجلسة' : 'Login / Session Issue',
      ),
      ('chat_issue', isArabic ? 'مشكلة في المحادثات' : 'Chat / Messaging Bug'),
      (
        'listing_issue',
        isArabic
            ? 'مشكلة في الإعلانات أو رفع الصور'
            : 'Listing / Media Upload Issue',
      ),
      ('ui_bug', isArabic ? 'مشكلة في العرض أو التصميم' : 'UI / Display Bug'),
      ('other', isArabic ? 'مشكلة تقنية أخرى' : 'Other Technical Problem'),
    ];

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic
                  ? 'الإبلاغ عن مشكلة تقنية'
                  : 'Report a Technical Problem',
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
                              isArabic ? 'فئة المشكلة' : 'Issue Category',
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
                                    ? 'عنوان المشكلة'
                                    : 'Issue Title',
                                hint: isArabic
                                    ? 'مثال: خطأ عند رفع صور الإعلان'
                                    : 'e.g., Error uploading listing photo',
                              ),
                              validator: (v) {
                                if (v == null || v.trim().length < 4) {
                                  return isArabic
                                      ? 'يرجى إدخال عنوان واضح (4 أحرف على الأقل)'
                                      : 'Please enter a title (min 4 characters)';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: AppSpacing.md),

                            TextFormField(
                              controller: _descriptionController,
                              enabled: !_submitting,
                              minLines: 3,
                              maxLines: 6,
                              maxLength: 3000,
                              decoration: _fieldDecoration(
                                context,
                                label: isArabic ? 'وصف المشكلة' : 'Description',
                                hint: isArabic
                                    ? 'اشرح المشكلة التقنية التي واجهتها...'
                                    : 'Describe the technical problem you encountered...',
                              ),
                              validator: (v) {
                                if (v == null || v.trim().length < 10) {
                                  return isArabic
                                      ? 'يرجى كتابة وصف من 10 أحرف على الأقل'
                                      : 'Please enter at least 10 characters';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: AppSpacing.md),

                            TextFormField(
                              controller: _stepsController,
                              enabled: !_submitting,
                              minLines: 2,
                              maxLines: 5,
                              maxLength: 2000,
                              decoration: _fieldDecoration(
                                context,
                                label: isArabic
                                    ? 'خطوات تكرار المشكلة (اختياري)'
                                    : 'Steps to Reproduce (Optional)',
                                hint: isArabic
                                    ? '1. افتح الصفحة...\n2. اضغط على...'
                                    : '1. Open page...\n2. Tap button...',
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),

                            TextFormField(
                              controller: _expectedController,
                              enabled: !_submitting,
                              minLines: 2,
                              maxLines: 3,
                              maxLength: 1000,
                              decoration: _fieldDecoration(
                                context,
                                label: isArabic
                                    ? 'السلوك المتوقع (اختياري)'
                                    : 'Expected Behavior (Optional)',
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),

                            TextFormField(
                              controller: _actualController,
                              enabled: !_submitting,
                              minLines: 2,
                              maxLines: 3,
                              maxLength: 1000,
                              decoration: _fieldDecoration(
                                context,
                                label: isArabic
                                    ? 'السلوك الفعلي (اختياري)'
                                    : 'Actual Behavior (Optional)',
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            EvidenceAttachmentPicker(
                              attachments: _attachments,
                              label: isArabic
                                  ? 'إرفاق لقطات شاشة (اختياري)'
                                  : 'Attach Screenshots (Optional)',
                              onChanged: (list) =>
                                  setState(() => _attachments = list),
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            // Safe diagnostics preview
                            if (_diagnostics != null)
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: DealOneTokens.softTileBgOf(context),
                                  borderRadius: AppRadii.md,
                                  border: Border.all(
                                    color: DealOneTokens.cardBorderOf(context),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.info_outline_rounded,
                                          size: 16,
                                          color: DealOneTokens.primaryAccentOf(
                                            context,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            isArabic
                                                ? 'بيانات التشخيص المرفقة تلقائياً (آمنة)'
                                                : 'Safe Diagnostics Auto-Attached',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                              color:
                                                  DealOneTokens.textPrimaryOf(
                                                    context,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'App ${_diagnostics!['appVersion'] ?? '-'} (${_diagnostics!['buildNumber'] ?? '-'}) • '
                                      '${_diagnostics!['os'] ?? '-'} ${_diagnostics!['osVersion'] ?? ''} • '
                                      '${_diagnostics!['deviceModel'] ?? '-'} • '
                                      'Locale: ${_diagnostics!['locale'] ?? '-'}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: DealOneTokens.textSecondaryOf(
                                          context,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      isArabic
                                          ? 'لا يتم تضمين أي كلمات مرور أو رموز جلسة أو بيانات حساسة.'
                                          : 'No passwords, tokens, or sensitive credentials are ever included.',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: DealOneTokens.textSecondaryOf(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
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
                                    : const Icon(
                                        Icons.bug_report_outlined,
                                        size: 19,
                                      ),
                                label: Text(
                                  isArabic
                                      ? 'إرسال البلاغ التقني'
                                      : 'Submit Technical Report',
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
