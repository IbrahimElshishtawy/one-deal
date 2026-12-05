import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/business_center/presentation/widgets/common/business_center_state_widgets.dart';

class BusinessSettingsWidget extends StatelessWidget {
  const BusinessSettingsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconColor = isDark ? const Color(0xFF93C5FD) : DealOneTokens.navy;

    final entries = [
      (
        icon: Icons.store_outlined,
        title: isArabic
            ? 'الملف التجاري وبيانات التواصل'
            : 'Business Profile & Contact',
        route: RouteNames.sellerSettingsBusinessProfile,
      ),
      (
        icon: Icons.verified_outlined,
        title: isArabic
            ? 'التوثيق وصلاحيات الأقسام'
            : 'Verification & Section Permissions',
        route: RouteNames.sellerSettingsPermissions,
      ),
      (
        icon: Icons.notifications_outlined,
        title: isArabic ? 'تفضيلات الإشعارات' : 'Notification Preferences',
        route: RouteNames.sellerSettingsNotifications,
      ),
      (
        icon: Icons.chat_outlined,
        title: isArabic ? 'إعدادات التواصل والردود' : 'Communication Settings',
        route: RouteNames.sellerSettingsCommunication,
      ),
    ];

    return BusinessCenterSectionShell(
      key: const Key('business_settings_widget'),
      title: isArabic ? 'إعدادات النشاط التجاري' : 'Business Settings',
      icon: Icons.settings_outlined,
      child: Material(
        color: Colors.transparent,
        child: Column(
          children: entries
              .map(
                (e) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(e.icon, size: 20, color: iconColor),
                  title: Text(
                    e.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: DealOneTokens.textPrimaryOf(context),
                    ),
                  ),
                  trailing: Icon(
                    isArabic
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    size: 18,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                  onTap: () => context.push(e.route),
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}
