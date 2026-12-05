import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/seller_settings/application/providers/seller_settings_providers.dart';
import 'package:market_space/features/seller_settings/domain/entities/seller_settings_entities.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Seller Notification Preferences Page (Channels + 4 Categories).
/// Critical Security Alerts remain visibly locked ON per platform security policy.
class NotificationPreferencesPage extends ConsumerStatefulWidget {
  const NotificationPreferencesPage({super.key});

  @override
  ConsumerState<NotificationPreferencesPage> createState() =>
      _NotificationPreferencesPageState();
}

class _NotificationPreferencesPageState
    extends ConsumerState<NotificationPreferencesPage> {
  NotificationPreferencesEntity? _local;
  bool _isSaving = false;

  Future<void> _update(NotificationPreferencesEntity next) async {
    if (_isSaving) return;
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final previous = _local;
    setState(() {
      _local = next;
      _isSaving = true;
    });
    try {
      final saved = await ref
          .read(sellerSettingsRepositoryProvider)
          .updateNotificationPreferences(next);
      if (mounted) {
        setState(() => _local = saved);
      }
    } catch (err) {
      if (mounted) {
        setState(() => _local = previous);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ErrorPresenter.present(err, isArabic: isArabic).message,
            ),
            backgroundColor: DealOneTokens.dangerRed,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final prefsAsync = ref.watch(notificationPreferencesProvider);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        elevation: 0,
        title: Text(
          isArabic ? 'تفضيلات الإشعارات' : 'Notification Preferences',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: DealOneTokens.textPrimaryOf(context),
          ),
        ),
      ),
      body: prefsAsync.when(
        loading: () => const Center(child: AppLoadingIndicator()),
        error: (err, _) => DealOneErrorStateView(
          error: err,
          onRetry: () => ref.invalidate(notificationPreferencesProvider),
        ),
        data: (loaded) {
          final p = _local ?? loaded;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              _PrefsGroup(
                title: isArabic ? 'قنوات الإشعارات' : 'Notification Channels',
                children: [
                  SwitchListTile(
                    key: const Key('notif_in_app_switch'),
                    title: Text(
                      isArabic
                          ? 'إشعارات داخل التطبيق'
                          : 'In-App Notifications',
                    ),
                    value: p.inAppEnabled,
                    onChanged: (v) => _update(p.copyWith(inAppEnabled: v)),
                  ),
                  SwitchListTile(
                    key: const Key('notif_push_switch'),
                    title: Text(
                      isArabic ? 'إشعارات الهاتف (Push)' : 'Push Notifications',
                    ),
                    value: p.pushEnabled,
                    onChanged: (v) => _update(p.copyWith(pushEnabled: v)),
                  ),
                  SwitchListTile(
                    key: const Key('notif_email_switch'),
                    title: Text(
                      isArabic
                          ? 'إشعارات البريد الإلكتروني'
                          : 'Email Notifications',
                    ),
                    value: p.emailEnabled,
                    onChanged: (v) => _update(p.copyWith(emailEnabled: v)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _PrefsGroup(
                title: isArabic ? 'الإعلانات' : 'Advertisements',
                children: [
                  SwitchListTile(
                    title: Text(
                      isArabic
                          ? 'قبول الإعلان ونشره'
                          : 'Advertisement Approved',
                    ),
                    value: p.adApproved,
                    onChanged: (v) => _update(p.copyWith(adApproved: v)),
                  ),
                  SwitchListTile(
                    title: Text(
                      isArabic ? 'رفض الإعلان' : 'Advertisement Rejected',
                    ),
                    value: p.adRejected,
                    onChanged: (v) => _update(p.copyWith(adRejected: v)),
                  ),
                  SwitchListTile(
                    title: Text(
                      isArabic ? 'طلب تعديلات من الإدارة' : 'Changes Requested',
                    ),
                    value: p.adChangesRequired,
                    onChanged: (v) => _update(p.copyWith(adChangesRequired: v)),
                  ),
                  SwitchListTile(
                    title: Text(
                      isArabic
                          ? 'قرب انتهاء الإعلان'
                          : 'Advertisement Expiring',
                    ),
                    value: p.adExpiring,
                    onChanged: (v) => _update(p.copyWith(adExpiring: v)),
                  ),
                  SwitchListTile(
                    title: Text(
                      isArabic ? 'انتهاء الإعلان' : 'Advertisement Expired',
                    ),
                    value: p.adExpired,
                    onChanged: (v) => _update(p.copyWith(adExpired: v)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _PrefsGroup(
                title: isArabic ? 'الرسائل والمحادثات' : 'Messages',
                children: [
                  SwitchListTile(
                    title: Text(isArabic ? 'رسالة جديدة' : 'New Message'),
                    value: p.newMessage,
                    onChanged: (v) => _update(p.copyWith(newMessage: v)),
                  ),
                  SwitchListTile(
                    title: Text(isArabic ? 'محادثة جديدة' : 'New Conversation'),
                    value: p.newConversation,
                    onChanged: (v) => _update(p.copyWith(newConversation: v)),
                  ),
                  SwitchListTile(
                    title: Text(
                      isArabic
                          ? 'تحديثات المحادثات المهمة'
                          : 'Conversation Updates',
                    ),
                    value: p.conversationUpdates,
                    onChanged: (v) =>
                        _update(p.copyWith(conversationUpdates: v)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _PrefsGroup(
                title: isArabic ? 'التفاعلات' : 'Engagement',
                children: [
                  SwitchListTile(
                    title: Text(
                      isArabic ? 'إضافة جديدة للمفضلة' : 'New Favorite',
                    ),
                    value: p.newFavorite,
                    onChanged: (v) => _update(p.copyWith(newFavorite: v)),
                  ),
                  SwitchListTile(
                    title: Text(isArabic ? 'تفاعل جديد' : 'New Interaction'),
                    value: p.newInteraction,
                    onChanged: (v) => _update(p.copyWith(newInteraction: v)),
                  ),
                  SwitchListTile(
                    title: Text(isArabic ? 'نشاط الإعلانات' : 'Ad Activity'),
                    value: p.adActivity,
                    onChanged: (v) => _update(p.copyWith(adActivity: v)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _PrefsGroup(
                title: isArabic ? 'الحساب والأمان' : 'Account & Security',
                children: [
                  SwitchListTile(
                    title: Text(
                      isArabic
                          ? 'تحديثات توثيق البائع'
                          : 'Seller Verification Updates',
                    ),
                    value: p.verificationUpdates,
                    onChanged: (v) =>
                        _update(p.copyWith(verificationUpdates: v)),
                  ),
                  SwitchListTile(
                    title: Text(
                      isArabic
                          ? 'تحديثات صلاحيات الأقسام'
                          : 'Category Permission Updates',
                    ),
                    value: p.categoryPermissionUpdates,
                    onChanged: (v) =>
                        _update(p.copyWith(categoryPermissionUpdates: v)),
                  ),
                  SwitchListTile(
                    key: const Key('notif_security_alerts_locked'),
                    title: Text(
                      isArabic
                          ? 'تنبيهات الأمان المهمة'
                          : 'Critical Security Alerts',
                    ),
                    subtitle: Text(
                      isArabic
                          ? 'مفعّلة دائماً لحماية حسابك ولا يمكن تعطيلها'
                          : 'Always enabled to protect your account',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    value: true,
                    onChanged: null,
                  ),
                  SwitchListTile(
                    title: Text(
                      isArabic
                          ? 'إعلانات وتنبيهات النظام'
                          : 'System Announcements',
                    ),
                    value: p.systemAnnouncements,
                    onChanged: (v) =>
                        _update(p.copyWith(systemAnnouncements: v)),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PrefsGroup extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _PrefsGroup({required this.title, required this.children});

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}
