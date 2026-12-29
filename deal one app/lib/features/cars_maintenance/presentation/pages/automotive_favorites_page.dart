import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/automotive_ecosystem_providers.dart';
import '../theme/automotive_dark_tokens.dart';

class AutomotiveFavoritesPage extends ConsumerStatefulWidget {
  const AutomotiveFavoritesPage({super.key});

  @override
  ConsumerState<AutomotiveFavoritesPage> createState() =>
      _AutomotiveFavoritesPageState();
}

class _AutomotiveFavoritesPageState
    extends ConsumerState<AutomotiveFavoritesPage> {
  String _selectedType = 'all';

  bool get _isAr => Localizations.localeOf(context).languageCode == 'ar';

  static const _filters = <Map<String, String>>[
    {'id': 'all', 'ar': 'الكل', 'en': 'All'},
    {'id': 'cars', 'ar': 'السيارات', 'en': 'Cars'},
    {'id': 'spare_parts', 'ar': 'قطع الغيار', 'en': 'Spare Parts'},
    {'id': 'maintenance', 'ar': 'مراكز الصيانة', 'en': 'Maintenance'},
    {'id': 'inspection', 'ar': 'خدمات الفحص', 'en': 'Inspections'},
  ];

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(automotiveFavoritesProvider(_selectedType));

    return Scaffold(
      backgroundColor: AutomotiveDarkTokens.canvas,
      appBar: AppBar(
        backgroundColor: AutomotiveDarkTokens.surface,
        foregroundColor: AutomotiveDarkTokens.textPrimary,
        title: Text(_isAr ? 'السيارات والخدمات المفضلة' : 'Automotive Favorites'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final f = _filters[index];
                final active = _selectedType == f['id'];
                return ChoiceChip(
                  label: Text(_isAr ? f['ar']! : f['en']!),
                  selected: active,
                  selectedColor: AutomotiveDarkTokens.amber,
                  backgroundColor: AutomotiveDarkTokens.surfaceElevated,
                  labelStyle: TextStyle(
                    color: active ? Colors.black : AutomotiveDarkTokens.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => _selectedType = f['id']!),
                );
              },
            ),
          ),
          Expanded(
            child: asyncData.when(
              loading: () => _buildLoadingSkeleton(),
              error: (err, _) => _buildErrorState(err.toString()),
              data: (data) {
                final items = (data['items'] as List<dynamic>? ?? const []);
                final collections =
                    (data['collections'] as List<dynamic>? ?? const []);
                if (items.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.favorite_border,
                              size: 56, color: AutomotiveDarkTokens.amber),
                          const SizedBox(height: 12),
                          Text(
                            _isAr
                                ? 'لا توجد عناصر مفضلة في هذا التصنيف بعد'
                                : 'No favorites in this category yet',
                            style: const TextStyle(
                              color: AutomotiveDarkTokens.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  color: AutomotiveDarkTokens.amber,
                  onRefresh: () async {
                    ref.invalidate(automotiveFavoritesProvider(_selectedType));
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = items[index] as Map<String, dynamic>;
                      final status =
                          (item['availabilityStatus'] ?? 'AVAILABLE').toString();
                      final listingId = (item['listingId'] ?? '').toString();
                      return _FavoriteCard(
                        item: item,
                        status: status,
                        isAr: _isAr,
                        onOpen: () => context.push('/listings/$listingId'),
                        onRemove: () async {
                          await ref
                              .read(automotiveEcosystemDatasourceProvider)
                              .removeFavorite(listingId);
                          ref.invalidate(
                              automotiveFavoritesProvider(_selectedType));
                        },
                        onMoveToList: collections.isEmpty
                            ? null
                            : () => _showMoveSheet(listingId, collections),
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

  Future<void> _showMoveSheet(
      String listingId, List<dynamic> collections) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AutomotiveDarkTokens.surface,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            _isAr ? 'نقل إلى قائمة مخصصة' : 'Move to Custom List',
            style: const TextStyle(
              color: AutomotiveDarkTokens.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          for (final col in collections)
            ListTile(
              title: Text(
                (col as Map<String, dynamic>)['name']?.toString() ?? '',
                style: const TextStyle(color: AutomotiveDarkTokens.textPrimary),
              ),
              trailing: const Icon(Icons.drive_file_move_outline,
                  color: AutomotiveDarkTokens.amber),
              onTap: () async {
                Navigator.pop(ctx);
                await ref
                    .read(automotiveEcosystemDatasourceProvider)
                    .moveFavoriteToCollection(listingId, col['id'].toString());
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(_isAr
                          ? 'تم نقل العنصر إلى القائمة بنجاح'
                          : 'Item moved to list'),
                    ),
                  );
                }
              },
            ),
        ],
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 4,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) => Container(
        height: 108,
        decoration: BoxDecoration(
          color: AutomotiveDarkTokens.surface,
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline,
                size: 48, color: AutomotiveDarkTokens.sosAccent),
            const SizedBox(height: 12),
            Text(
              _isAr ? 'تعذر تحميل المفضلة' : 'Failed to load favorites',
              style: const TextStyle(
                  color: AutomotiveDarkTokens.textPrimary, fontSize: 16),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () =>
                  ref.invalidate(automotiveFavoritesProvider(_selectedType)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AutomotiveDarkTokens.amber,
                foregroundColor: Colors.black,
              ),
              child: Text(_isAr ? 'إعادة المحاولة' : 'Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard({
    required this.item,
    required this.status,
    required this.isAr,
    required this.onOpen,
    required this.onRemove,
    this.onMoveToList,
  });

  final Map<String, dynamic> item;
  final String status;
  final bool isAr;
  final VoidCallback onOpen;
  final VoidCallback onRemove;
  final VoidCallback? onMoveToList;

  @override
  Widget build(BuildContext context) {
    final statusColor = status == 'AVAILABLE'
        ? Colors.greenAccent
        : status == 'SOLD'
            ? Colors.redAccent
            : Colors.orangeAccent;

    return InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AutomotiveDarkTokens.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AutomotiveDarkTokens.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.directions_car,
                  color: AutomotiveDarkTokens.amber, size: 32),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['title']?.toString() ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AutomotiveDarkTokens.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (item['price'] != null)
                        Text(
                          '${item['price']} ${item['currency'] ?? 'EGP'}',
                          style: const TextStyle(
                            color: AutomotiveDarkTokens.amber,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (onMoveToList != null)
              IconButton(
                icon: const Icon(Icons.playlist_add,
                    color: AutomotiveDarkTokens.textSecondary),
                onPressed: onMoveToList,
              ),
            IconButton(
              icon: const Icon(Icons.delete_outline,
                  color: AutomotiveDarkTokens.sosAccent),
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}
