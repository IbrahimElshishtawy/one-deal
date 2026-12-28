import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/real_estate/hub/data/real_estate_hub_repository.dart';

class RecentlyViewedPropertiesScreen extends ConsumerStatefulWidget {
  const RecentlyViewedPropertiesScreen({super.key});

  @override
  ConsumerState<RecentlyViewedPropertiesScreen> createState() =>
      _RecentlyViewedPropertiesScreenState();
}

class _RecentlyViewedPropertiesScreenState
    extends ConsumerState<RecentlyViewedPropertiesScreen> {
  static const _bg = Color(0xFF0F1115);
  static const _card = Color(0xFF1A1D21);
  static const _border = Color(0xFF2A2F36);
  static const _amber = Color(0xFFF59E0B);

  final Set<String> _dismissedIds = {};

  @override
  Widget build(BuildContext context) {
    final asyncItems = ref.watch(reViewedHistoryProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _card,
          title: const Text(
            'سجل المشاهدة',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: _card,
                    title: const Text(
                      'مسح سجل المشاهدة؟',
                      style: TextStyle(color: Colors.white),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('إلغاء'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text(
                          'مسح',
                          style: TextStyle(color: Colors.redAccent),
                        ),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  final list = asyncItems.value ?? [];
                  setState(() {
                    for (final i in list) {
                      _dismissedIds.add(i['id']?.toString() ?? '');
                    }
                  });
                }
              },
              child: const Text(
                'مسح السجل',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
          ],
        ),
        body: asyncItems.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'تعذر تحميل سجل المشاهدة',
                  style: TextStyle(color: Colors.redAccent),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(reViewedHistoryProvider),
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
          data: (raw) {
            final items = raw
                .where((e) => !_dismissedIds.contains(e['id']?.toString()))
                .toList();
            if (items.isEmpty) {
              return const Center(
                child: Text(
                  'لا توجد عقارات في سجل المشاهدة حالياً',
                  style: TextStyle(color: Colors.white60),
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final item = items[idx];
                final id = item['id']?.toString() ?? '';
                final title = item['title']?.toString() ?? 'عقار';
                final price = item['price'] ?? 0;
                final currency = item['currency']?.toString() ?? 'EGP';
                final location = item['location']?.toString() ?? '';
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => context.push('${RouteNames.realEstateDetail}/$id'),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$price $currency • $location',
                                style: const TextStyle(
                                  color: _amber,
                                  fontSize: 12.5,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white38,
                            size: 18,
                          ),
                          onPressed: () => setState(() => _dismissedIds.add(id)),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
