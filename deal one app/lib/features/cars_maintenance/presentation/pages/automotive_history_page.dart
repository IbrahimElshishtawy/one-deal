import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/automotive_ecosystem_providers.dart';
import '../theme/automotive_dark_tokens.dart';

class AutomotiveHistoryPage extends ConsumerStatefulWidget {
  const AutomotiveHistoryPage({super.key});

  @override
  ConsumerState<AutomotiveHistoryPage> createState() =>
      _AutomotiveHistoryPageState();
}

class _AutomotiveHistoryPageState extends ConsumerState<AutomotiveHistoryPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  bool get _isAr => Localizations.localeOf(context).languageCode == 'ar';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searches = ref.watch(automotiveSearchHistoryProvider);
    final views = ref.watch(automotiveViewHistoryProvider);

    return Scaffold(
      backgroundColor: AutomotiveDarkTokens.canvas,
      appBar: AppBar(
        backgroundColor: AutomotiveDarkTokens.surface,
        foregroundColor: AutomotiveDarkTokens.textPrimary,
        title: Text(_isAr ? 'سجل البحث والمشاهدة' : 'Search & Viewing History'),
        actions: [
          IconButton(
            tooltip: _isAr ? 'مسح السجل' : 'Clear History',
            icon: const Icon(Icons.delete_sweep_outlined,
                color: AutomotiveDarkTokens.sosAccent),
            onPressed: _confirmClear,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AutomotiveDarkTokens.amber,
          labelColor: AutomotiveDarkTokens.amber,
          unselectedLabelColor: AutomotiveDarkTokens.textSecondary,
          tabs: [
            Tab(text: _isAr ? 'عمليات البحث الأخيرة' : 'Recent Searches'),
            Tab(text: _isAr ? 'تمت مشاهدتها مؤخرًا' : 'Recently Viewed'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          searches.when(
            loading: () => const LinearProgressIndicator(
                color: AutomotiveDarkTokens.amber),
            error: (_, __) => _retry(() => ref.invalidate(automotiveSearchHistoryProvider)),
            data: (data) {
              final items = (data['items'] as List<dynamic>? ?? const []);
              if (items.isEmpty) {
                return _empty(_isAr ? 'لا يوجد سجل بحث' : 'No search history');
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (ctx, i) {
                  final row = items[i] as Map<String, dynamic>;
                  return Container(
                    decoration: BoxDecoration(
                      color: AutomotiveDarkTokens.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ListTile(
                      leading: const Icon(Icons.history,
                          color: AutomotiveDarkTokens.amber),
                      title: Text(
                        row['queryText']?.toString() ??
                            (_isAr ? 'بحث بالفلاتر' : 'Filtered Search'),
                        style: const TextStyle(
                            color: AutomotiveDarkTokens.textPrimary),
                      ),
                      subtitle: Text(
                        row['createdAt']?.toString() ?? '',
                        style: const TextStyle(
                            color: AutomotiveDarkTokens.textSecondary,
                            fontSize: 12),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.close,
                            color: AutomotiveDarkTokens.sosAccent),
                        onPressed: () async {
                          await ref
                              .read(automotiveEcosystemDatasourceProvider)
                              .deleteSearchHistoryItem(row['id'].toString());
                          ref.invalidate(automotiveSearchHistoryProvider);
                        },
                      ),
                      onTap: () => context.push('/cars/browse'),
                    ),
                  );
                },
              );
            },
          ),
          views.when(
            loading: () => const LinearProgressIndicator(
                color: AutomotiveDarkTokens.amber),
            error: (_, __) => _retry(() => ref.invalidate(automotiveViewHistoryProvider)),
            data: (data) {
              final items = (data['items'] as List<dynamic>? ?? const []);
              if (items.isEmpty) {
                return _empty(
                    _isAr ? 'لا توجد عناصر مشاهدة مؤخرًا' : 'No recently viewed items');
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (ctx, i) {
                  final row = items[i] as Map<String, dynamic>;
                  final listingId = row['listingId'].toString();
                  return Container(
                    decoration: BoxDecoration(
                      color: AutomotiveDarkTokens.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ListTile(
                      leading: const Icon(Icons.visibility_outlined,
                          color: AutomotiveDarkTokens.amber),
                      title: Text(
                        row['title']?.toString() ?? '',
                        style: const TextStyle(
                            color: AutomotiveDarkTokens.textPrimary),
                      ),
                      subtitle: Text(
                        '${row['price'] ?? ''} ${row['currency'] ?? 'EGP'}',
                        style: const TextStyle(
                            color: AutomotiveDarkTokens.amber, fontSize: 12),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.close,
                            color: AutomotiveDarkTokens.sosAccent),
                        onPressed: () async {
                          await ref
                              .read(automotiveEcosystemDatasourceProvider)
                              .deleteViewHistoryItem(listingId);
                          ref.invalidate(automotiveViewHistoryProvider);
                        },
                      ),
                      onTap: () => context.push('/listings/$listingId'),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClear() async {
    final isSearchTab = _tabController.index == 0;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AutomotiveDarkTokens.surface,
        title: Text(
          _isAr ? 'مسح السجل بالكامل' : 'Clear All History',
          style: const TextStyle(color: AutomotiveDarkTokens.textPrimary),
        ),
        content: Text(
          _isAr
              ? 'هل أنت متأكد من مسح هذا السجل؟'
              : 'Are you sure you want to clear this history?',
          style: const TextStyle(color: AutomotiveDarkTokens.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(_isAr ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: AutomotiveDarkTokens.sosAccent),
            child: Text(_isAr ? 'مسح' : 'Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final ds = ref.read(automotiveEcosystemDatasourceProvider);
      if (isSearchTab) {
        await ds.clearSearchHistory();
        ref.invalidate(automotiveSearchHistoryProvider);
      } else {
        await ds.clearViewHistory();
        ref.invalidate(automotiveViewHistoryProvider);
      }
    }
  }

  Widget _empty(String text) => Center(
        child: Text(text,
            style: const TextStyle(color: AutomotiveDarkTokens.textSecondary)),
      );

  Widget _retry(VoidCallback onRetry) => Center(
        child: ElevatedButton(
          onPressed: onRetry,
          child: Text(_isAr ? 'إعادة المحاولة' : 'Retry'),
        ),
      );
}
