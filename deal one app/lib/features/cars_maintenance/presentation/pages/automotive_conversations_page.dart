import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/automotive_ecosystem_providers.dart';
import '../theme/automotive_dark_tokens.dart';

class AutomotiveConversationsPage extends ConsumerStatefulWidget {
  const AutomotiveConversationsPage({super.key});

  @override
  ConsumerState<AutomotiveConversationsPage> createState() =>
      _AutomotiveConversationsPageState();
}

class _AutomotiveConversationsPageState
    extends ConsumerState<AutomotiveConversationsPage> {
  String _contextType = 'all';

  bool get _isAr => Localizations.localeOf(context).languageCode == 'ar';

  static const _tabs = <Map<String, String>>[
    {'id': 'all', 'ar': 'الكل', 'en': 'All'},
    {'id': 'cars', 'ar': 'السيارات', 'en': 'Cars'},
    {'id': 'spare_parts', 'ar': 'قطع الغيار', 'en': 'Spare Parts'},
    {'id': 'maintenance', 'ar': 'مراكز الصيانة', 'en': 'Maintenance'},
  ];

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(automotiveConversationsProvider(_contextType));

    return Scaffold(
      backgroundColor: AutomotiveDarkTokens.canvas,
      appBar: AppBar(
        backgroundColor: AutomotiveDarkTokens.surface,
        foregroundColor: AutomotiveDarkTokens.textPrimary,
        title: Text(_isAr ? 'محادثات السيارات والصيانة' : 'Automotive Conversations'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              scrollDirection: Axis.horizontal,
              itemCount: _tabs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final t = _tabs[i];
                final selected = _contextType == t['id'];
                return ChoiceChip(
                  label: Text(_isAr ? t['ar']! : t['en']!),
                  selected: selected,
                  selectedColor: AutomotiveDarkTokens.amber,
                  backgroundColor: AutomotiveDarkTokens.surfaceElevated,
                  labelStyle: TextStyle(
                    color: selected
                        ? Colors.black
                        : AutomotiveDarkTokens.textPrimary,
                  ),
                  onSelected: (_) => setState(() => _contextType = t['id']!),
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
                  onPressed: () => ref.invalidate(
                      automotiveConversationsProvider(_contextType)),
                  child: Text(_isAr ? 'إعادة المحاولة' : 'Retry'),
                ),
              ),
              data: (data) {
                final items = (data['items'] as List<dynamic>? ?? const []);
                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      _isAr
                          ? 'لا توجد محادثات في قسم السيارات والصيانة بعد'
                          : 'No automotive conversations yet',
                      style: const TextStyle(
                          color: AutomotiveDarkTokens.textSecondary),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final row = items[i] as Map<String, dynamic>;
                    final convId = row['conversationId'].toString();
                    final txId = row['activeTransactionId']?.toString();
                    final unread = (row['unreadCount'] as num?)?.toInt() ?? 0;

                    return Material(
                      color: AutomotiveDarkTokens.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: Colors.white12),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AutomotiveDarkTokens.surfaceElevated,
                          child: Icon(Icons.chat_bubble_outline,
                              color: AutomotiveDarkTokens.amber),
                        ),
                        title: Text(
                          row['listingTitle']?.toString() ??
                              (_isAr ? 'محادثة سيارات' : 'Automotive Chat'),
                          style: const TextStyle(
                            color: AutomotiveDarkTokens.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          row['lastMessagePreview']?.toString() ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AutomotiveDarkTokens.textSecondary),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (unread > 0)
                              CircleAvatar(
                                radius: 11,
                                backgroundColor: AutomotiveDarkTokens.amber,
                                child: Text(
                                  '$unread',
                                  style: const TextStyle(
                                      color: Colors.black, fontSize: 11),
                                ),
                              ),
                            if (txId != null && txId.isNotEmpty)
                              IconButton(
                                tooltip: _isAr ? 'المعاملة' : 'Transaction',
                                icon: const Icon(Icons.receipt_long,
                                    color: AutomotiveDarkTokens.amber),
                                onPressed: () =>
                                    context.push('/transactions/$txId'),
                              ),
                          ],
                        ),
                        onTap: () => context.push('/conversations/$convId'),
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
