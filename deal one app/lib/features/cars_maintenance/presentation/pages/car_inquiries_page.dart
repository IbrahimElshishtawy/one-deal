import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/automotive_ecosystem_providers.dart';
import '../theme/automotive_dark_tokens.dart';

class CarInquiriesPage extends ConsumerStatefulWidget {
  const CarInquiriesPage({super.key});

  @override
  ConsumerState<CarInquiriesPage> createState() => _CarInquiriesPageState();
}

class _CarInquiriesPageState extends ConsumerState<CarInquiriesPage> {
  String? _status;

  bool get _isAr => Localizations.localeOf(context).languageCode == 'ar';

  static const _statuses = <String?>[
    null,
    'NEW',
    'WAITING_RESPONSE',
    'REPLIED',
    'NEGOTIATING',
    'CONVERTED',
    'CLOSED',
    'CANCELLED',
  ];

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(automotiveInquiriesProvider(_status));

    return Scaffold(
      backgroundColor: AutomotiveDarkTokens.canvas,
      appBar: AppBar(
        backgroundColor: AutomotiveDarkTokens.surface,
        foregroundColor: AutomotiveDarkTokens.textPrimary,
        title: Text(_isAr ? 'استفسارات السيارات' : 'Car Inquiries'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              scrollDirection: Axis.horizontal,
              itemCount: _statuses.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final st = _statuses[i];
                final active = _status == st;
                return ChoiceChip(
                  label: Text(st ?? (_isAr ? 'الكل' : 'All')),
                  selected: active,
                  selectedColor: AutomotiveDarkTokens.amber,
                  backgroundColor: AutomotiveDarkTokens.surfaceElevated,
                  labelStyle: TextStyle(
                    color: active ? Colors.black : AutomotiveDarkTokens.textPrimary,
                  ),
                  onSelected: (_) => setState(() => _status = st),
                );
              },
            ),
          ),
          Expanded(
            child: asyncData.when(
              loading: () => const LinearProgressIndicator(
                  color: AutomotiveDarkTokens.amber),
              error: (_, __) => Center(
                child: ElevatedButton(
                  onPressed: () =>
                      ref.invalidate(automotiveInquiriesProvider(_status)),
                  child: Text(_isAr ? 'إعادة المحاولة' : 'Retry'),
                ),
              ),
              data: (data) {
                final items = (data['items'] as List<dynamic>? ?? const []);
                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      _isAr ? 'لا توجد استفسارات حاليًا' : 'No inquiries yet',
                      style: const TextStyle(
                          color: AutomotiveDarkTokens.textSecondary),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final inq = items[i] as Map<String, dynamic>;
                    final id = inq['id'].toString();
                    final convId = inq['conversationId']?.toString();
                    final st = inq['status']?.toString() ?? 'NEW';
                    final canConvert =
                        st != 'CONVERTED' && st != 'CANCELLED' && st != 'CLOSED';

                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AutomotiveDarkTokens.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  inq['subject']?.toString() ?? '',
                                  style: const TextStyle(
                                    color: AutomotiveDarkTokens.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              Chip(
                                label: Text(st,
                                    style: const TextStyle(fontSize: 11)),
                                backgroundColor:
                                    AutomotiveDarkTokens.surfaceElevated,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            inq['question']?.toString() ?? '',
                            style: const TextStyle(
                                color: AutomotiveDarkTokens.textSecondary),
                          ),
                          if (inq['lastReplySummary'] != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              '${_isAr ? 'آخر رد:' : 'Last reply:'} ${inq['lastReplySummary']}',
                              style: const TextStyle(
                                  color: AutomotiveDarkTokens.amber,
                                  fontSize: 12),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            children: [
                              if (convId != null && convId.isNotEmpty)
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      context.push('/conversations/$convId'),
                                  icon: const Icon(Icons.chat_outlined, size: 16),
                                  label: Text(_isAr ? 'المحادثة' : 'Chat'),
                                ),
                              if (canConvert)
                                ElevatedButton.icon(
                                  onPressed: () async {
                                    await ref
                                        .read(
                                            automotiveEcosystemDatasourceProvider)
                                        .convertInquiryToTransaction(id);
                                    ref.invalidate(
                                        automotiveInquiriesProvider(_status));
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AutomotiveDarkTokens.amber,
                                    foregroundColor: Colors.black,
                                  ),
                                  icon: const Icon(Icons.swap_horiz, size: 16),
                                  label: Text(_isAr
                                      ? 'تحويل لمعاملة'
                                      : 'Convert to Deal'),
                                ),
                              if (canConvert)
                                TextButton(
                                  onPressed: () async {
                                    await ref
                                        .read(
                                            automotiveEcosystemDatasourceProvider)
                                        .updateInquiryStatus(id,
                                            status: 'CANCELLED');
                                    ref.invalidate(
                                        automotiveInquiriesProvider(_status));
                                  },
                                  child: Text(
                                    _isAr ? 'إلغاء' : 'Cancel',
                                    style: const TextStyle(
                                        color: AutomotiveDarkTokens.sosAccent),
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
    );
  }
}
