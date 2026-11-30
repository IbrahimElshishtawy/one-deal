import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/settings/application/providers/user_settings_providers.dart';
import 'package:market_space/features/settings/domain/entities/user_settings_entities.dart';
import 'package:market_space/features/settings/presentation/widgets/settings_section_card.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// User Notification Preferences page backed by
/// `GET /users/me/notifications/preferences` & `PATCH /users/me/notifications/preferences`.
class NotificationSettingsPage extends ConsumerStatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  ConsumerState<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState
    extends ConsumerState<NotificationSettingsPage> {
  UserNotificationPreferencesEntity? _local;
  bool _isSaving = false;
  String? _lastError;

  Future<void> _updatePref(
    UserNotificationPreferencesEntity next,
    Map<String, dynamic> patch,
  ) async {
    if (_isSaving) return; // Prevent duplicate concurrent requests
    final previous = _local;
    setState(() {
      _local = next;
      _isSaving = true;
      _lastError = null;
    });

    try {
      final saved = await ref
          .read(userSettingsRepositoryProvider)
          .updateNotificationPreferences(patch);
      if (!mounted) return;
      setState(() {
        _local = saved;
        _isSaving = false;
      });
    } catch (err) {
      if (!mounted) return;
      final isArabic = Directionality.of(context) == TextDirection.rtl;
      final msg = ErrorPresenter.present(err, isArabic: isArabic).message;
      setState(() {
        _local = previous;
        _isSaving = false;
        _lastError = msg;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: DealOneTokens.dangerRed,
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: isArabic ? 'إعادة المحاولة' : 'Retry',
            textColor: Colors.white,
            onPressed: () => _updatePref(next, patch),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final asyncPrefs = ref.watch(userNotificationPreferencesProvider);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic ? 'إعدادات الإشعارات' : 'Notification Preferences',
              showBackButton: true,
              trailing: _isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : null,
            ),
            Expanded(
              child: asyncPrefs.when(
                loading: () => const Center(child: DealOneDotLoader()),
                error: (err, _) => DealOneErrorStateView(
                  error: err,
                  onRetry: () =>
                      ref.invalidate(userNotificationPreferencesProvider),
                ),
                data: (fetched) {
                  final prefs = _local ?? fetched;
                  return RefreshIndicator(
                    color: DealOneTokens.navy,
                    onRefresh: () async {
                      _local = null;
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
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Device permission separation notice
                                Container(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  decoration: BoxDecoration(
                                    color: AppColors.isDark(context)
                                        ? AppColors.darkInfoTint
                                        : AppColors.infoTint,
                                    borderRadius: AppRadii.lg,
                                    border: Border.all(
                                      color: AppColors.infoOf(context)
                                          .withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.info_outline_rounded,
                                        color: AppColors.infoOf(context),
                                        size: 20,
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Expanded(
                                        child: Text(
                                          isArabic
                                              ? 'هذه التفضيلات تُحفظ في حسابك على الخادم. لتفعيل أو إيقاف إشعارات الجهاز (Push) بشكل كامل، تأكد من أذونات الإشعارات في إعدادات جهازك.'
                                              : 'These preferences are saved to your account on the server. Device-level push delivery also depends on your OS notification permissions and push gateway configuration.',
                                          style: TextStyle(
                                            fontSize: 12,
                                            height: 1.45,
                                            color: DealOneTokens.textPrimaryOf(
                                              context,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_lastError != null) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Text(
                                    _lastError!,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: DealOneTokens.dangerRed,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: AppSpacing.lg),

                                // 1. Delivery Channels
                                SettingsSectionCard(
                                  title: isArabic
                                      ? 'قنوات الإشعارات'
                                      : 'Notification Channels',
                                  children: [
                                    _SwitchRow(
                                      title: isArabic
                                          ? 'إشعارات داخل التطبيق'
                                          : 'In-App Notifications',
                                      subtitle: isArabic
                                          ? 'عرض التنبيهات داخل صندوق الإشعارات'
                                          : 'Show alerts inside your in-app inbox',
                                      value: prefs.inAppEnabled,
                                      enabled: !_isSaving,
                                      onChanged: (v) => _updatePref(
                                        prefs.copyWith(inAppEnabled: v),
                                        {'inAppEnabled': v},
                                      ),
                                    ),
                                    _SwitchRow(
                                      title: isArabic
                                          ? 'إشعارات الدفع (Push)'
                                          : 'Push Notifications',
                                      subtitle: isArabic
                                          ? 'استلام تنبيهات فورية عند توفر خدمة Push على الجهاز'
                                          : 'Receive instant alerts when push delivery is active on your device',
                                      value: prefs.pushEnabled,
                                      enabled: !_isSaving,
                                      onChanged: (v) => _updatePref(
                                        prefs.copyWith(pushEnabled: v),
                                        {'pushEnabled': v},
                                      ),
                                    ),
                                    _SwitchRow(
                                      title: isArabic
                                          ? 'إشعارات البريد الإلكتروني'
                                          : 'Email Notifications',
                                      subtitle: isArabic
                                          ? 'ملخصات وتحديثات مهمة عبر البريد'
                                          : 'Important summaries and updates via email',
                                      value: prefs.emailEnabled,
                                      enabled: !_isSaving,
                                      onChanged: (v) => _updatePref(
                                        prefs.copyWith(emailEnabled: v),
                                        {'emailEnabled': v},
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.lg),

                                // 2. Notification Categories
                                SettingsSectionCard(
                                  title: isArabic
                                      ? 'فئات الإشعارات'
                                      : 'Notification Categories',
                                  children: [
                                    _SwitchRow(
                                      title: isArabic
                                          ? 'الرسائل والمحادثات'
                                          : 'Messages & Chats',
                                      subtitle: isArabic
                                          ? 'رسائل جديدة وتحديثات المحادثات مع البائعين والمشترين'
                                          : 'New messages and chat updates',
                                      value: prefs.newMessage,
                                      enabled: !_isSaving,
                                      onChanged: (v) => _updatePref(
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
                                    _SwitchRow(
                                      title: isArabic
                                          ? 'نشاط الإعلانات'
                                          : 'Listing Activity',
                                      subtitle: isArabic
                                          ? 'الموافقة على الإعلانات، التفاعلات، وتحديثات الحالة'
                                          : 'Listing approvals, favorites, and status changes',
                                      value: prefs.adActivity,
                                      enabled: !_isSaving,
                                      onChanged: (v) => _updatePref(
                                        prefs.copyWith(
                                          adActivity: v,
                                          adApproved: v,
                                          adRejected: v,
                                          adExpiring: v,
                                        ),
                                        {
                                          'adActivity': v,
                                          'adApproved': v,
                                          'adRejected': v,
                                          'adExpiring': v,
                                        },
                                      ),
                                    ),
                                    _SwitchRow(
                                      title: isArabic
                                          ? 'تحديثات توثيق البائع'
                                          : 'Seller Verification Updates',
                                      subtitle: isArabic
                                          ? 'حالة طلبات التوثيق وترقية الحساب التجاري'
                                          : 'Verification status and company upgrade decisions',
                                      value: prefs.verificationUpdates,
                                      enabled: !_isSaving,
                                      onChanged: (v) => _updatePref(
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
                                    _SwitchRow(
                                      title: isArabic
                                          ? 'المواعيد والمعاينات'
                                          : 'Appointments & Inspections',
                                      subtitle: isArabic
                                          ? 'تأكيد أو تعديل أو إلغاء مواعيد المعاينات والطلبات'
                                          : 'Confirmation, changes, and reminders for inspections',
                                      value: prefs.appointmentUpdates,
                                      enabled: !_isSaving,
                                      onChanged: (v) => _updatePref(
                                        prefs.copyWith(appointmentUpdates: v),
                                        {'appointmentUpdates': v},
                                      ),
                                    ),
                                    _SwitchRow(
                                      title: isArabic
                                          ? 'العروض والإشعارات الترويجية'
                                          : 'Promotional Notifications',
                                      subtitle: isArabic
                                          ? 'عروض خاصة وتنبيهات موسمية من ديل ون'
                                          : 'Special offers and marketplace promotions',
                                      value: prefs.promotionalNotifications,
                                      enabled: !_isSaving,
                                      onChanged: (v) => _updatePref(
                                        prefs.copyWith(
                                          promotionalNotifications: v,
                                        ),
                                        {'promotionalNotifications': v},
                                      ),
                                    ),
                                    _SwitchRow(
                                      title: isArabic
                                          ? 'أمان الحساب (مفعّل دائماً)'
                                          : 'Account Security (Always On)',
                                      subtitle: isArabic
                                          ? 'تنبيهات تسجيل الدخول وتغيير كلمة المرور لحماية حسابك'
                                          : 'Critical login and password security alerts cannot be disabled',
                                      value: true,
                                      enabled: false,
                                      onChanged: null,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final bool enabled;
  final ValueChanged<bool>? onChanged;

  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 4,
      ),
      activeThumbColor: Colors.white,
      activeTrackColor: DealOneTokens.navy,
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w700,
          color: DealOneTokens.textPrimaryOf(context),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 12,
          color: DealOneTokens.textSecondaryOf(context),
        ),
      ),
      value: value,
      onChanged: enabled ? onChanged : null,
    );
  }
}
