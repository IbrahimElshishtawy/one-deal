import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/building_materials/application/providers/bm_buyer_providers.dart';
import 'package:market_space/features/building_materials/domain/entities/bm_buyer_entities.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Page 22/23 — Notification Settings Page (persisted to `/users/me/notifications/preferences`)
class BuildingMaterialsNotificationSettingsPage extends ConsumerWidget {
  const BuildingMaterialsNotificationSettingsPage({super.key});

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    BmNotificationPrefs next,
  ) async {
    try {
      await ref.read(bmNotificationPrefsProvider.notifier).save(next);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تحديث تفضيلات الإشعارات.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefsAsync = ref.watch(bmNotificationPrefsProvider);

    return BmBuyerPageScaffold(
      title: 'إعدادات الإشعارات',
      subtitle: 'التحكم في تنبيهات عروض الأسعار والتوريد ومؤشر السوق',
      body: prefsAsync.when(
        loading: () => const BmLoadingView(),
        error: (_, _) => BmErrorState(
          message: 'تعذر تحميل إعدادات الإشعارات.',
          onRetry: () => ref.invalidate(bmNotificationPrefsProvider),
        ),
        data: (prefs) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            BmSurfaceCard(
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: MaterialsDarkTokens.amber,
                    title: const Text(
                      'إشعارات عروض الأسعار (RFQ)',
                      style: TextStyle(
                        color: MaterialsDarkTokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    value: prefs.rfqQuotes,
                    onChanged: (v) =>
                        _save(context, ref, prefs.copyWith(rfqQuotes: v)),
                  ),
                  const Divider(color: MaterialsDarkTokens.border),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: MaterialsDarkTokens.amber,
                    title: const Text(
                      'تحديثات الطلبات وجداول التوريد',
                      style: TextStyle(
                        color: MaterialsDarkTokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    value: prefs.orderUpdates,
                    onChanged: (v) =>
                        _save(context, ref, prefs.copyWith(orderUpdates: v)),
                  ),
                  const Divider(color: MaterialsDarkTokens.border),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: MaterialsDarkTokens.amber,
                    title: const Text(
                      'تنبيهات تغير مؤشر الأسعار',
                      style: TextStyle(
                        color: MaterialsDarkTokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    value: prefs.priceAlerts,
                    onChanged: (v) =>
                        _save(context, ref, prefs.copyWith(priceAlerts: v)),
                  ),
                  const Divider(color: MaterialsDarkTokens.border),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: MaterialsDarkTokens.amber,
                    title: const Text(
                      'إشعارات التطبيق الفورية (Push)',
                      style: TextStyle(
                        color: MaterialsDarkTokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    value: prefs.pushEnabled,
                    onChanged: (v) =>
                        _save(context, ref, prefs.copyWith(pushEnabled: v)),
                  ),
                  const Divider(color: MaterialsDarkTokens.border),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: MaterialsDarkTokens.amber,
                    title: const Text(
                      'إشعارات البريد الإلكتروني',
                      style: TextStyle(
                        color: MaterialsDarkTokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    value: prefs.emailEnabled,
                    onChanged: (v) =>
                        _save(context, ref, prefs.copyWith(emailEnabled: v)),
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
