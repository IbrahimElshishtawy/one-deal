import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/seller_settings/application/providers/seller_settings_providers.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Security & Privacy Page: Change Password, Active Sessions (with individual
/// Revoke & Logout All Devices), and 14-day Account Closure Request workflow.
class SecurityPrivacyPage extends ConsumerStatefulWidget {
  const SecurityPrivacyPage({super.key});

  @override
  ConsumerState<SecurityPrivacyPage> createState() =>
      _SecurityPrivacyPageState();
}

class _SecurityPrivacyPageState extends ConsumerState<SecurityPrivacyPage> {
  bool _isBusy = false;

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? DealOneTokens.dangerRed : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openChangePasswordDialog() async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isArabic ? 'تغيير كلمة المرور' : 'Change Password',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: currentCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: isArabic
                      ? 'كلمة المرور الحالية'
                      : 'Current Password',
                  border: const OutlineInputBorder(borderRadius: AppRadii.md),
                ),
                validator: (v) => (v == null || v.isEmpty)
                    ? (isArabic ? 'مطلوب' : 'Required')
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: newCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: isArabic ? 'كلمة المرور الجديدة' : 'New Password',
                  border: const OutlineInputBorder(borderRadius: AppRadii.md),
                ),
                validator: (v) => (v == null || v.length < 8)
                    ? (isArabic
                          ? 'يجب أن تكون 8 أحرف على الأقل'
                          : 'At least 8 characters')
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: DealOneTokens.navy,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: Text(isArabic ? 'تحديث' : 'Update'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await ref
            .read(sellerSettingsRepositoryProvider)
            .changePassword(
              currentPassword: currentCtrl.text,
              newPassword: newCtrl.text,
            );
        _snack(
          isArabic
              ? 'تم تحديث كلمة المرور بنجاح'
              : 'Password updated successfully',
        );
      } catch (err) {
        _snack(
          ErrorPresenter.present(err, isArabic: isArabic).message,
          isError: true,
        );
      }
    }
    currentCtrl.dispose();
    newCtrl.dispose();
  }

  Future<void> _revokeSession(String sessionId) async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    setState(() => _isBusy = true);
    try {
      await ref.read(sellerSettingsRepositoryProvider).revokeSession(sessionId);
      ref.invalidate(activeSessionsProvider);
      _snack(isArabic ? 'تم إنهاء الجلسة' : 'Session revoked');
    } catch (err) {
      _snack(
        ErrorPresenter.present(err, isArabic: isArabic).message,
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _terminateAllSessions() async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isArabic ? 'تسجيل الخروج من جميع الأجهزة' : 'Logout All Devices',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          isArabic
              ? 'سيتم إنهاء جميع الجلسات النشطة على كل الأجهزة. هل تريد المتابعة؟'
              : 'All active sessions on all devices will be revoked. Continue?',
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
            child: Text(isArabic ? 'إنهاء الكل' : 'Logout All'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _isBusy = true);
    try {
      await ref.read(sellerSettingsRepositoryProvider).terminateAllSessions();
      ref.invalidate(activeSessionsProvider);
      _snack(
        isArabic
            ? 'تم إنهاء جميع الجلسات النشطة'
            : 'All active sessions revoked',
      );
    } catch (err) {
      _snack(
        ErrorPresenter.present(err, isArabic: isArabic).message,
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _requestClosure() async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final reasonCtrl = TextEditingController();
    var understood = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            isArabic ? 'طلب إغلاق الحساب' : 'Request Account Closure',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isArabic
                    ? 'يخضع إغلاق الحساب لفترة انتظار مدتها 14 يوماً. سيتم إخفاء إعلاناتك مع الاحتفاظ بالسجلات القانونية اللازمة.'
                    : 'Account closure has a 14-day cooling-off period. Your listings will be hidden while legally required records are retained.',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: isArabic ? 'السبب (اختياري)' : 'Reason (optional)',
                  border: const OutlineInputBorder(borderRadius: AppRadii.md),
                ),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: understood,
                onChanged: (v) => setDialogState(() => understood = v == true),
                title: Text(
                  isArabic
                      ? 'أفهم تأثير إغلاق الحساب على الإعلانات والمحادثات'
                      : 'I understand the impact on listings and chats',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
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
              onPressed: understood ? () => Navigator.of(ctx).pop(true) : null,
              child: Text(isArabic ? 'تقديم الطلب' : 'Submit Request'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await ref
            .read(sellerSettingsRepositoryProvider)
            .requestAccountClosure(
              reason: reasonCtrl.text.trim(),
              confirmUnderstood: true,
            );
        ref.invalidate(accountClosureStatusProvider);
        _snack(
          isArabic
              ? 'تم تقديم طلب إغلاق الحساب (فترة الانتظار 14 يوماً)'
              : 'Account closure requested (14-day cooling-off period)',
        );
      } catch (err) {
        _snack(
          ErrorPresenter.present(err, isArabic: isArabic).message,
          isError: true,
        );
      }
    }
    reasonCtrl.dispose();
  }

  Future<void> _cancelClosure() async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    try {
      await ref.read(sellerSettingsRepositoryProvider).cancelAccountClosure();
      ref.invalidate(accountClosureStatusProvider);
      _snack(
        isArabic ? 'تم إلغاء طلب إغلاق الحساب' : 'Account closure cancelled',
      );
    } catch (err) {
      _snack(
        ErrorPresenter.present(err, isArabic: isArabic).message,
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final sessionsAsync = ref.watch(activeSessionsProvider);
    final closureAsync = ref.watch(accountClosureStatusProvider);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        elevation: 0,
        title: Text(
          isArabic ? 'الأمان والخصوصية' : 'Security & Privacy',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: DealOneTokens.textPrimaryOf(context),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          // Password Card
          Material(
            color: DealOneTokens.cardSurfaceOf(context),
            shape: RoundedRectangleBorder(
              borderRadius: AppRadii.lg,
              side: BorderSide(color: DealOneTokens.cardBorderOf(context)),
            ),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              key: const Key('security_change_password_tile'),
              leading: const Icon(Icons.lock_outline_rounded),
              title: Text(
                isArabic ? 'تغيير كلمة المرور' : 'Change Password',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                isArabic
                    ? 'يتطلب التحقق من كلمة المرور الحالية'
                    : 'Requires verifying your current password',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _openChangePasswordDialog,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text(
                  isArabic ? 'الجلسات النشطة' : 'Active Sessions',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
              ),
              TextButton.icon(
                key: const Key('security_logout_all_button'),
                onPressed: _isBusy ? null : _terminateAllSessions,
                icon: const Icon(
                  Icons.logout_rounded,
                  size: 16,
                  color: DealOneTokens.dangerRed,
                ),
                label: Text(
                  isArabic ? 'إنهاء الكل' : 'Logout All',
                  style: const TextStyle(color: DealOneTokens.dangerRed),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          sessionsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: AppLoadingIndicator()),
            ),
            error: (err, _) => DealOneErrorStateView(
              error: err,
              onRetry: () => ref.invalidate(activeSessionsProvider),
            ),
            data: (sessions) {
              if (sessions.isEmpty) {
                return Text(
                  isArabic ? 'لا توجد جلسات نشطة.' : 'No active sessions.',
                );
              }
              return Column(
                children: sessions
                    .map(
                      (s) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: DealOneTokens.cardSurfaceOf(context),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppRadii.md,
                            side: BorderSide(
                              color: DealOneTokens.cardBorderOf(context),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            leading: const Icon(Icons.devices_rounded),
                            title: Text(
                              s.userAgent?.isNotEmpty == true
                                  ? s.userAgent!
                                  : (isArabic
                                        ? 'جهاز متصل'
                                        : 'Connected Device'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              'IP: ${s.ipAddress}',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            trailing: IconButton(
                              key: Key('revoke_session_${s.id}'),
                              icon: const Icon(
                                Icons.close_rounded,
                                color: DealOneTokens.dangerRed,
                              ),
                              tooltip: isArabic ? 'إنهاء الجلسة' : 'Revoke',
                              onPressed: _isBusy
                                  ? null
                                  : () => _revokeSession(s.id),
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
          const SizedBox(height: AppSpacing.xl),
          // Account Closure Workflow
          closureAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (status) => Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: DealOneTokens.dangerRed.withValues(alpha: 0.06),
                borderRadius: AppRadii.lg,
                border: Border.all(
                  color: DealOneTokens.dangerRed.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isArabic ? 'إغلاق الحساب' : 'Account Closure',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      color: DealOneTokens.dangerRed,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (status.hasPendingRequest) ...[
                    Text(
                      isArabic
                          ? 'لديك طلب إغلاق حساب قيد الانتظار (فترة الانتظار ${status.coolingOffDays} يوماً).'
                          : 'You have a pending account closure request (${status.coolingOffDays}-day cooling-off).',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      key: const Key('cancel_account_closure_button'),
                      onPressed: _cancelClosure,
                      child: Text(
                        isArabic
                            ? 'إلغاء طلب الإغلاق'
                            : 'Cancel Closure Request',
                      ),
                    ),
                  ] else ...[
                    Text(
                      isArabic
                          ? 'تقديم طلب لإغلاق الحساب مع فترة انتظار 14 يوماً قبل التنفيذ.'
                          : 'Submit an account closure request with a 14-day cooling-off period.',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      key: const Key('request_account_closure_button'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: DealOneTokens.dangerRed,
                        side: const BorderSide(color: DealOneTokens.dangerRed),
                      ),
                      onPressed: _requestClosure,
                      icon: const Icon(Icons.delete_forever_outlined, size: 18),
                      label: Text(
                        isArabic
                            ? 'طلب إغلاق الحساب'
                            : 'Request Account Closure',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
