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
import 'package:market_space/features/settings/presentation/widgets/security/password_input_field.dart';
import 'package:market_space/features/settings/presentation/widgets/security/password_strength_indicator.dart';
import 'package:market_space/features/settings/presentation/widgets/security/security_status_card.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Dedicated user-level Account Security page.
/// Supports both setting an initial password (for OTP-only accounts) and changing
/// an existing password, plus displaying security posture and linking to Active Sessions.
class AccountSecurityPage extends ConsumerStatefulWidget {
  const AccountSecurityPage({super.key});

  @override
  ConsumerState<AccountSecurityPage> createState() =>
      _AccountSecurityPageState();
}

class _AccountSecurityPageState extends ConsumerState<AccountSecurityPage> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isSubmitting = false;
  String _newPasswordDraft = '';

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submitPassword(bool hasPassword) async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    final isArabic = Directionality.of(context) == TextDirection.rtl;
    setState(() => _isSubmitting = true);

    try {
      final repo = ref.read(userSettingsRepositoryProvider);
      if (hasPassword) {
        await repo.changePassword(
          currentPassword: _currentPasswordController.text,
          newPassword: _newPasswordController.text,
        );
      } else {
        await repo.setPassword(newPassword: _newPasswordController.text);
      }

      ref.invalidate(userSettingsProvider);
      ref.invalidate(userActiveSessionsProvider);

      if (!mounted) return;
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      setState(() => _newPasswordDraft = '');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasPassword
                ? (isArabic
                      ? 'تم تغيير كلمة المرور بنجاح وإنهاء الجلسات الأخرى.'
                      : 'Password changed successfully. Other sessions were revoked.')
                : (isArabic
                      ? 'تم تعيين كلمة المرور بنجاح.'
                      : 'Password set successfully.'),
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
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final settingsAsync = ref.watch(userSettingsProvider);
    final sessionsAsync = ref.watch(userActiveSessionsProvider);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic ? 'أمان الحساب' : 'Account Security',
              showBackButton: true,
            ),
            Expanded(
              child: RefreshIndicator(
                color: DealOneTokens.navy,
                onRefresh: () async {
                  ref.invalidate(userSettingsProvider);
                  ref.invalidate(userActiveSessionsProvider);
                },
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
                        child: settingsAsync.when(
                          loading: () => const Padding(
                            padding: EdgeInsets.symmetric(vertical: 48),
                            child: Center(child: DealOneDotLoader()),
                          ),
                          error: (err, _) => DealOneErrorStateView(
                            error: err,
                            onRetry: () => ref.invalidate(userSettingsProvider),
                          ),
                          data: (settings) {
                            final hasPassword = settings.hasPassword;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SecurityStatusCard(
                                  settings: settings,
                                  activeSessionsCount:
                                      sessionsAsync.valueOrNull?.length,
                                  onManageSessionsTap: () =>
                                      context.push(RouteNames.activeSessions),
                                ),
                                const SizedBox(height: AppSpacing.lg),

                                // Password form card
                                Container(
                                  padding: const EdgeInsets.all(AppSpacing.lg),
                                  decoration: DealOneTokens.cardDecoration(
                                    context,
                                  ),
                                  child: Form(
                                    key: _formKey,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          hasPassword
                                              ? (isArabic
                                                    ? 'تغيير كلمة المرور'
                                                    : 'Change Password')
                                              : (isArabic
                                                    ? 'تعيين كلمة مرور للحساب'
                                                    : 'Set Account Password'),
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                            color: DealOneTokens.textPrimaryOf(
                                              context,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          hasPassword
                                              ? (isArabic
                                                    ? 'عند تغيير كلمة المرور، سيتم تسجيل الخروج تلقائياً من جميع الأجهزة الأخرى.'
                                                    : 'Changing your password will automatically sign out all other devices.')
                                              : (isArabic
                                                    ? 'أضف كلمة مرور قوية لتأمين حسابك وتمكين تسجيل الدخول بكلمة المرور.'
                                                    : 'Add a strong password to protect your account and enable password login.'),
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color:
                                                DealOneTokens.textSecondaryOf(
                                                  context,
                                                ),
                                          ),
                                        ),
                                        const SizedBox(height: AppSpacing.lg),

                                        if (hasPassword) ...[
                                          PasswordInputField(
                                            controller:
                                                _currentPasswordController,
                                            label: isArabic
                                                ? 'كلمة المرور الحالية'
                                                : 'Current Password',
                                            enabled: !_isSubmitting,
                                            validator: (v) {
                                              if (v == null || v.isEmpty) {
                                                return isArabic
                                                    ? 'يرجى إدخال كلمة المرور الحالية'
                                                    : 'Please enter your current password';
                                              }
                                              return null;
                                            },
                                          ),
                                          const SizedBox(height: AppSpacing.md),
                                        ],

                                        PasswordInputField(
                                          controller: _newPasswordController,
                                          label: isArabic
                                              ? 'كلمة المرور الجديدة'
                                              : 'New Password',
                                          enabled: !_isSubmitting,
                                          onChanged: (v) => setState(
                                            () => _newPasswordDraft = v,
                                          ),
                                          validator: (v) {
                                            if (v == null || v.length < 8) {
                                              return isArabic
                                                  ? 'يجب أن تتكون كلمة المرور من 8 أحرف على الأقل'
                                                  : 'Password must be at least 8 characters';
                                            }
                                            if (hasPassword &&
                                                v ==
                                                    _currentPasswordController
                                                        .text) {
                                              return isArabic
                                                  ? 'يجب أن تختلف كلمة المرور الجديدة عن الحالية'
                                                  : 'New password must differ from current password';
                                            }
                                            return null;
                                          },
                                        ),
                                        const SizedBox(height: AppSpacing.sm),
                                        PasswordStrengthIndicator(
                                          password: _newPasswordDraft,
                                        ),
                                        const SizedBox(height: AppSpacing.md),

                                        PasswordInputField(
                                          controller:
                                              _confirmPasswordController,
                                          label: isArabic
                                              ? 'تأكيد كلمة المرور الجديدة'
                                              : 'Confirm New Password',
                                          textInputAction: TextInputAction.done,
                                          enabled: !_isSubmitting,
                                          validator: (v) {
                                            if (v == null || v.isEmpty) {
                                              return isArabic
                                                  ? 'يرجى تأكيد كلمة المرور'
                                                  : 'Please confirm your password';
                                            }
                                            if (v !=
                                                _newPasswordController.text) {
                                              return isArabic
                                                  ? 'كلمتا المرور غير متطابقتين'
                                                  : 'Passwords do not match';
                                            }
                                            return null;
                                          },
                                        ),
                                        const SizedBox(height: AppSpacing.lg),

                                        ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            minHeight:
                                                DealOneTokens.buttonMinHeight,
                                          ),
                                          child: ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  DealOneTokens.navy,
                                              foregroundColor: Colors.white,
                                              elevation: 0,
                                              shape:
                                                  const RoundedRectangleBorder(
                                                    borderRadius: AppRadii.md,
                                                  ),
                                            ),
                                            onPressed: _isSubmitting
                                                ? null
                                                : () => _submitPassword(
                                                    hasPassword,
                                                  ),
                                            icon: _isSubmitting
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
                                                    Icons.lock_reset_rounded,
                                                    size: 20,
                                                  ),
                                            label: Text(
                                              hasPassword
                                                  ? (isArabic
                                                        ? 'تحديث كلمة المرور'
                                                        : 'Update Password')
                                                  : (isArabic
                                                        ? 'تعيين كلمة المرور'
                                                        : 'Set Password'),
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
                              ],
                            );
                          },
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
