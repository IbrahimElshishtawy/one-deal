import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/automotive_ecosystem_providers.dart';
import '../theme/automotive_dark_tokens.dart';

class WarrantyAndRepairsPage extends ConsumerStatefulWidget {
  const WarrantyAndRepairsPage({super.key});

  @override
  ConsumerState<WarrantyAndRepairsPage> createState() =>
      _WarrantyAndRepairsPageState();
}

class _WarrantyAndRepairsPageState extends ConsumerState<WarrantyAndRepairsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  bool get _isAr => Localizations.localeOf(context).languageCode == 'ar';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final warranties = ref.watch(automotiveWarrantiesProvider);
    final claims = ref.watch(automotiveWarrantyClaimsProvider);
    final repairs = ref.watch(automotiveRepairHistoryProvider);

    return Scaffold(
      backgroundColor: AutomotiveDarkTokens.canvas,
      appBar: AppBar(
        backgroundColor: AutomotiveDarkTokens.surface,
        foregroundColor: AutomotiveDarkTokens.textPrimary,
        title: Text(_isAr ? 'الضمان وسجل الإصلاحات' : 'Warranty & Repair History'),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AutomotiveDarkTokens.amber,
          labelColor: AutomotiveDarkTokens.amber,
          unselectedLabelColor: AutomotiveDarkTokens.textSecondary,
          tabs: [
            Tab(text: _isAr ? 'الضمانات' : 'Warranties'),
            Tab(text: _isAr ? 'مطالبات الضمان' : 'Claims'),
            Tab(text: _isAr ? 'سجل الإصلاحات' : 'Repair History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          warranties.when(
            loading: () => const LinearProgressIndicator(
                color: AutomotiveDarkTokens.amber),
            error: (_, __) => _retry(() => ref.invalidate(automotiveWarrantiesProvider)),
            data: (data) {
              final items = (data['items'] as List<dynamic>? ?? const []);
              if (items.isEmpty) {
                return _empty(_isAr ? 'لا توجد ضمانات مسجلة' : 'No warranties yet');
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final w = items[i] as Map<String, dynamic>;
                  final alert = w['expiryAlert']?.toString() ?? 'ACTIVE';
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AutomotiveDarkTokens.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: alert == 'EXPIRED'
                            ? AutomotiveDarkTokens.sosAccent
                            : alert == 'EXPIRING_SOON'
                                ? AutomotiveDarkTokens.amber
                                : Colors.white12,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                w['title']?.toString() ?? '',
                                style: const TextStyle(
                                  color: AutomotiveDarkTokens.textPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Chip(
                              label: Text(alert,
                                  style: const TextStyle(fontSize: 10)),
                              backgroundColor:
                                  AutomotiveDarkTokens.surfaceElevated,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${w['providerName'] ?? ''} • ${w['warrantyType'] ?? ''}',
                          style: const TextStyle(
                              color: AutomotiveDarkTokens.amber, fontSize: 12),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          w['coverageScope']?.toString() ?? '',
                          style: const TextStyle(
                              color: AutomotiveDarkTokens.textSecondary),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
          claims.when(
            loading: () => const LinearProgressIndicator(
                color: AutomotiveDarkTokens.amber),
            error: (_, __) => _retry(() => ref.invalidate(automotiveWarrantyClaimsProvider)),
            data: (data) {
              final items = (data['items'] as List<dynamic>? ?? const []);
              if (items.isEmpty) {
                return _empty(_isAr ? 'لا توجد مطالبات ضمان' : 'No warranty claims');
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final c = items[i] as Map<String, dynamic>;
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AutomotiveDarkTokens.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        c['issueSummary']?.toString() ?? '',
                        style: const TextStyle(
                            color: AutomotiveDarkTokens.textPrimary,
                            fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${c['claimNumber'] ?? ''} • ${c['status'] ?? ''}',
                        style: const TextStyle(
                            color: AutomotiveDarkTokens.amber, fontSize: 12),
                      ),
                    ),
                  );
                },
              );
            },
          ),
          repairs.when(
            loading: () => const LinearProgressIndicator(
                color: AutomotiveDarkTokens.amber),
            error: (_, __) => _retry(() => ref.invalidate(automotiveRepairHistoryProvider)),
            data: (data) {
              final items = (data['items'] as List<dynamic>? ?? const []);
              if (items.isEmpty) {
                return _empty(_isAr ? 'لا توجد إصلاحات مسجلة' : 'No repair history');
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final r = items[i] as Map<String, dynamic>;
                  final covered = r['isWarrantyCovered'] == true;
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AutomotiveDarkTokens.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        covered ? Icons.verified_user : Icons.build_circle,
                        color: covered
                            ? Colors.greenAccent
                            : AutomotiveDarkTokens.amber,
                      ),
                      title: Text(
                        r['title']?.toString() ?? '',
                        style: const TextStyle(
                            color: AutomotiveDarkTokens.textPrimary,
                            fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        covered
                            ? (_isAr ? 'مغطى بالضمان' : 'Warranty Covered')
                            : '${r['costAmount'] ?? 0} ${r['currency'] ?? 'EGP'}',
                        style: const TextStyle(
                            color: AutomotiveDarkTokens.textSecondary),
                      ),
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
