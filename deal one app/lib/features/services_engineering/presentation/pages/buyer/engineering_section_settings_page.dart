import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Engineering Section Settings & Notification Preferences (Phase 7).
///
/// Backed by `/api/v1/engineering-services/preferences` (strictly isolated
/// from other marketplace sections).
class EngineeringSectionSettingsPage extends ConsumerStatefulWidget {
  const EngineeringSectionSettingsPage({super.key});

  @override
  ConsumerState<EngineeringSectionSettingsPage> createState() =>
      _EngineeringSectionSettingsPageState();
}

class _EngineeringSectionSettingsPageState
    extends ConsumerState<EngineeringSectionSettingsPage> {
  EngineeringPreferencesEntity? _draft;
  bool _saving = false;

  Future<void> _save(EngineeringPreferencesEntity prefs) async {
    setState(() => _saving = true);
    try {
      final updated = await ref
          .read(engineeringBuyerRepositoryProvider)
          .updatePreferences(prefs);
      if (mounted) {
        setState(() {
          _draft = updated;
          _saving = false;
        });
      }
      ref.invalidate(engineeringPreferencesProvider);
    } catch (_) {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final prefsAsync = ref.watch(engineeringPreferencesProvider);

    return Scaffold(
      key: const Key('engineering_section_settings_page'),
      backgroundColor: ServicesDarkTokens.canvas,
      drawer: const ServicesDrawer(),
      appBar: AppBar(
        backgroundColor: ServicesDarkTokens.surface,
        foregroundColor: ServicesDarkTokens.textPrimary,
        elevation: 0,
        title: Text(
          isArabic ? 'إعدادات قسم الخدمات الهندسية' : 'Engineering Settings',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: prefsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: ElevatedButton(
              onPressed: () => ref.invalidate(engineeringPreferencesProvider),
              child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
            ),
          ),
          data: (loaded) {
            final prefs = _draft ?? loaded;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  isArabic
                      ? 'نطاق البحث الجغرافي: ${prefs.searchRadiusKm} كم'
                      : 'Search Radius: ${prefs.searchRadiusKm} km',
                  style: const TextStyle(
                    color: ServicesDarkTokens.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Slider(
                  key: const Key('eng_settings_radius_slider'),
                  value: prefs.searchRadiusKm.toDouble().clamp(5, 200),
                  min: 5,
                  max: 200,
                  divisions: 39,
                  activeColor: ServicesDarkTokens.amber,
                  onChanged: (v) => setState(
                    () => _draft = EngineeringPreferencesEntity(
                      searchRadiusKm: v.round(),
                      preferredSpecialties: prefs.preferredSpecialties,
                      showEngineers: prefs.showEngineers,
                      showOffices: prefs.showOffices,
                      notifyQuotes: prefs.notifyQuotes,
                      notifyAppointments: prefs.notifyAppointments,
                      notifyProjectUpdates: prefs.notifyProjectUpdates,
                    ),
                  ),
                ),
                SwitchListTile.adaptive(
                  key: const Key('eng_settings_show_engineers'),
                  value: prefs.showEngineers,
                  activeThumbColor: ServicesDarkTokens.amber,
                  title: Text(
                    isArabic ? 'إظهار المهندسين المستقلين' : 'Show Independent Engineers',
                    style: const TextStyle(color: ServicesDarkTokens.textPrimary),
                  ),
                  onChanged: (v) => setState(
                    () => _draft = EngineeringPreferencesEntity(
                      searchRadiusKm: prefs.searchRadiusKm,
                      preferredSpecialties: prefs.preferredSpecialties,
                      showEngineers: v,
                      showOffices: prefs.showOffices,
                      notifyQuotes: prefs.notifyQuotes,
                      notifyAppointments: prefs.notifyAppointments,
                      notifyProjectUpdates: prefs.notifyProjectUpdates,
                    ),
                  ),
                ),
                SwitchListTile.adaptive(
                  key: const Key('eng_settings_show_offices'),
                  value: prefs.showOffices,
                  activeThumbColor: ServicesDarkTokens.amber,
                  title: Text(
                    isArabic ? 'إظهار المكاتب الهندسية' : 'Show Engineering Offices',
                    style: const TextStyle(color: ServicesDarkTokens.textPrimary),
                  ),
                  onChanged: (v) => setState(
                    () => _draft = EngineeringPreferencesEntity(
                      searchRadiusKm: prefs.searchRadiusKm,
                      preferredSpecialties: prefs.preferredSpecialties,
                      showEngineers: prefs.showEngineers,
                      showOffices: v,
                      notifyQuotes: prefs.notifyQuotes,
                      notifyAppointments: prefs.notifyAppointments,
                      notifyProjectUpdates: prefs.notifyProjectUpdates,
                    ),
                  ),
                ),
                SwitchListTile.adaptive(
                  key: const Key('eng_settings_notify_quotes'),
                  value: prefs.notifyQuotes,
                  activeThumbColor: ServicesDarkTokens.amber,
                  title: Text(
                    isArabic ? 'إشعارات عروض الأسعار' : 'Quote Notifications',
                    style: const TextStyle(color: ServicesDarkTokens.textPrimary),
                  ),
                  onChanged: (v) => setState(
                    () => _draft = EngineeringPreferencesEntity(
                      searchRadiusKm: prefs.searchRadiusKm,
                      preferredSpecialties: prefs.preferredSpecialties,
                      showEngineers: prefs.showEngineers,
                      showOffices: prefs.showOffices,
                      notifyQuotes: v,
                      notifyAppointments: prefs.notifyAppointments,
                      notifyProjectUpdates: prefs.notifyProjectUpdates,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('eng_settings_save_btn'),
                    onPressed: _saving ? null : () => _save(prefs),
                    style: FilledButton.styleFrom(
                      backgroundColor: ServicesDarkTokens.amber,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      _saving
                          ? (isArabic ? 'جاري الحفظ...' : 'Saving...')
                          : (isArabic ? 'حفظ الإعدادات' : 'Save Settings'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
