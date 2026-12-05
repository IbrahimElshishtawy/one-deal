import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/providers/app_settings_providers.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';

/// Dedicated Appearance Settings page supporting System, Light, and Dark modes.
/// Persists locally via SharedPreferences and syncs to backend for authenticated users.
class AppearanceSettingsPage extends ConsumerWidget {
  const AppearanceSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final currentMode = ref.watch(appThemeModeProvider);
    final hPad = context.horizontalScreenPadding;

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic ? 'المظهر' : 'Appearance',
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
                          Text(
                            isArabic
                                ? 'اختر مظهر تطبيق Deal One المفضل لديك. يتم تطبيقه فوراً ومزامنته مع حسابك.'
                                : 'Choose your preferred Deal One theme. It applies immediately and syncs with your account.',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.5,
                              color: DealOneTokens.textSecondaryOf(context),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _ThemeOptionCard(
                            key: const Key('theme_option_system'),
                            icon: Icons.settings_brightness_rounded,
                            title: isArabic
                                ? 'تلقائي (حسب النظام)'
                                : 'System Default',
                            subtitle: isArabic
                                ? 'يتطابق تلقائياً مع إعدادات المظهر في جهازك'
                                : 'Matches your device appearance settings automatically',
                            selected: currentMode == ThemeMode.system,
                            onTap: () => ref
                                .read(appThemeModeProvider.notifier)
                                .setThemeMode(ThemeMode.system),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _ThemeOptionCard(
                            key: const Key('theme_option_light'),
                            icon: Icons.light_mode_rounded,
                            title: isArabic ? 'الوضع الفاتح' : 'Light Mode',
                            subtitle: isArabic
                                ? 'واجهة مشرقة وواضحة للاستخدام النهاري'
                                : 'Bright, crisp interface for daytime readability',
                            selected: currentMode == ThemeMode.light,
                            onTap: () => ref
                                .read(appThemeModeProvider.notifier)
                                .setThemeMode(ThemeMode.light),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _ThemeOptionCard(
                            key: const Key('theme_option_dark'),
                            icon: Icons.dark_mode_rounded,
                            title: isArabic ? 'الوضع الداكن' : 'Dark Mode',
                            subtitle: isArabic
                                ? 'خلفية داكنة مريحة للعين في الإضاءة المنخفضة'
                                : 'Charcoal dark interface comfortable in low light',
                            selected: currentMode == ThemeMode.dark,
                            onTap: () => ref
                                .read(appThemeModeProvider.notifier)
                                .setThemeMode(ThemeMode.dark),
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

class _ThemeOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeOptionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Material(
      color: DealOneTokens.cardSurfaceOf(context),
      borderRadius: AppRadii.lg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.lg,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppRadii.lg,
            border: Border.all(
              color: selected
                  ? DealOneTokens.navy
                  : DealOneTokens.cardBorderOf(context),
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurfaceElevated
                      : DealOneTokens.navy.withValues(alpha: 0.08),
                  borderRadius: AppRadii.md,
                ),
                child: Icon(
                  icon,
                  color: isDark ? Colors.white : DealOneTokens.navy,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: DealOneTokens.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: DealOneTokens.textSecondaryOf(context),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected
                    ? DealOneTokens.navy
                    : DealOneTokens.textSecondaryOf(context),
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
