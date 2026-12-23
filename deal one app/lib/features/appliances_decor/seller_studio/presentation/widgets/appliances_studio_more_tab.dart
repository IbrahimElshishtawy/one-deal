import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_tokens.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/appliances_decor/seller_studio/presentation/widgets/studio_components.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_analytics_tab.dart';
import 'package:market_space/features/seller_settings/application/providers/seller_settings_providers.dart';

/// Screen 4 — More & Store Management for Appliances & Decor Seller Studio (Core v1).
/// Reuses existing `businessProfileProvider` and unified seller account without creating a separate store model.
class AppliancesStudioMoreTab extends ConsumerWidget {
  final VoidCallback onOpenNotifications;

  const AppliancesStudioMoreTab({
    super.key,
    required this.onOpenNotifications,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final profileAsync = ref.watch(businessProfileProvider);

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(businessProfileProvider),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          DealOneBottomNavTokens.safeScrollBottomPadding(context) + 16,
        ),
        children: [
          // Store Overview Card (Reuses BusinessProfileEntity)
          profileAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: StudioLoadingState(),
            ),
            error: (err, _) => StudioErrorState(
              error: err,
              onRetry: () => ref.invalidate(businessProfileProvider),
            ),
            data: (profile) {
              final storeName = profile.businessName.trim().isNotEmpty
                  ? profile.businessName
                  : (isArabic ? 'متجر الأجهزة والديكور' : 'Appliances Store');
              final isVerified =
                  profile.verificationStatus.toUpperCase() == 'APPROVED';
              final appliancesSettings =
                  profile.categorySettings['home-appliances'] ?? const {};
              final deliveryInfo =
                  (appliancesSettings['deliveryPolicy'] ??
                          appliancesSettings['shippingPolicy'] ??
                          '')
                      .toString();
              final warrantyInfo =
                  (appliancesSettings['warrantyPolicy'] ?? '').toString();

              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: DealOneTokens.cardSurfaceOf(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: DealOneTokens.cardBorderOf(context),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: DealOneTokens.softTileBgOf(context),
                          backgroundImage:
                              (profile.logoUrl != null &&
                                  profile.logoUrl!.isNotEmpty)
                              ? NetworkImage(profile.logoUrl!)
                              : null,
                          child:
                              (profile.logoUrl == null ||
                                  profile.logoUrl!.isEmpty)
                              ? Icon(
                                  Icons.storefront_rounded,
                                  size: 26,
                                  color: DealOneTokens.primaryAccentOf(context),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                storeName,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: DealOneTokens.textPrimaryOf(context),
                                ),
                              ),
                              const SizedBox(height: 4),
                              StudioStatusBadge(
                                label: isVerified
                                    ? (isArabic ? 'متجر موثق' : 'Verified Store')
                                    : profile.verificationStatus,
                                color: isVerified
                                    ? DealOneTokens.successGreen
                                    : DealOneTokens.amberWarm,
                                icon: isVerified
                                    ? Icons.verified_rounded
                                    : Icons.hourglass_top_rounded,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (profile.description != null &&
                        profile.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        profile.description!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: DealOneTokens.textSecondaryOf(context),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (profile.contactPhone != null &&
                        profile.contactPhone!.isNotEmpty)
                      _InfoRow(
                        icon: Icons.phone_outlined,
                        label: profile.contactPhone!,
                      ),
                    if (profile.city != null && profile.city!.isNotEmpty)
                      _InfoRow(
                        icon: Icons.location_on_outlined,
                        label: [
                          profile.city,
                          if (profile.district != null &&
                              profile.district!.isNotEmpty)
                            profile.district,
                        ].join(' • '),
                      ),
                    if (deliveryInfo.isNotEmpty)
                      _InfoRow(
                        icon: Icons.local_shipping_outlined,
                        label: deliveryInfo,
                      ),
                    if (warrantyInfo.isNotEmpty)
                      _InfoRow(
                        icon: Icons.verified_user_outlined,
                        label: warrantyInfo,
                      ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => context.push(
                          RouteNames.sellerSettingsBusinessProfile,
                        ),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(
                          isArabic
                              ? 'تعديل بيانات المتجر'
                              : 'Edit Store Profile',
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),

          // Management & Tools
          StudioSectionHeader(
            title: isArabic ? 'إدارة المتجر والنشاط' : 'Store & Operations',
          ),
          const SizedBox(height: 10),
          _MoreActionTile(
            icon: Icons.settings_outlined,
            color: DealOneTokens.navy,
            title: isArabic ? 'إعدادات المتجر' : 'Store Settings',
            subtitle: isArabic
                ? 'الملف التجاري، التواصل، الإشعارات والأمان'
                : 'Business profile, communication, notifications & security',
            onTap: () => context.push(RouteNames.sellerSettings),
          ),
          _MoreActionTile(
            icon: Icons.verified_user_outlined,
            color: DealOneTokens.successGreen,
            title: isArabic
                ? 'التوثيق وصلاحيات الأقسام'
                : 'Verification & Department Permissions',
            subtitle: isArabic
                ? 'إدارة صلاحية قسم الأجهزة والديكور وبقية الأقسام'
                : 'Manage approved seller department permissions',
            onTap: () => context.push(RouteNames.sellerSettingsPermissions),
          ),
          _MoreActionTile(
            icon: Icons.notifications_outlined,
            color: DealOneTokens.amberWarm,
            title: isArabic
                ? 'النشاط والإشعارات'
                : 'Activity & Notifications',
            subtitle: isArabic
                ? 'استعراض التفاعلات والإشعارات الحديثة'
                : 'View recent interactions and notifications',
            onTap: onOpenNotifications,
          ),
          _MoreActionTile(
            icon: Icons.analytics_outlined,
            color: const Color(0xFF3B82F6),
            title: isArabic ? 'الأداء والتحليلات' : 'Performance & Analytics',
            subtitle: isArabic
                ? 'المشاهدات والتفاعل مع منتجاتك'
                : 'Views and engagement on your products',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => Scaffold(
                  backgroundColor: DealOneTokens.pageBgOf(context),
                  appBar: AppBar(
                    title: Text(
                      isArabic
                          ? 'الأداء والتحليلات'
                          : 'Performance & Analytics',
                    ),
                  ),
                  body: const SellerAnalyticsTab(),
                ),
              ),
            ),
          ),
          _MoreActionTile(
            icon: Icons.swap_horiz_rounded,
            color: const Color(0xFF8B5CF6),
            title: isArabic ? 'العودة لوضع المشتري' : 'Switch to Buyer Mode',
            subtitle: isArabic
                ? 'تصفح قسم الأجهزة والديكور كمشتري'
                : 'Browse Appliances & Decor as a buyer',
            onTap: () {
              ref.read(appliancesModeOverrideProvider.notifier).state =
                  RealEstateUserMode.buyer;
              context.go(RouteNames.homeAppliances);
            },
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoRow({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: DealOneTokens.textSecondaryOf(context),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                color: DealOneTokens.textPrimaryOf(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoreActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MoreActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: DealOneTokens.cardSurfaceOf(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: DealOneTokens.cardBorderOf(context)),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: DealOneTokens.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: DealOneTokens.textSecondaryOf(context),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
