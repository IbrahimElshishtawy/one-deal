import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/auth/presentation/providers/auth_providers.dart';
import 'package:market_space/features/settings/application/providers/user_settings_providers.dart';
import 'package:market_space/features/settings/domain/entities/user_settings_entities.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Secure Account Deletion page backed by:
/// - `GET /users/me/deletion-eligibility`
/// - `POST /users/me/delete-account`
class DeleteAccountPage extends ConsumerStatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  ConsumerState<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends ConsumerState<DeleteAccountPage> {
  final _formKey = GlobalKey<FormState>();
  final _passwordCtrl = TextEditingController();
  final _phraseCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();

  bool _confirmUnderstood = false;
  bool _acknowledgeActiveListings = false;
  bool _submitting = false;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _phraseCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitDeletion(DeletionEligibilityEntity eligibility) async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    if (!_formKey.currentState!.validate()) return;
    if (!_confirmUnderstood) {
      _showSnack(
        isArabic
            ? 'يرجى تأكيد فهمك لعواقب حذف الحساب'
            : 'Please confirm that you understand the consequences',
        isError: true,
      );
      return;
    }
    if (eligibility.activeListingsCount > 0 && !_acknowledgeActiveListings) {
      _showSnack(
        isArabic
            ? 'يرجى تأكيد أرشفة إعلاناتك النشطة للمتابعة'
            : 'Please acknowledge archiving your active listings',
        isError: true,
      );
      return;
    }

    final finalConfirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isArabic
              ? 'تأكيد نهائي لحذف الحساب'
              : 'Final Account Deletion Confirmation',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          isArabic
              ? 'سيتم إنهاء جميع جلساتك النشطة وإخفاء بياناتك الشخصية فوراً. هل تريد المتابعة؟'
              : 'All active sessions will be revoked and your personal data anonymized immediately. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: DealOneTokens.dangerRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isArabic ? 'حذف الحساب' : 'Delete Account'),
          ),
        ],
      ),
    );

    if (finalConfirm != true || !mounted) return;

    setState(() => _submitting = true);
    try {
      await ref
          .read(userSettingsRepositoryProvider)
          .deleteAccountSecurely(
            confirmUnderstood: true,
            password: eligibility.requiresPasswordVerification
                ? _passwordCtrl.text
                : null,
            confirmationPhrase: eligibility.requiresConfirmationPhrase
                ? _phraseCtrl.text.trim()
                : null,
            reason: _reasonCtrl.text.trim(),
            acknowledgeActiveListings: _acknowledgeActiveListings,
          );
      await ref.read(authControllerProvider.notifier).logout();
      if (!mounted) return;
      context.go(RouteNames.signUp);
    } catch (err) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _showSnack(
        ErrorPresenter.present(err, isArabic: isArabic).message,
        isError: true,
      );
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? DealOneTokens.dangerRed : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final eligibilityAsync = ref.watch(deletionEligibilityProvider);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic ? 'حذف الحساب' : 'Delete Account',
              showBackButton: true,
            ),
            Expanded(
              child: eligibilityAsync.when(
                loading: () => const Center(child: DealOneDotLoader()),
                error: (err, _) => DealOneErrorStateView(
                  error: err,
                  onRetry: () => ref.invalidate(deletionEligibilityProvider),
                ),
                data: (eligibility) => ListView(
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Consequences & Data Retention Warning
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: DealOneTokens.dangerRed.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: AppRadii.lg,
                                  border: Border.all(
                                    color: DealOneTokens.dangerRed.withValues(
                                      alpha: 0.35,
                                    ),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.warning_amber_rounded,
                                          color: DealOneTokens.dangerRed,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            isArabic
                                                ? 'تنبيه هام قبل حذف الحساب'
                                                : 'Important Notice Before Deleting',
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: DealOneTokens.dangerRed,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      isArabic
                                          ? eligibility.retentionNoticeAr
                                          : eligibility.retentionNoticeEn,
                                      style: TextStyle(
                                        fontSize: 13,
                                        height: 1.55,
                                        color: DealOneTokens.textPrimaryOf(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),

                              // Marketplace Obligations Summary
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: DealOneTokens.cardDecoration(
                                  context,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isArabic
                                          ? 'ملخص حالة حسابك الحالية'
                                          : 'Current Account Obligations',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: DealOneTokens.textPrimaryOf(
                                          context,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    _ObligationRow(
                                      label: isArabic
                                          ? 'الإعلانات النشطة (سيتم أرشفتها)'
                                          : 'Active Listings (will be archived)',
                                      count: eligibility.activeListingsCount,
                                    ),
                                    _ObligationRow(
                                      label: isArabic
                                          ? 'المعاينات المؤكدة النشطة'
                                          : 'Active Confirmed Inspections',
                                      count: eligibility
                                          .activeConfirmedBookingsCount,
                                      isBlocking:
                                          eligibility
                                              .activeConfirmedBookingsCount >
                                          0,
                                    ),
                                    _ObligationRow(
                                      label: isArabic
                                          ? 'الطلبات قيد الانتظار'
                                          : 'Pending Appointments',
                                      count: eligibility.pendingBookingsCount,
                                    ),
                                    _ObligationRow(
                                      label: isArabic
                                          ? 'طلبات الأسعار المفتوحة'
                                          : 'Open Quote Requests',
                                      count: eligibility.openRfqsCount,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),

                              if (!eligibility.canDeleteImmediately)
                                Container(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  decoration: BoxDecoration(
                                    color: AppColors.warningOf(context)
                                        .withValues(alpha: 0.14),
                                    borderRadius: AppRadii.lg,
                                  ),
                                  child: Text(
                                    isArabic
                                        ? 'لا يمكن حذف الحساب حالياً لوجود مواعيد معاينة مؤكدة ونشطة. يرجى إكمالها أو إلغاؤها من صفحة «طلباتي ومعايناتي» أولاً.'
                                        : 'Account cannot be deleted while confirmed inspections are active. Please complete or cancel them in "My Requests & Inspections" first.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: DealOneTokens.textPrimaryOf(
                                        context,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  decoration: DealOneTokens.cardDecoration(
                                    context,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (eligibility
                                          .requiresPasswordVerification)
                                        TextFormField(
                                          key: const Key(
                                            'delete_account_password_field',
                                          ),
                                          controller: _passwordCtrl,
                                          obscureText: true,
                                          enabled: !_submitting,
                                          decoration: InputDecoration(
                                            labelText: isArabic
                                                ? 'كلمة المرور الحالية للتحقق'
                                                : 'Current Password (Required)',
                                            border: const OutlineInputBorder(
                                              borderRadius: AppRadii.md,
                                            ),
                                          ),
                                          validator: (v) =>
                                              (v == null || v.isEmpty)
                                              ? (isArabic
                                                    ? 'كلمة المرور مطلوبة'
                                                    : 'Password is required')
                                              : null,
                                        )
                                      else
                                        TextFormField(
                                          key: const Key(
                                            'delete_account_phrase_field',
                                          ),
                                          controller: _phraseCtrl,
                                          enabled: !_submitting,
                                          decoration: InputDecoration(
                                            labelText: isArabic
                                                ? 'اكتب كلمة «حذف» أو «DELETE» للتأكيد'
                                                : 'Type "DELETE" to confirm',
                                            border: const OutlineInputBorder(
                                              borderRadius: AppRadii.md,
                                            ),
                                          ),
                                          validator: (v) {
                                            final val = (v ?? '')
                                                .trim()
                                                .toUpperCase();
                                            if (val != 'DELETE' &&
                                                val != 'حذف') {
                                              return isArabic
                                                  ? 'يرجى كتابة «حذف» أو «DELETE»'
                                                  : 'Please type DELETE';
                                            }
                                            return null;
                                          },
                                        ),
                                      const SizedBox(height: AppSpacing.md),
                                      TextFormField(
                                        controller: _reasonCtrl,
                                        enabled: !_submitting,
                                        maxLines: 2,
                                        decoration: InputDecoration(
                                          labelText: isArabic
                                              ? 'سبب حذف الحساب (اختياري)'
                                              : 'Reason for leaving (Optional)',
                                          border: const OutlineInputBorder(
                                            borderRadius: AppRadii.md,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                      if (eligibility.activeListingsCount > 0)
                                        CheckboxListTile(
                                          contentPadding: EdgeInsets.zero,
                                          controlAffinity:
                                              ListTileControlAffinity.leading,
                                          value: _acknowledgeActiveListings,
                                          onChanged: _submitting
                                              ? null
                                              : (v) => setState(
                                                  () =>
                                                      _acknowledgeActiveListings =
                                                          v ?? false,
                                                ),
                                          title: Text(
                                            isArabic
                                                ? 'أوافق على أرشفة إعلاناتي النشطة (${eligibility.activeListingsCount}) عند حذف الحساب'
                                                : 'I acknowledge my ${eligibility.activeListingsCount} active listings will be archived',
                                            style: const TextStyle(
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                      CheckboxListTile(
                                        key: const Key(
                                          'delete_account_confirm_checkbox',
                                        ),
                                        contentPadding: EdgeInsets.zero,
                                        controlAffinity:
                                            ListTileControlAffinity.leading,
                                        value: _confirmUnderstood,
                                        onChanged: _submitting
                                            ? null
                                            : (v) => setState(
                                                () => _confirmUnderstood =
                                                    v ?? false,
                                              ),
                                        title: Text(
                                          isArabic
                                              ? 'أفهم أن حذف الحساب إجراء دائم وسيتم إنهاء جميع الجلسات النشطة'
                                              : 'I understand account deletion is permanent and all sessions will be revoked',
                                          style: const TextStyle(fontSize: 13),
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      FilledButton.icon(
                                        key: const Key(
                                          'delete_account_submit_button',
                                        ),
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              DealOneTokens.dangerRed,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 14,
                                          ),
                                          shape: const RoundedRectangleBorder(
                                            borderRadius: AppRadii.md,
                                          ),
                                        ),
                                        onPressed: _submitting
                                            ? null
                                            : () =>
                                                  _submitDeletion(eligibility),
                                        icon: _submitting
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
                                                Icons.delete_forever_rounded,
                                              ),
                                        label: Text(
                                          isArabic
                                              ? 'حذف حسابي نهائياً'
                                              : 'Permanently Delete Account',
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ObligationRow extends StatelessWidget {
  final String label;
  final int count;
  final bool isBlocking;

  const _ObligationRow({
    required this.label,
    required this.count,
    this.isBlocking = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
          ),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: isBlocking
                  ? DealOneTokens.dangerRed
                  : DealOneTokens.textPrimaryOf(context),
            ),
          ),
        ],
      ),
    );
  }
}
