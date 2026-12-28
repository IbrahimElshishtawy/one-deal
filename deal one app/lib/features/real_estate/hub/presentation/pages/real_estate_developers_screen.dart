import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/real_estate/hub/data/real_estate_hub_repository.dart';

class RealEstateDevelopersScreen extends ConsumerStatefulWidget {
  const RealEstateDevelopersScreen({super.key});

  @override
  ConsumerState<RealEstateDevelopersScreen> createState() =>
      _RealEstateDevelopersScreenState();
}

class _RealEstateDevelopersScreenState
    extends ConsumerState<RealEstateDevelopersScreen> {
  static const _bg = Color(0xFF0F1115);
  static const _card = Color(0xFF1A1D21);
  static const _border = Color(0xFF2A2F36);
  static const _amber = Color(0xFFF59E0B);

  final _searchCtrl = TextEditingController();
  String _search = '';
  String? _type;
  bool _verifiedOnly = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asyncDevs = ref.watch(
      reDevelopersProvider((
        search: _search,
        type: _type,
        verifiedOnly: _verifiedOnly,
      )),
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _card,
          title: const Text(
            'الشركات والمطورين العقاريين',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _search = v),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'ابحث عن شركة أو مطور عقاري...',
                  hintStyle: const TextStyle(color: Colors.white38),
                  prefixIcon: const Icon(Icons.search, color: Colors.white54),
                  filled: true,
                  fillColor: _card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _border),
                  ),
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  _pill('الكل', _type == null && !_verifiedOnly, () {
                    setState(() {
                      _type = null;
                      _verifiedOnly = false;
                    });
                  }),
                  const SizedBox(width: 8),
                  _pill('مطورين عقاريين', _type == 'company', () {
                    setState(() => _type = 'company');
                  }),
                  const SizedBox(width: 8),
                  _pill('مكاتب تسويق', _type == 'office', () {
                    setState(() => _type = 'office');
                  }),
                  const SizedBox(width: 8),
                  _pill('موثقين', _verifiedOnly, () {
                    setState(() => _verifiedOnly = !_verifiedOnly);
                  }),
                ],
              ),
            ),
            Expanded(
              child: asyncDevs.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'تعذر تحميل دليل الشركات حالياً',
                        style: TextStyle(color: Colors.redAccent),
                      ),
                      TextButton(
                        onPressed: () => ref.invalidate(reDevelopersProvider),
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return const Center(
                      child: Text(
                        'لا توجد شركات مطابقة للبحث حالياً',
                        style: TextStyle(color: Colors.white60),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, idx) {
                      final dev = items[idx];
                      final name = dev['name']?.toString() ?? 'شركة عقارية';
                      final isVerified = dev['isVerified'] == true;
                      final count = dev['activeListingsCount'] ?? 0;
                      final sellerId = dev['sellerId']?.toString() ?? '';
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor: _amber.withValues(alpha: 0.2),
                                  child: const Icon(
                                    Icons.apartment_rounded,
                                    color: _amber,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 15,
                                              ),
                                            ),
                                          ),
                                          if (isVerified) ...[
                                            const SizedBox(width: 4),
                                            const Icon(
                                              Icons.verified_rounded,
                                              color: Color(0xFF3B82F6),
                                              size: 16,
                                            ),
                                          ],
                                        ],
                                      ),
                                      Text(
                                        '$count عقار نشط',
                                        style: const TextStyle(
                                          color: Colors.white60,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _amber,
                                      foregroundColor: Colors.black,
                                    ),
                                    onPressed: sellerId.isEmpty
                                        ? null
                                        : () => context.push(
                                            RouteNames.sellerPublicProfileFor(
                                              sellerId,
                                            ),
                                          ),
                                    child: const Text(
                                      'عرض البروفايل',
                                      style: TextStyle(fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: _amber,
      backgroundColor: _card,
      labelStyle: TextStyle(
        color: selected ? Colors.black : Colors.white70,
        fontWeight: FontWeight.w700,
      ),
      onSelected: (_) => onTap(),
    );
  }
}
