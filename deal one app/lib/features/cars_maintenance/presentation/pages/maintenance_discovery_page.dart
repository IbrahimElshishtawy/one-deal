import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/providers/core_providers.dart';

final _maintenanceCentersProvider =
    FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>(
  (ref, search) async {
    final res = await ref.read(apiClientProvider).get(
      '/automotive/maintenance-centers',
      queryParameters: {
        if (search.trim().isNotEmpty) 'search': search.trim(),
        'limit': 30,
      },
    );
    final raw = res.data is Map<String, dynamic>
        ? res.data as Map<String, dynamic>
        : <String, dynamic>{};
    final data = raw['data'] is Map<String, dynamic>
        ? raw['data'] as Map<String, dynamic>
        : raw;
    final items = data['items'] is List ? data['items'] as List : const [];
    return items
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  },
);

/// Dedicated Maintenance Discovery Screen (Phase 3C).
/// Replaces the old redirect to Activity Hub ("طلباتي").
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

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final centersAsync = ref.watch(_maintenanceCentersProvider(_search));

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        foregroundColor: DealOneTokens.textPrimaryOf(context),
        title: const Text(
          'مراكز وخدمات الصيانة',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              onSubmitted: (v) => setState(() => _search = v.trim()),
              decoration: InputDecoration(
                hintText: 'ابحث عن مركز صيانة أو خدمة...',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: DealOneTokens.cardSurfaceOf(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: centersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('تعذر تحميل مراكز الصيانة'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () =>
                          ref.invalidate(_maintenanceCentersProvider(_search)),
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              ),
              data: (centers) {
                if (centers.isEmpty) {
                  return const Center(
                    child: Text('لا توجد مراكز صيانة متاحة حالياً'),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async =>
                      ref.invalidate(_maintenanceCentersProvider(_search)),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: centers.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final c = centers[index];
                      final name = c['name']?.toString() ?? 'مركز صيانة';
                      final city = c['city']?.toString() ?? '';
                      final district = c['district']?.toString() ?? '';
                      final location = [city, district]
                          .where((s) => s.isNotEmpty)
                          .join('، ');
                      final servicesCount =
                          (c['servicesCount'] as num?)?.toInt() ?? 0;
                      final isFeatured = c['isFeatured'] == true;

                      return Card(
                        color: DealOneTokens.cardSurfaceOf(context),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFFF59E0B)
                                .withValues(alpha: 0.15),
                            child: const Icon(
                              Icons.car_repair_rounded,
                              color: Color(0xFFF59E0B),
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (isFeatured)
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 16,
                                  color: Color(0xFFF59E0B),
                                ),
                            ],
                          ),
                          subtitle: Text(
                            [
                              if (location.isNotEmpty) location,
                              '$servicesCount خدمات متاحة',
                            ].join(' • '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => MaintenanceCenterDetailPage(
                                  center: c,
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class MaintenanceCenterDetailPage extends StatelessWidget {
  final Map<String, dynamic> center;

  const MaintenanceCenterDetailPage({super.key, required this.center});

  @override
  Widget build(BuildContext context) {
    final name = center['name']?.toString() ?? 'مركز صيانة';
    final desc = center['description']?.toString() ?? '';
    final address = center['address']?.toString() ?? '';
    final services = center['services'] is List
        ? (center['services'] as List).whereType<Map>().toList()
        : const <Map>[];

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        foregroundColor: DealOneTokens.textPrimaryOf(context),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (desc.isNotEmpty) ...[
            Text(desc, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 12),
          ],
          if (address.isNotEmpty) ...[
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 18),
                const SizedBox(width: 6),
                Expanded(child: Text(address)),
              ],
            ),
            const SizedBox(height: 16),
          ],
          const Text(
            'الخدمات المتاحة',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (services.isEmpty)
            const Text('لا توجد خدمات مدرجة حالياً')
          else
            ...services.map((s) {
              final title = s['title']?.toString() ?? '';
              final price = (s['price'] as num?)?.toDouble() ?? 0;
              return Card(
                color: DealOneTokens.cardSurfaceOf(context),
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(title),
                  trailing: Text(
                    price > 0 ? '${price.round()} ج.م' : 'حسب المعاينة',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFF59E0B),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
