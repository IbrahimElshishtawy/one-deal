import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/security/session_state.dart';
import 'package:market_space/features/cars_maintenance/presentation/providers/maintenance_center_providers.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';

/// Automotive Maintenance Home Screen (Phase 1).
///
/// Implements the 14 required sections in exact order:
/// 1. Header titled الصيانة
/// 2. Quick Call button to dynamic maintenanceHotline from Backend
/// 3. Search bar
/// 4. Location selector
/// 5. "طلب صيانة الآن" CTA button
/// 6. Service categories (17 admin-manageable categories)
/// 7. Emergency services
/// 8. Nearby maintenance centers
/// 9. Maintenance offers
/// 10. Mobile services
/// 11. Spare parts
/// 12. Car care
/// 13. Recommended centers
/// 14. User's recent maintenance requests
class MaintenanceDiscoveryPage extends ConsumerStatefulWidget {
  const MaintenanceDiscoveryPage({super.key});

  @override
  ConsumerState<MaintenanceDiscoveryPage> createState() =>
      _MaintenanceDiscoveryPageState();
}

class _MaintenanceDiscoveryPageState
    extends ConsumerState<MaintenanceDiscoveryPage> {
  final _searchCtrl = TextEditingController();
  String _search = '';
  String _selectedCity = 'القاهرة';

  static const List<String> _cities = [
    'القاهرة',
    'الجيزة',
    'الإسكندرية',
    'المنصورة',
    'طنطا',
    'أسيوط',
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _callHotline(String hotline) async {
    if (hotline.trim().isEmpty) return;
    final uri = Uri(scheme: 'tel', path: hotline.trim());
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  IconData _iconForCategory(String key) {
    switch (key) {
      case 'build':
        return Icons.build_rounded;
      case 'electrical_services':
        return Icons.electrical_services_rounded;
      case 'fact_check':
        return Icons.fact_check_rounded;
      case 'engineering':
        return Icons.engineering_rounded;
      case 'settings':
        return Icons.settings_rounded;
      case 'tire_repair':
        return Icons.tire_repair_rounded;
      case 'ac_unit':
        return Icons.ac_unit_rounded;
      case 'album':
        return Icons.album_rounded;
      case 'oil_barrel':
        return Icons.opacity_rounded;
      case 'battery_charging_full':
        return Icons.battery_charging_full_rounded;
      case 'format_paint':
        return Icons.format_paint_rounded;
      case 'window':
        return Icons.window_rounded;
      case 'local_car_wash':
        return Icons.local_car_wash_rounded;
      case 'auto_awesome':
        return Icons.auto_awesome_rounded;
      case 'inventory_2':
        return Icons.inventory_2_rounded;
      case 'local_shipping':
        return Icons.local_shipping_rounded;
      case 'sos':
        return Icons.sos_rounded;
      default:
        return Icons.car_repair_rounded;
    }
  }

  Future<void> _pickCity() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AutomotiveDarkTokens.surface,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'اختر المدينة / الموقع',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              for (final city in _cities)
                ListTile(
                  leading: Icon(
                    Icons.location_on_outlined,
                    color: city == _selectedCity
                        ? AutomotiveDarkTokens.amber
                        : Colors.white54,
                  ),
                  title: Text(city, style: const TextStyle(color: Colors.white)),
                  onTap: () => Navigator.of(ctx).pop(city),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && mounted) {
      setState(() => _selectedCity = chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAuthenticated =
        ref.watch(sessionProvider).status == SessionStatus.authenticated;
    final query = MaintenanceHomeQuery(
      search: _search,
      city: _selectedCity,
      authenticated: isAuthenticated,
    );
    final homeAsync = ref.watch(maintenanceHomeProvider(query));

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AutomotiveDarkTokens.canvas,
        body: SafeArea(
          child: homeAsync.when(
            loading: () => const _MaintenanceSkeleton(),
            error: (err, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AutomotiveDarkTokens.amber,
                      size: 42,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'تعذر تحميل بيانات الصيانة',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => ref.invalidate(maintenanceHomeProvider(query)),
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              ),
            ),
            data: (data) {
              final settings =
                  (data['settings'] as Map?)?.cast<String, dynamic>() ??
                      const <String, dynamic>{};
              final hotline =
                  settings['maintenanceHotline']?.toString() ?? '';
              final categories = (data['categories'] as List? ?? const [])
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();
              final emergencyServices =
                  (data['emergencyServices'] as List? ?? const [])
                      .whereType<Map>()
                      .map((e) => Map<String, dynamic>.from(e))
                      .toList();
              final nearbyCenters =
                  (data['nearbyCenters'] as List? ?? const [])
                      .whereType<Map>()
                      .map((e) => Map<String, dynamic>.from(e))
                      .toList();
              final offers = (data['offers'] as List? ?? const [])
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();
              final mobileServices =
                  (data['mobileServices'] as List? ?? const [])
                      .whereType<Map>()
                      .map((e) => Map<String, dynamic>.from(e))
                      .toList();
              final spareParts = (data['spareParts'] as List? ?? const [])
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();
              final carCare = (data['carCare'] as List? ?? const [])
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();
              final recommendedCenters =
                  (data['recommendedCenters'] as List? ?? const [])
                      .whereType<Map>()
                      .map((e) => Map<String, dynamic>.from(e))
                      .toList();
              final recentRequests =
                  (data['recentUserRequests'] as List? ?? const [])
                      .whereType<Map>()
                      .map((e) => Map<String, dynamic>.from(e))
                      .toList();

              return RefreshIndicator(
                onRefresh: () async =>
                    ref.invalidate(maintenanceHomeProvider(query)),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  children: [
                    // 1. Header titled الصيانة
                    Row(
                      children: [
                        const Icon(
                          Icons.car_repair_rounded,
                          color: AutomotiveDarkTokens.amber,
                          size: 28,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'الصيانة',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 2. Quick Call Button to dynamic maintenanceHotline
                    if (hotline.isNotEmpty)
                      InkWell(
                        key: const Key('maintenance_hotline_call_btn'),
                        onTap: () => _callHotline(hotline),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: AutomotiveDarkTokens.amber
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AutomotiveDarkTokens.amber
                                  .withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.phone_in_talk_rounded,
                                color: AutomotiveDarkTokens.amber,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'الخط الساخن للصيانة',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      hotline,
                                      style: const TextStyle(
                                        color: AutomotiveDarkTokens.amber,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Chip(
                                label: Text('اتصال سريع'),
                                backgroundColor: AutomotiveDarkTokens.amber,
                                labelStyle: TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),

                    // 3. Search Bar
                    TextField(
                      controller: _searchCtrl,
                      style: const TextStyle(color: Colors.white),
                      textInputAction: TextInputAction.search,
                      onSubmitted: (v) => setState(() => _search = v.trim()),
                      decoration: InputDecoration(
                        hintText: 'ابحث عن خدمة صيانة أو مركز معتمد...',
                        hintStyle: const TextStyle(color: Colors.white54),
                        prefixIcon: const Icon(Icons.search_rounded,
                            color: Colors.white70),
                        filled: true,
                        fillColor: AutomotiveDarkTokens.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // 4. Location selector
                    InkWell(
                      onTap: _pickCity,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AutomotiveDarkTokens.surface,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              color: AutomotiveDarkTokens.amber,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'الموقع: $_selectedCity',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Text(
                              'تغيير',
                              style: TextStyle(
                                color: AutomotiveDarkTokens.amber,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 5. CTA: طلب صيانة الآن
                    FilledButton.icon(
                      key: const Key('request_maintenance_now_btn'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AutomotiveDarkTokens.amber,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () =>
                          context.push(RouteNames.carsMaintenanceRequestNew),
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      label: const Text(
                        'طلب صيانة الآن',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 6. Service Categories (17 admin-manageable categories)
                    const _SectionTitle('تصنيفات خدمات الصيانة'),
                    const SizedBox(height: 10),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: categories.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 1.15,
                      ),
                      itemBuilder: (context, index) {
                        final cat = categories[index];
                        return InkWell(
                          onTap: () => context.push(
                            '${RouteNames.carsMaintenanceRequestNew}?specialty=${cat['slug']}',
                          ),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AutomotiveDarkTokens.surface,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _iconForCategory(
                                    cat['iconKey']?.toString() ?? 'build',
                                  ),
                                  color: AutomotiveDarkTokens.amber,
                                  size: 24,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  cat['nameAr']?.toString() ?? '',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 20),

                    // 7. Emergency Services
                    const _SectionTitle('خدمات الطوارئ والإنقاذ'),
                    const SizedBox(height: 8),
                    if (emergencyServices.isEmpty)
                      const _EmptyStrip('لا توجد خدمات طوارئ متاحة حالياً')
                    else
                      SizedBox(
                        height: 92,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: emergencyServices.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (context, index) {
                            final e = emergencyServices[index];
                            final slug = e['slug']?.toString() ?? 'winch-rescue';
                            final name = e['nameAr']?.toString() ??
                                e['name']?.toString() ??
                                'طوارئ';
                            return ActionChip(
                              backgroundColor: Colors.redAccent.withValues(alpha: 0.16),
                              side: const BorderSide(color: Colors.redAccent),
                              avatar: const Icon(Icons.sos_rounded,
                                  color: Colors.redAccent, size: 18),
                              label: Text(
                                name,
                                style: const TextStyle(color: Colors.white),
                              ),
                              onPressed: () =>
                                  context.push('/cars/emergency/$slug'),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 20),

                    // 8. Nearby Maintenance Centers
                    const _SectionTitle('مراكز صيانة قريبة'),
                    const SizedBox(height: 8),
                    if (nearbyCenters.isEmpty)
                      const _EmptyStrip('لا توجد مراكز صيانة مسجلة حالياً')
                    else
                      for (final c in nearbyCenters)
                        _CenterCard(
                          center: c,
                          onRequestTap: () => context.push(
                            '${RouteNames.carsMaintenanceRequestNew}?centerId=${c['accountId'] ?? c['id'] ?? ''}',
                          ),
                        ),
                    const SizedBox(height: 16),

                    // 9. Maintenance Offers
                    const _SectionTitle('عروض الصيانة'),
                    const SizedBox(height: 8),
                    if (offers.isEmpty)
                      const _EmptyStrip('لا توجد عروض صيانة متاحة حالياً')
                    else
                      for (final o in offers)
                        Card(
                          color: AutomotiveDarkTokens.surface,
                          child: ListTile(
                            title: Text(
                              o['title']?.toString() ?? 'عرض صيانة',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        ),
                    const SizedBox(height: 16),

                    // 10. Mobile Services
                    const _SectionTitle('خدمات متنقلة'),
                    const SizedBox(height: 8),
                    if (mobileServices.isEmpty)
                      const _EmptyStrip('لا توجد خدمات متنقلة حالياً')
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: mobileServices
                            .map(
                              (m) => ActionChip(
                                backgroundColor: AutomotiveDarkTokens.surface,
                                avatar: const Icon(
                                  Icons.local_shipping_outlined,
                                  color: AutomotiveDarkTokens.amber,
                                  size: 18,
                                ),
                                label: Text(
                                  m['nameAr']?.toString() ?? '',
                                  style: const TextStyle(color: Colors.white),
                                ),
                                onPressed: () => context.push(
                                  '${RouteNames.carsMaintenanceRequestNew}?specialty=${m['slug']}',
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    const SizedBox(height: 16),

                    // 11. Spare Parts
                    const _SectionTitle('قطع الغيار'),
                    const SizedBox(height: 8),
                    if (spareParts.isEmpty)
                      const _EmptyStrip('لا توجد قطع غيار معروضة حالياً')
                    else
                      SizedBox(
                        height: 110,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: spareParts.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (context, index) {
                            final p = spareParts[index];
                            return Container(
                              width: 170,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AutomotiveDarkTokens.surface,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    p['nameAr']?.toString() ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'SKU: ${p['sku'] ?? ''}',
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${p['salePrice'] ?? 0} ج.م',
                                    style: const TextStyle(
                                      color: AutomotiveDarkTokens.amber,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 16),

                    // 12. Car Care
                    const _SectionTitle('العناية بالسيارة'),
                    const SizedBox(height: 8),
                    if (carCare.isEmpty)
                      const _EmptyStrip('لا توجد خدمات عناية بالسيارة حالياً')
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: carCare
                            .map(
                              (c) => ActionChip(
                                backgroundColor: AutomotiveDarkTokens.surface,
                                avatar: const Icon(
                                  Icons.auto_awesome_outlined,
                                  color: AutomotiveDarkTokens.amber,
                                  size: 18,
                                ),
                                label: Text(
                                  c['nameAr']?.toString() ?? '',
                                  style: const TextStyle(color: Colors.white),
                                ),
                                onPressed: () => context.push(
                                  '${RouteNames.carsMaintenanceRequestNew}?specialty=${c['slug']}',
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    const SizedBox(height: 16),

                    // 13. Recommended Centers
                    const _SectionTitle('مراكز موصى بها'),
                    const SizedBox(height: 8),
                    if (recommendedCenters.isEmpty)
                      const _EmptyStrip('لا توجد مراكز موصى بها حالياً')
                    else
                      for (final c in recommendedCenters)
                        _CenterCard(
                          center: c,
                          onRequestTap: () => context.push(
                            '${RouteNames.carsMaintenanceRequestNew}?centerId=${c['accountId'] ?? c['id'] ?? ''}',
                          ),
                        ),
                    const SizedBox(height: 16),

                    // 14. User's Recent Maintenance Requests
                    if (recentRequests.isNotEmpty) ...[
                      const _SectionTitle('آخر طلبات الصيانة الخاصة بك'),
                      const SizedBox(height: 8),
                      for (final r in recentRequests)
                        Card(
                          color: AutomotiveDarkTokens.surface,
                          child: ListTile(
                            leading: const Icon(
                              Icons.assignment_outlined,
                              color: AutomotiveDarkTokens.amber,
                            ),
                            title: Text(
                              r['problemType']?.toString() ?? 'طلب صيانة',
                              style: const TextStyle(color: Colors.white),
                            ),
                            subtitle: Text(
                              'المرجع: ${r['reference'] ?? ''} • المرحلة: ${r['workflowStage'] ?? r['status'] ?? ''}',
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 12,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chevron_left_rounded,
                              color: Colors.white54,
                            ),
                            onTap: () => context.push(
                              RouteNames.carsMaintenanceRequestDetailFor(
                                r['id'].toString(),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: AutomotiveDarkTokens.amber,
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _EmptyStrip extends StatelessWidget {
  final String text;
  const _EmptyStrip(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: AutomotiveDarkTokens.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white60, fontSize: 13),
      ),
    );
  }
}

class _CenterCard extends StatelessWidget {
  final Map<String, dynamic> center;
  final VoidCallback onRequestTap;

  const _CenterCard({required this.center, required this.onRequestTap});

  @override
  Widget build(BuildContext context) {
    final name = center['name']?.toString() ?? 'مركز صيانة';
    final city = center['city']?.toString() ?? '';
    final district = center['district']?.toString() ?? '';
    final location = [city, district].where((s) => s.isNotEmpty).join('، ');
    final servicesCount = (center['servicesCount'] as num?)?.toInt() ?? 0;

    return Card(
      color: AutomotiveDarkTokens.surface,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AutomotiveDarkTokens.amber.withValues(alpha: 0.16),
          child: const Icon(
            Icons.car_repair_rounded,
            color: AutomotiveDarkTokens.amber,
          ),
        ),
        title: Text(
          name,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          [if (location.isNotEmpty) location, '$servicesCount خدمات'].join(' • '),
          style: const TextStyle(color: Colors.white60, fontSize: 12),
        ),
        trailing: TextButton(
          onPressed: onRequestTap,
          child: const Text('طلب صيانة'),
        ),
      ),
    );
  }
}

class _MaintenanceSkeleton extends StatelessWidget {
  const _MaintenanceSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      itemBuilder: (_, index) => Container(
        height: index == 0 ? 54 : 84,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AutomotiveDarkTokens.surface,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
