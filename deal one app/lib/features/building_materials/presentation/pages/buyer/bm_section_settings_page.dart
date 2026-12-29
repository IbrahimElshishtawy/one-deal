import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/building_materials/application/providers/bm_buyer_providers.dart';
import 'package:market_space/features/building_materials/domain/entities/bm_buyer_entities.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Page 21/23 — Section Settings Page (persisted to `/users/me/settings`)
class BuildingMaterialsSectionSettingsPage extends ConsumerWidget {
  const BuildingMaterialsSectionSettingsPage({super.key});

  Future<void> _update(
    BuildContext context,
    WidgetRef ref,
    BmSectionSettings next,
  ) async {
    try {
      await ref.read(bmSectionSettingsProvider.notifier).save(next);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر حفظ الإعدادات. تحقق من الاتصال.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(bmSectionSettingsProvider);

    return BmBuyerPageScaffold(
      title: 'إعدادات القسم',
      subtitle: 'تخصيص تفضيلات الشراء والعرض لقسم مواد البناء والكهرباء',
      body: settingsAsync.when(
        loading: () => const BmLoadingView(),
        error: (_, _) => BmErrorState(
          message: 'تعذر تحميل إعدادات القسم.',
          onRetry: () => ref.invalidate(bmSectionSettingsProvider),
        ),
        data: (settings) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            BmSurfaceCard(
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'وحدة القياس الافتراضية',
                      style: TextStyle(
                        color: MaterialsDarkTokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    trailing: DropdownButton<String>(
                      dropdownColor: MaterialsDarkTokens.surface,
                      value: const ['طن', 'متر', 'لفة', 'قطعة']
                              .contains(settings.defaultUnit)
                          ? settings.defaultUnit
                          : 'طن',
                      style: const TextStyle(
                        color: MaterialsDarkTokens.amber,
                        fontWeight: FontWeight.w700,
                      ),
                      items: const ['طن', 'متر', 'لفة', 'قطعة']
                          .map(
                            (u) => DropdownMenuItem(value: u, child: Text(u)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          _update(
                            context,
                            ref,
                            settings.copyWith(defaultUnit: v),
                          );
                        }
                      },
                    ),
                  ),
                  const Divider(color: MaterialsDarkTokens.border),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: MaterialsDarkTokens.amber,
                    title: const Text(
                      'عرض الأسعار شاملة الضريبة',
                      style: TextStyle(
                        color: MaterialsDarkTokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    value: settings.showVatInclusive,
                    onChanged: (v) => _update(
                      context,
                      ref,
                      settings.copyWith(showVatInclusive: v),
                    ),
                  ),
                  const Divider(color: MaterialsDarkTokens.border),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: MaterialsDarkTokens.amber,
                    title: const Text(
                      'مقارنة عروض الأسعار تلقائياً',
                      style: TextStyle(
                        color: MaterialsDarkTokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    value: settings.autoCompareQuotes,
                    onChanged: (v) => _update(
                      context,
                      ref,
                      settings.copyWith(autoCompareQuotes: v),
                    ),
                  ),
                  const Divider(color: MaterialsDarkTokens.border),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: MaterialsDarkTokens.amber,
                    title: const Text(
                      'العرض المضغوط لقوائم المنتجات',
                      style: TextStyle(
                        color: MaterialsDarkTokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    value: settings.compactCards,
                    onChanged: (v) => _update(
                      context,
                      ref,
                      settings.copyWith(compactCards: v),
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
