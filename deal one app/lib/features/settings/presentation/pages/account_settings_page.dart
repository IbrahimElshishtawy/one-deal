import 'package:material_ui/material_ui.dart';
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
import 'package:market_space/features/settings/presentation/widgets/verification_status_badge.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Account Management page: Personal Info, Phone/Email verification status,
/// Account Security, Active Sessions, Notification Preferences, Support Requests,
/// and Secure Account Deletion.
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
              title: isArabic ? 'إدارة الحساب' : 'Account Management',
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
                            final hasPassword = settings?.hasPassword ?? false;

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
                                          : 'Edit Personal Information',
                                      subtitle: profile.fullName.isNotEmpty
                                          ? profile.fullName
                                          : (isArabic
                                                ? 'الاسم والصورة الشخصية والبريد'
                                                : 'Name, profile photo, and email'),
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
                                      trailing: VerificationStatusBadge(
                                        isVerified: isPhoneVerified,
                                      ),
                                    ),
                                    SettingsTile(
                                      icon: Icons.email_outlined,
                                      title: isArabic
                                          ? 'البريد الإلكتروني'
                                          : 'Email Address',
                                      subtitle:
                                          (email != null && email.isNotEmpty)
                                          ? email
                                          : (isArabic
                                                ? 'أضف بريدك الإلكتروني لتوثيق الحساب'
                                                : 'Add your email to verify account'),
                                      trailing:
                                          (email != null && email.isNotEmpty)
                                          ? VerificationStatusBadge(
                                              isVerified: isEmailVerified,
                                            )
                                          : null,
                                      onTap: () =>
                                          context.push(RouteNames.editAccount),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                SettingsSectionCard(
                                  title: isArabic
                                      ? 'الأمان والجلسات'
                                      : 'Security & Sessions',
                                  children: [
                                    SettingsTile(
                                      icon: Icons.lock_reset_rounded,
                                      title: isArabic
                                          ? 'أمان الحساب وكلمة المرور'
                                          : 'Account Security & Password',
                                      subtitle: hasPassword
                                          ? (isArabic
                                                ? 'كلمة المرور مفعّلة — اضغط للتحديث'
                                                : 'Password enabled — tap to change')
                                          : (isArabic
                                                ? 'لم يتم تعيين كلمة مرور بعد — اضغط للإعداد'
                                                : 'No password set yet — tap to set one'),
                                      onTap: () => context.push(
                                        RouteNames.accountSecurity,
                                      ),
                                    ),
                                    SettingsTile(
                                      icon: Icons.devices_other_rounded,
                                      title: isArabic
                                          ? 'الجلسات النشطة'
                                          : 'Active Sessions',
                                      subtitle: isArabic
                                          ? 'مراجعة الأجهزة المتصلة وإنهاء الجلسات غير المعروفة'
                                          : 'Review connected devices and revoke access',
                                      onTap: () => context.push(
                                        RouteNames.activeSessions,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                SettingsSectionCard(
                                  title: isArabic
                                      ? 'التفضيلات والدعم'
                                      : 'Preferences & Support',
                                  children: [
                                    SettingsTile(
                                      icon: Icons.notifications_active_outlined,
                                      title: isArabic
                                          ? 'تفضيلات الإشعارات'
                                          : 'Notification Preferences',
                                      subtitle: isArabic
                                          ? 'التحكم في قنوات وفئات الإشعارات'
                                          : 'Control notification channels & categories',
                                      onTap: () => context.push(
                                        RouteNames.notificationSettings,
                                      ),
                                    ),
                                    SettingsTile(
                                      icon: Icons.confirmation_number_outlined,
                                      title: isArabic
                                          ? 'طلبات الدعم والشكاوى'
                                          : 'My Support Requests',
                                      subtitle: isArabic
                                          ? 'متابعة الشكاوى والبلاغات التقنية'
                                          : 'Track complaints and technical reports',
                                      onTap: () => context.push(
                                        RouteNames.mySupportRequests,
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
                                      onTap: () => context.push(
                                        RouteNames.deleteAccount,
                                      ),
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
