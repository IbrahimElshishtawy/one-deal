import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/providers/app_settings_providers.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';

/// Dedicated Language Settings page supporting Arabic (RTL) and English (LTR).
/// Persists locally via SharedPreferences and syncs to backend for authenticated users.
class LanguageSettingsPage extends ConsumerWidget {
  const LanguageSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final currentLocale = ref.watch(appLocaleProvider);
    final hPad = context.horizontalScreenPadding;

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic ? 'اللغة' : 'Language',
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
                                ? 'اختر لغة التطبيق. سيتم تحديث جميع الصفحات واتجاه النص فوراً وحفظ التفضيل في حسابك.'
                                : 'Choose your application language. All pages and text direction update immediately and sync to your account.',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.5,
                              color: DealOneTokens.textSecondaryOf(context),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _LanguageOptionCard(
                            key: const Key('language_option_ar'),
                            title: 'العربية',
                            subtitle: 'Arabic • من اليمين إلى اليسار (RTL)',
                            selected: currentLocale.languageCode == 'ar',
                            onTap: () => ref
                                .read(appLocaleProvider.notifier)
                                .setLocale(const Locale('ar')),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _LanguageOptionCard(
                            key: const Key('language_option_en'),
                            title: 'English',
                            subtitle: 'الإنجليزية • Left-to-Right (LTR)',
                            selected: currentLocale.languageCode == 'en',
                            onTap: () => ref
                                .read(appLocaleProvider.notifier)
                                .setLocale(const Locale('en')),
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

class _LanguageOptionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageOptionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: DealOneTokens.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 4),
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
