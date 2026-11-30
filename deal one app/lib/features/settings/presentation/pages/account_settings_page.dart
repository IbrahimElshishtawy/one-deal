import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/accounts/presentation/providers/user_profile_providers.dart';
import 'package:market_space/features/settings/application/providers/user_settings_providers.dart';
import 'package:market_space/features/settings/presentation/widgets/settings_section_card.dart';
import 'package:market_space/features/settings/presentation/widgets/settings_tile.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Account Settings page: Personal Info, Phone/Email status, Password,
/// Security & Active Sessions, and Account Deletion.
class AccountSettingsPage extends ConsumerWidget {
  const AccountSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final profileAsync = ref.watch(userProfileProvider);
    final settingsAsync = ref.watch(userSettingsProvider);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic ? 'إعدادات الحساب' : 'Account Settings',
              showBackButton: true,
            ),
            Expanded(
              child: RefreshIndicator(
                color: DealOneTokens.navy,
                onRefresh: () async {
                  ref.invalidate(userProfileProvider);
                  ref.invalidate(userSettingsProvider);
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
                        child: profileAsync.when(
                          loading: () => const Padding(
                            padding: EdgeInsets.symmetric(vertical: 48),
                            child: Center(child: DealOneDotLoader()),
                          ),
                          error: (err, _) => DealOneErrorStateView(
                            error: err,
                            onRetry: () => ref.invalidate(userProfileProvider),
                          ),
                          data: (profile) {
                            final settings = settingsAsync.valueOrNull;
                            final phone = settings?.phone ?? profile.phone;
                            final email = settings?.email ?? profile.email;
                            final isPhoneVerified =
                                settings?.isPhoneVerified ??
                                    profile.isPhoneVerified;
                            final isEmailVerified =
                                settings?.isEmailVerified ??
                                    profile.isEmailVerified;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SettingsSectionCard(
                                  title: isArabic
                                      ? 'المعلومات الشخصية'
                                      : 'Personal Information',
                                  children: [
                                    SettingsTile(
                                      icon: Icons.badge_outlined,
                                      title: isArabic
                                          ? 'تعديل البيانات الشخصية'
                                          : 'Edit Personal Info',
                                      subtitle: profile.fullName.isNotEmpty
                                          ? profile.fullName
                                          : (isArabic
                                              ? 'الاسم والصورة والموقع'
                                              : 'Name, photo, and location'),
                                      onTap: () =>
                                          context.push(RouteNames.editAccount),
                                    ),
                                    SettingsTile(
                                      icon: Icons.phone_android_rounded,
                                      title: isArabic
                                          ? 'رقم الهاتف'
                                          : 'Phone Number',
                                      subtitle: phone.isNotEmpty
                                          ? phone
                                          : (isArabic ? 'غير مضاف' : 'Not set'),
                                      trailingText: isPhoneVerified
                                          ? (isArabic ? 'موثق' : 'Verified')
                                          : (isArabic
                                              ? 'غير موثق'
                                              : 'Unverified'),
                                    ),
                                    SettingsTile(
                                      icon: Icons.email_outlined,
                                      title: isArabic
                                          ? 'البريد الإلكتروني'
                                          : 'Email Address',
                                      subtitle: (email != null &&
                                              email.isNotEmpty)
                                          ? email
                                          : (isArabic
                                              ? 'غير مرتبط بعد'
                                              : 'Not linked yet'),
                                      trailingText:
                                          (email != null && email.isNotEmpty)
                                              ? (isEmailVerified
                                                  ? (isArabic
                                                      ? 'موثق'
                                                      : 'Verified')
                                                  : (isArabic
                                                      ? 'غير موثق'
                                                      : 'Unverified'))
                                              : null,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                SettingsSectionCard(
                                  title: isArabic
                                      ? 'الأمان وكلمة المرور'
                                      : 'Security & Password',
                                  children: [
                                    SettingsTile(
                                      icon: Icons.lock_reset_rounded,
                                      title: isArabic
                                          ? 'تغيير كلمة المرور وأمان الحساب'
                                          : 'Change Password & Account Security',
                                      subtitle: isArabic
                                          ? 'تحديث كلمة المرور وإدارة الجلسات النشطة'
                                          : 'Update password and manage active sessions',
                                      onTap: () => context.push(
                                        RouteNames.sellerSettingsSecurity,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                SettingsSectionCard(
                                  title: isArabic
                                      ? 'منطقة الخطر'
                                      : 'Danger Zone',
                                  children: [
                                    SettingsTile(
                                      icon: Icons.delete_forever_outlined,
                                      title: isArabic
                                          ? 'حذف الحساب نهائياً'
                                          : 'Delete Account',
                                      subtitle: isArabic
                                          ? 'مراجعة الالتزامات وحذف الحساب بأمان'
                                          : 'Review obligations and delete account securely',
                                      isDestructive: true,
                                      onTap: () => context
                                          .push(RouteNames.deleteAccount),
                                    ),
                                  ],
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
