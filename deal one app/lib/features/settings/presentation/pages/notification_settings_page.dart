import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/settings/application/providers/user_settings_providers.dart';
import 'package:market_space/features/settings/domain/entities/user_settings_entities.dart';
import 'package:market_space/features/settings/presentation/widgets/notifications/notification_category_card.dart';
import 'package:market_space/features/settings/presentation/widgets/notifications/notification_permission_status_card.dart';
import 'package:market_space/features/settings/presentation/widgets/notifications/notification_preference_switch_tile.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Notification Preferences page connected to `GET /users/me/notifications/preferences`
/// and `PATCH /users/me/notifications/preferences`.
class NotificationSettingsPage extends ConsumerStatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  ConsumerState<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState
    extends ConsumerState<NotificationSettingsPage> {
  UserNotificationPreferencesEntity? _local;
  bool _saving = false;

  Future<void> _updatePatch(
    UserNotificationPreferencesEntity current,
    UserNotificationPreferencesEntity next,
    Map<String, dynamic> patch,
  ) async {
    if (_saving) return;
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    setState(() {
      _local = next;
      _saving = true;
    });

    try {
      final saved = await ref
          .read(userSettingsRepositoryProvider)
          .updateNotificationPreferences(patch);
      if (!mounted) return;
      setState(() {
        _local = saved;
        _saving = false;
      });
      ref.invalidate(userNotificationPreferencesProvider);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _local = current;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: DealOneTokens.dangerRed,
          content: Text(
            ErrorPresenter.present(err, isArabic: isArabic).message,
          ),
          action: SnackBarAction(
            label: isArabic ? 'إعادة المحاولة' : 'Retry',
            textColor: Colors.white,
            onPressed: () => _updatePatch(current, next, patch),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final prefsAsync = ref.watch(userNotificationPreferencesProvider);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic
                  ? 'تفضيلات الإشعارات'
                  : 'Notification Preferences',
              showBackButton: true,
            ),
            Expanded(
              child: RefreshIndicator(
                color: DealOneTokens.navy,
                onRefresh: () async {
                  setState(() => _local = null);
                  ref.invalidate(userNotificationPreferencesProvider);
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
                        child: prefsAsync.when(
                          loading: () => const Padding(
                            padding: EdgeInsets.symmetric(vertical: 48),
                            child: Center(child: DealOneDotLoader()),
                          ),
                          error: (err, _) => DealOneErrorStateView(
                            error: err,
                            onRetry: () => ref.invalidate(
                              userNotificationPreferencesProvider,
                            ),
                          ),
                          data: (loaded) {
                            final prefs = _local ?? loaded;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                NotificationPermissionStatusCard(
                                  pushEnabled: prefs.pushEnabled,
                                  isSaving: _saving,
                                ),
                                const SizedBox(height: AppSpacing.lg),

                                // Channels
                                NotificationCategoryCard(
                                  title: isArabic
                                      ? 'قنوات الإشعارات'
                                      : 'Notification Channels',
                                  children: [
                                    NotificationPreferenceSwitchTile(
                                      icon: Icons.notifications_none_rounded,
                                      title: isArabic
                                          ? 'إشعارات داخل التطبيق'
                                          : 'In-App Notifications',
                                      subtitle: isArabic
                                          ? 'عرض التنبيهات داخل مركز الإشعارات'
                                          : 'Show alerts inside the in-app inbox',
                                      value: prefs.inAppEnabled,
                                      busy: _saving,
                                      onChanged: (v) => _updatePatch(
                                        prefs,
                                        prefs.copyWith(inAppEnabled: v),
                                        {'inAppEnabled': v},
                                      ),
                                    ),
                                    NotificationPreferenceSwitchTile(
                                      icon: Icons.phonelink_ring_rounded,
                                      title: isArabic
                                          ? 'الإشعارات الفورية (Push)'
                                          : 'Push Notifications',
                                      subtitle: isArabic
                                          ? 'تنبيهات فورية على جهازك'
                                          : 'Instant alerts on your device',
                                      value: prefs.pushEnabled,
                                      busy: _saving,
                                      onChanged: (v) => _updatePatch(
                                        prefs,
                                        prefs.copyWith(pushEnabled: v),
                                        {'pushEnabled': v},
                                      ),
                                    ),
                                    NotificationPreferenceSwitchTile(
                                      icon: Icons.email_outlined,
                                      title: isArabic
                                          ? 'إشعارات البريد الإلكتروني'
                                          : 'Email Notifications',
                                      subtitle: isArabic
                                          ? 'ملخصات وتحديثات عبر بريدك الموثق'
                                          : 'Updates sent to your verified email',
                                      value: prefs.emailEnabled,
                                      busy: _saving,
                                      onChanged: (v) => _updatePatch(
                                        prefs,
                                        prefs.copyWith(emailEnabled: v),
                                        {'emailEnabled': v},
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.lg),

                                // Categories
                                NotificationCategoryCard(
                                  title: isArabic
                                      ? 'فئات الإشعارات'
                                      : 'Notification Categories',
                                  children: [
                                    NotificationPreferenceSwitchTile(
                                      icon: Icons.chat_bubble_outline_rounded,
                                      title: isArabic
                                          ? 'رسائل المحادثة'
                                          : 'Chat Messages',
                                      subtitle: isArabic
                                          ? 'الرسائل والمحادثات الجديدة مع المشترين والبائعين'
                                          : 'New messages and conversations',
                                      value: prefs.newMessage,
                                      busy: _saving,
                                      onChanged: (v) => _updatePatch(
                                        prefs,
                                        prefs.copyWith(
                                          newMessage: v,
                                          newConversation: v,
                                          conversationUpdates: v,
                                        ),
                                        {
                                          'newMessage': v,
                                          'newConversation': v,
                                          'conversationUpdates': v,
                                        },
                                      ),
                                    ),
                                    NotificationPreferenceSwitchTile(
                                      icon: Icons.campaign_outlined,
                                      title: isArabic
                                          ? 'نشاط الإعلانات'
                                          : 'Listing Activity',
                                      subtitle: isArabic
                                          ? 'الموافقة، الرفض، التعديلات، المفضلة وانتهاء الصلاحية'
                                          : 'Approvals, rejections, favorites, and expirations',
                                      value: prefs.adActivity,
                                      busy: _saving,
                                      onChanged: (v) => _updatePatch(
                                        prefs,
                                        prefs.copyWith(
                                          adActivity: v,
                                          adApproved: v,
                                          adRejected: v,
                                          adChangesRequired: v,
                                          adExpiring: v,
                                          adExpired: v,
                                          newFavorite: v,
                                          newInteraction: v,
                                        ),
                                        {
                                          'adActivity': v,
                                          'adApproved': v,
                                          'adRejected': v,
                                          'adChangesRequired': v,
                                          'adExpiring': v,
                                          'adExpired': v,
                                          'newFavorite': v,
                                          'newInteraction': v,
                                        },
                                      ),
                                    ),
                                    NotificationPreferenceSwitchTile(
                                      icon: Icons.verified_outlined,
                                      title: isArabic
                                          ? 'توثيق البائع وصلاحيات الأقسام'
                                          : 'Seller Verification',
                                      subtitle: isArabic
                                          ? 'تحديثات طلب التوثيق والمستندات والأقسام'
                                          : 'Verification review and category permission updates',
                                      value: prefs.verificationUpdates,
                                      busy: _saving,
                                      onChanged: (v) => _updatePatch(
                                        prefs,
                                        prefs.copyWith(
                                          verificationUpdates: v,
                                          categoryPermissionUpdates: v,
                                        ),
                                        {
                                          'verificationUpdates': v,
                                          'categoryPermissionUpdates': v,
                                        },
                                      ),
                                    ),
                                    NotificationPreferenceSwitchTile(
                                      icon: Icons.calendar_month_outlined,
                                      title: isArabic
                                          ? 'الطلبات ومواعيد المعاينة'
                                          : 'Requests & Appointments',
                                      subtitle: isArabic
                                          ? 'تأكيد وتعديل وإلغاء مواعيد المعاينة وطلبات العروض'
                                          : 'Inspection bookings and RFQ status updates',
                                      value: prefs.appointmentUpdates,
                                      busy: _saving,
                                      onChanged: (v) => _updatePatch(
                                        prefs,
                                        prefs.copyWith(appointmentUpdates: v),
                                        {'appointmentUpdates': v},
                                      ),
                                    ),
                                    NotificationPreferenceSwitchTile(
                                      icon: Icons.security_rounded,
                                      title: isArabic
                                          ? 'تنبيهات أمان الحساب'
                                          : 'Account Security Alerts',
                                      subtitle: isArabic
                                          ? 'تغيير كلمة المرور وتسجيلات الدخول الجديدة (مفعّلة دائماً)'
                                          : 'Password changes and new sign-ins (always enabled)',
                                      value: true,
                                      locked: true,
                                    ),
                                    NotificationPreferenceSwitchTile(
                                      icon: Icons.local_offer_outlined,
                                      title: isArabic
                                          ? 'الإشعارات الترويجية والعروض'
                                          : 'Promotional Notifications',
                                      subtitle: isArabic
                                          ? 'العروض الخاصة والباقات المميزة على ديل ون'
                                          : 'Special offers and promotions on Deal One',
                                      value: prefs.promotionalNotifications,
                                      busy: _saving,
                                      onChanged: (v) => _updatePatch(
                                        prefs,
                                        prefs.copyWith(
                                          promotionalNotifications: v,
                                        ),
                                        {'promotionalNotifications': v},
                                      ),
                                    ),
                                    NotificationPreferenceSwitchTile(
                                      icon: Icons.announcement_outlined,
                                      title: isArabic
                                          ? 'إعلانات وتحديثات المنصة'
                                          : 'Platform Announcements',
                                      subtitle: isArabic
                                          ? 'المزايا الجديدة وتحديثات الخدمة المهمة'
                                          : 'New features and important service updates',
                                      value: prefs.systemAnnouncements,
                                      busy: _saving,
                                      onChanged: (v) => _updatePatch(
                                        prefs,
                                        prefs.copyWith(systemAnnouncements: v),
                                        {'systemAnnouncements': v},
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
