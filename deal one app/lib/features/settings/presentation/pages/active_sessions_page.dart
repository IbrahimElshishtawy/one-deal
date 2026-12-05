import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/settings/application/providers/user_settings_providers.dart';
import 'package:market_space/features/settings/domain/entities/user_settings_entities.dart';
import 'package:market_space/features/settings/presentation/widgets/security/active_session_card.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Standalone Active Sessions management page.
/// Displays real sessions from `GET /auth/sessions`, highlights current device,
/// revokes individual sessions (`DELETE /auth/sessions/:id`), and logs out all
/// other devices (`POST /auth/sessions/terminate-others`).
class ActiveSessionsPage extends ConsumerStatefulWidget {
  const ActiveSessionsPage({super.key});

  @override
  ConsumerState<ActiveSessionsPage> createState() => _ActiveSessionsPageState();
}

class _ActiveSessionsPageState extends ConsumerState<ActiveSessionsPage> {
  String? _revokingSessionId;
  bool _terminatingOthers = false;

  Future<void> _confirmAndRevokeSession(UserActiveSessionEntity session) async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isArabic ? 'إنهاء الجلسة' : 'Revoke Session'),
        content: Text(
          isArabic
              ? 'سيتم تسجيل الخروج فوراً من هذا الجهاز ولن يتمكن من تجديد الجلسة. هل تريد المتابعة؟'
              : 'This device will be signed out immediately and will not be able to refresh its session. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: DealOneTokens.dangerRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isArabic ? 'إنهاء الجلسة' : 'Revoke'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _revokingSessionId = session.id);

    try {
      await ref.read(userSettingsRepositoryProvider).revokeSession(session.id);
      ref.invalidate(userActiveSessionsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic ? 'تم إنهاء الجلسة بنجاح' : 'Session revoked successfully',
          ),
        ),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: DealOneTokens.dangerRed,
          content: Text(
            ErrorPresenter.present(err, isArabic: isArabic).message,
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _revokingSessionId = null);
      }
    }
  }

  Future<void> _confirmTerminateOtherDevices() async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isArabic
              ? 'تسجيل الخروج من جميع الأجهزة الأخرى'
              : 'Log Out From Other Devices',
        ),
        content: Text(
          isArabic
              ? 'سيتم إنهاء جميع الجلسات النشطة على الأجهزة الأخرى مع الإبقاء على جلستك الحالية متصلة.'
              : 'All other active sessions will be revoked while keeping your current device signed in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: DealOneTokens.dangerRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isArabic ? 'تأكيد' : 'Log Out Others'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _terminatingOthers = true);

    try {
      final count = await ref
          .read(userSettingsRepositoryProvider)
          .terminateOtherSessions();
      ref.invalidate(userActiveSessionsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم إنهاء $count جلسة على الأجهزة الأخرى'
                : 'Revoked $count session(s) on other devices',
          ),
        ),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: DealOneTokens.dangerRed,
          content: Text(
            ErrorPresenter.present(err, isArabic: isArabic).message,
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _terminatingOthers = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final sessionsAsync = ref.watch(userActiveSessionsProvider);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic ? 'الجلسات النشطة' : 'Active Sessions',
              showBackButton: true,
            ),
            Expanded(
              child: RefreshIndicator(
                color: DealOneTokens.navy,
                onRefresh: () async {
                  ref.invalidate(userActiveSessionsProvider);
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
                        child: sessionsAsync.when(
                          loading: () => const Padding(
                            padding: EdgeInsets.symmetric(vertical: 48),
                            child: Center(child: DealOneDotLoader()),
                          ),
                          error: (err, _) => DealOneErrorStateView(
                            error: err,
                            onRetry: () =>
                                ref.invalidate(userActiveSessionsProvider),
                          ),
                          data: (sessions) {
                            if (sessions.isEmpty) {
                              return DealOneEmptyStateView(
                                icon: Icons.devices_other_rounded,
                                title: isArabic
                                    ? 'لا توجد جلسات نشطة'
                                    : 'No Active Sessions',
                                description: isArabic
                                    ? 'ستظهر هنا الأجهزة المتصلة بحسابك.'
                                    : 'Devices signed in to your account will appear here.',
                              );
                            }

                            final currentSessions = sessions
                                .where((s) => s.isCurrent)
                                .toList();
                            final otherSessions = sessions
                                .where((s) => !s.isCurrent)
                                .toList();

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (currentSessions.isNotEmpty) ...[
                                  _SectionLabel(
                                    label: isArabic
                                        ? 'هذا الجهاز'
                                        : 'This Device',
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  ...currentSessions.map(
                                    (s) => Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: AppSpacing.sm,
                                      ),
                                      child: ActiveSessionCard(session: s),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                ],

                                if (otherSessions.isNotEmpty) ...[
                                  _SectionLabel(
                                    label: isArabic
                                        ? 'أجهزة أخرى (${otherSessions.length})'
                                        : 'Other Devices (${otherSessions.length})',
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  ...otherSessions.map(
                                    (s) => Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: AppSpacing.sm,
                                      ),
                                      child: ActiveSessionCard(
                                        session: s,
                                        isRevoking: _revokingSessionId == s.id,
                                        onRevoke: () =>
                                            _confirmAndRevokeSession(s),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minHeight: DealOneTokens.buttonMinHeight,
                                    ),
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor:
                                            DealOneTokens.dangerRed,
                                        side: BorderSide(
                                          color: DealOneTokens.dangerRed
                                              .withValues(alpha: 0.55),
                                        ),
                                        shape: const RoundedRectangleBorder(
                                          borderRadius: AppRadii.md,
                                        ),
                                      ),
                                      onPressed: _terminatingOthers
                                          ? null
                                          : _confirmTerminateOtherDevices,
                                      icon: _terminatingOthers
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: DealOneTokens.dangerRed,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.phonelink_erase_rounded,
                                              size: 20,
                                            ),
                                      label: Text(
                                        isArabic
                                            ? 'تسجيل الخروج من جميع الأجهزة الأخرى'
                                            : 'Log Out From All Other Devices',
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ] else ...[
                                  Container(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.md,
                                    ),
                                    decoration: DealOneTokens.cardDecoration(
                                      context,
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.verified_user_outlined,
                                          color: DealOneTokens.successGreen,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            isArabic
                                                ? 'لا توجد أجهزة أخرى مسجلة الدخول حالياً.'
                                                : 'No other devices are currently signed in.',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color:
                                                  DealOneTokens.textSecondaryOf(
                                                    context,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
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

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: DealOneTokens.textSecondaryOf(context),
        ),
      ),
    );
  }
}
