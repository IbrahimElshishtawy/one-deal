import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';

/// Main Seller Settings & Business Management Hub.
/// Groups all seller configuration areas cleanly into cards opening dedicated pages.
class SellerSettingsPage extends StatelessWidget {
  const SellerSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        elevation: 0,
        title: Text(
          isArabic ? 'إعدادات البائع والنشاط' : 'Seller & Business Settings',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: DealOneTokens.textPrimaryOf(context),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _SectionTitle(
            title: isArabic
                ? 'النشاط التجاري والصلاحيات'
                : 'Business & Permissions',
          ),
          const SizedBox(height: AppSpacing.sm),
          _SettingsGroupCard(
            items: [
              _SettingsTileItem(
                key: const Key('settings_business_profile_tile'),
                icon: Icons.storefront_outlined,
                color: DealOneTokens.navy,
                title: isArabic ? 'الملف التجاري' : 'Business Profile',
                subtitle: isArabic
                    ? 'اسم النشاط، الشعار، الموقع، ساعات العمل، وإعدادات الأقسام'
                    : 'Business name, logo, location, hours & category settings',
                onTap: () =>
                    context.push(RouteNames.sellerSettingsBusinessProfile),
              ),
              _SettingsTileItem(
                key: const Key('settings_permissions_tile'),
                icon: Icons.verified_user_outlined,
                color: DealOneTokens.successGreen,
                title: isArabic
                    ? 'التوثيق وصلاحيات الأقسام'
                    : 'Verification & Category Permissions',
                subtitle: isArabic
                    ? 'متابعة حالة توثيق البائع وطلب الانضمام للأقسام الستة'
                    : 'Track seller verification and manage the 6 category permissions',
                onTap: () => context.push(RouteNames.sellerSettingsPermissions),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _SectionTitle(
            title: isArabic
                ? 'التنبيهات والتواصل'
                : 'Notifications & Communication',
          ),
          const SizedBox(height: AppSpacing.sm),
          _SettingsGroupCard(
            items: [
              _SettingsTileItem(
                key: const Key('settings_notifications_tile'),
                icon: Icons.notifications_active_outlined,
                color: DealOneTokens.amberWarm,
                title: isArabic
                    ? 'تفضيلات الإشعارات'
                    : 'Notification Preferences',
                subtitle: isArabic
                    ? 'التحكم في إشعارات الإعلانات والرسائل والتفاعلات والحساب'
                    : 'Control ad, message, engagement & account alerts',
                onTap: () =>
                    context.push(RouteNames.sellerSettingsNotifications),
              ),
              _SettingsTileItem(
                key: const Key('settings_communication_tile'),
                icon: Icons.forum_outlined,
                color: Colors.teal,
                title: isArabic ? 'إعدادات التواصل' : 'Communication Settings',
                subtitle: isArabic
                    ? 'استقبال الرسائل، إظهار الهاتف، رسالة الترحيب والردود السريعة'
                    : 'Messaging, phone visibility, welcome message & quick replies',
                onTap: () =>
                    context.push(RouteNames.sellerSettingsCommunication),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _SectionTitle(
            title: isArabic ? 'الأمان والخصوصية' : 'Security & Privacy',
          ),
          const SizedBox(height: AppSpacing.sm),
          _SettingsGroupCard(
            items: [
              _SettingsTileItem(
                key: const Key('settings_security_tile'),
                icon: Icons.shield_outlined,
                color: DealOneTokens.dangerRed,
                title: isArabic ? 'الأمان والخصوصية' : 'Security & Privacy',
                subtitle: isArabic
                    ? 'كلمة المرور، الجلسات النشطة، وطلب إغلاق الحساب'
                    : 'Password, active sessions, and account closure request',
                onTap: () => context.push(RouteNames.sellerSettingsSecurity),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: DealOneTokens.textSecondaryOf(context),
      ),
    );
  }
}

class _SettingsTileItem {
  final Key? key;
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsTileItem({
    this.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
}

class _SettingsGroupCard extends StatelessWidget {
  final List<_SettingsTileItem> items;
  const _SettingsGroupCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DealOneTokens.cardSurfaceOf(context),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.lg,
        side: BorderSide(color: DealOneTokens.cardBorderOf(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Divider(height: 1, color: DealOneTokens.cardBorderOf(context)),
            ListTile(
              key: items[i].key,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 6,
              ),
              leading: Builder(
                builder: (context) {
                  final isDark =
                      Theme.of(context).brightness == Brightness.dark;
                  final iconColor =
                      isDark && items[i].color == DealOneTokens.navy
                      ? const Color(0xFFF59E0B)
                      : items[i].color;
                  return Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: isDark ? 0.18 : 0.12),
                      borderRadius: AppRadii.md,
                    ),
                    child: Icon(iconColor == items[i].color ? items[i].icon : items[i].icon, color: iconColor, size: 22),
                  );
                },
              ),
              title: Text(
                items[i].title,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: DealOneTokens.textPrimaryOf(context),
                ),
              ),
              subtitle: Text(
                items[i].subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: DealOneTokens.textSecondaryOf(context),
                ),
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: DealOneTokens.textSecondaryOf(context),
              ),
              onTap: items[i].onTap,
            ),
          ],
        ],
      ),
    );
  }
}
