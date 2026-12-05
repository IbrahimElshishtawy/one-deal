import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/providers/app_settings_providers.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/settings/presentation/widgets/settings_section_card.dart';
import 'package:market_space/features/settings/presentation/widgets/settings_tile.dart';

/// Main Settings hub accessible from the Profile screen.
/// Organized into: Account Settings, App Preferences, Support, and Legal.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isAuthenticated = ref.watch(sessionProvider).isAuthenticated;
    final currentLocale = ref.watch(appLocaleProvider);
    final currentTheme = ref.watch(appThemeModeProvider);
    final hPad = context.horizontalScreenPadding;

    final languageLabel = currentLocale.languageCode == 'ar'
        ? 'العربية'
        : 'English';
    final themeLabel = switch (currentTheme) {
      ThemeMode.dark => isArabic ? 'الوضع الداكن' : 'Dark',
      ThemeMode.light => isArabic ? 'الوضع الفاتح' : 'Light',
      ThemeMode.system => isArabic ? 'تلقائي (النظام)' : 'System',
    };

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic ? 'الإعدادات' : 'Settings',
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Account Settings
                          if (isAuthenticated) ...[
                            SettingsSectionCard(
                              title: isArabic
                                  ? 'إعدادات الحساب'
                                  : 'Account Settings',
                              children: [
                                SettingsTile(
                                  key: const Key('settings_account_tile'),
                                  icon: Icons.person_outline_rounded,
                                  title: isArabic
                                      ? 'إدارة الحساب والبيانات الشخصية'
                                      : 'Account & Personal Info',
                                  subtitle: isArabic
                                      ? 'الاسم، البريد، كلمة المرور، الجلسات النشطة'
                                      : 'Name, email, password, active sessions',
                                  onTap: () =>
                                      context.push(RouteNames.accountSettings),
                                ),
                                SettingsTile(
                                  icon: Icons.security_rounded,
                                  title: isArabic
                                      ? 'أمان الحساب وكلمة المرور'
                                      : 'Account Security & Password',
                                  subtitle: isArabic
                                      ? 'تعيين أو تغيير كلمة المرور وحالة الأمان'
                                      : 'Set or change password and security status',
                                  onTap: () =>
                                      context.push(RouteNames.accountSecurity),
                                ),
                                SettingsTile(
                                  icon: Icons.devices_other_rounded,
                                  title: isArabic
                                      ? 'الجلسات النشطة'
                                      : 'Active Sessions',
                                  subtitle: isArabic
                                      ? 'إدارة الأجهزة المسجل الدخول منها'
                                      : 'Manage signed-in devices and revoke access',
                                  onTap: () =>
                                      context.push(RouteNames.activeSessions),
                                ),
                                SettingsTile(
                                  key: const Key(
                                    'settings_delete_account_tile',
                                  ),
                                  icon: Icons.delete_forever_outlined,
                                  title: isArabic
                                      ? 'حذف الحساب'
                                      : 'Delete Account',
                                  subtitle: isArabic
                                      ? 'إغلاق الحساب وحذف البيانات الشخصية بشكل آمن'
                                      : 'Securely close account and anonymize data',
                                  isDestructive: true,
                                  onTap: () =>
                                      context.push(RouteNames.deleteAccount),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),
                          ],

                          // 2. App Preferences
                          SettingsSectionCard(
                            title: isArabic
                                ? 'تفضيلات التطبيق'
                                : 'App Preferences',
                            children: [
                              SettingsTile(
                                key: const Key('settings_language_tile'),
                                icon: Icons.language_rounded,
                                title: isArabic ? 'اللغة' : 'Language',
                                trailingText: languageLabel,
                                onTap: () =>
                                    context.push(RouteNames.languageSettings),
                              ),
                              SettingsTile(
                                key: const Key('settings_appearance_tile'),
                                icon: Icons.dark_mode_outlined,
                                title: isArabic ? 'المظهر' : 'Appearance',
                                trailingText: themeLabel,
                                onTap: () =>
                                    context.push(RouteNames.appearanceSettings),
                              ),
                              if (isAuthenticated)
                                SettingsTile(
                                  key: const Key('settings_notifications_tile'),
                                  icon: Icons.notifications_active_outlined,
                                  title: isArabic
                                      ? 'تفضيلات الإشعارات'
                                      : 'Notification Preferences',
                                  subtitle: isArabic
                                      ? 'الرسائل، الإعلانات، المعاينات، التوثيق'
                                      : 'Messages, listings, viewings, verification',
                                  onTap: () => context.push(
                                    RouteNames.notificationSettings,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // 3. Support
                          SettingsSectionCard(
                            title: isArabic ? 'الدعم والمساعدة' : 'Support',
                            children: [
                              SettingsTile(
                                key: const Key('settings_help_center_tile'),
                                icon: Icons.support_agent_rounded,
                                title: isArabic
                                    ? 'مركز المساعدة'
                                    : 'Help Center',
                                onTap: () =>
                                    context.push(RouteNames.helpCenter),
                              ),
                              SettingsTile(
                                icon: Icons.quiz_outlined,
                                title: isArabic
                                    ? 'الأسئلة الشائعة'
                                    : 'Frequently Asked Questions',
                                onTap: () =>
                                    context.push(RouteNames.supportFaq),
                              ),
                              if (isAuthenticated) ...[
                                SettingsTile(
                                  icon: Icons.report_problem_outlined,
                                  title: isArabic
                                      ? 'تقديم شكوى'
                                      : 'Submit a Complaint',
                                  onTap: () =>
                                      context.push(RouteNames.submitComplaint),
                                ),
                                SettingsTile(
                                  icon: Icons.bug_report_outlined,
                                  title: isArabic
                                      ? 'الإبلاغ عن مشكلة تقنية'
                                      : 'Report a Technical Problem',
                                  onTap: () => context.push(
                                    RouteNames.reportTechnicalProblem,
                                  ),
                                ),
                                SettingsTile(
                                  icon: Icons.confirmation_number_outlined,
                                  title: isArabic
                                      ? 'طلبات الدعم الخاصة بي'
                                      : 'My Support Requests',
                                  onTap: () => context.push(
                                    RouteNames.mySupportRequests,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // 4. Legal
                          SettingsSectionCard(
                            title: isArabic ? 'القانونية والسياسات' : 'Legal',
                            children: [
                              SettingsTile(
                                key: const Key('settings_terms_tile'),
                                icon: Icons.description_outlined,
                                title: isArabic
                                    ? 'الشروط والأحكام'
                                    : 'Terms & Conditions',
                                onTap: () => context.push(RouteNames.terms),
                              ),
                              SettingsTile(
                                key: const Key('settings_privacy_tile'),
                                icon: Icons.privacy_tip_outlined,
                                title: isArabic
                                    ? 'سياسة الخصوصية'
                                    : 'Privacy Policy',
                                onTap: () => context.push(RouteNames.privacy),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xl),

                          // Deal One Brand Footer
                          Center(
                            child: Column(
                              children: [
                                Image.asset(
                                  'assets/image/logo.png',
                                  height: 36,
                                  errorBuilder: (_, _, _) =>
                                      const SizedBox.shrink(),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Deal One',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: DealOneTokens.textSecondaryOf(
                                      context,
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
