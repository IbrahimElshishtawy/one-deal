import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/automotive_ecosystem_providers.dart';
import '../theme/automotive_dark_tokens.dart';

class VehicleDocumentsVaultPage extends ConsumerStatefulWidget {
  const VehicleDocumentsVaultPage({super.key});

  @override
  ConsumerState<VehicleDocumentsVaultPage> createState() =>
      _VehicleDocumentsVaultPageState();
}

class _VehicleDocumentsVaultPageState
    extends ConsumerState<VehicleDocumentsVaultPage> {
  String? _docType;

  bool get _isAr => Localizations.localeOf(context).languageCode == 'ar';

  static const _types = <String?>[
    null,
    'LICENSE',
    'OWNERSHIP',
    'INSURANCE',
    'INSPECTION_REPORT',
    'REPAIR_INVOICE',
    'WARRANTY',
    'OTHER',
  ];

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(automotiveVaultDocumentsProvider(_docType));

    return Scaffold(
      backgroundColor: AutomotiveDarkTokens.canvas,
      appBar: AppBar(
        backgroundColor: AutomotiveDarkTokens.surface,
        foregroundColor: AutomotiveDarkTokens.textPrimary,
        title: Text(_isAr ? 'خزنة مستندات السيارات' : 'Vehicle Documents Vault'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              scrollDirection: Axis.horizontal,
              itemCount: _types.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final t = _types[i];
                final active = _docType == t;
                return ChoiceChip(
                  label: Text(t ?? (_isAr ? 'الكل' : 'All')),
                  selected: active,
                  selectedColor: AutomotiveDarkTokens.amber,
                  backgroundColor: AutomotiveDarkTokens.surfaceElevated,
                  labelStyle: TextStyle(
                    color: active ? Colors.black : AutomotiveDarkTokens.textPrimary,
                  ),
                  onSelected: (_) => setState(() => _docType = t),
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
                      ref.invalidate(automotiveVaultDocumentsProvider(_docType)),
                  child: Text(_isAr ? 'إعادة المحاولة' : 'Retry'),
                ),
              ),
              data: (data) {
                final items = (data['items'] as List<dynamic>? ?? const []);
                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      _isAr
                          ? 'لا توجد مستندات محفوظة في الخزنة بعد'
                          : 'No documents in vault yet',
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
                    final doc = items[i] as Map<String, dynamic>;
                    final id = doc['id'].toString();
                    final alert = doc['expiryAlert']?.toString() ?? 'NONE';
                    final isShareable = doc['isShareable'] == true;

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
                              const Icon(Icons.lock_outline,
                                  color: AutomotiveDarkTokens.amber, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  doc['title']?.toString() ?? '',
                                  style: const TextStyle(
                                    color: AutomotiveDarkTokens.textPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              if (alert != 'NONE')
                                Chip(
                                  label: Text(alert,
                                      style: const TextStyle(fontSize: 10)),
                                  backgroundColor: alert == 'EXPIRED'
                                      ? AutomotiveDarkTokens.sosAccent
                                          .withValues(alpha: 0.2)
                                      : AutomotiveDarkTokens.amber
                                          .withValues(alpha: 0.2),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${doc['documentType'] ?? ''} • ${doc['expiresAt'] ?? ''}',
                            style: const TextStyle(
                                color: AutomotiveDarkTokens.textSecondary,
                                fontSize: 12),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              ElevatedButton.icon(
                                onPressed: () async {
                                  final signed = await ref
                                      .read(
                                          automotiveEcosystemDatasourceProvider)
                                      .issueSignedDocumentUrl(id);
                                  final url = signed['signedUrl']?.toString();
                                  if (url != null) {
                                    final uri = Uri.tryParse(url);
                                    if (uri != null) {
                                      await launchUrl(uri,
                                          mode: LaunchMode.externalApplication);
                                    }
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AutomotiveDarkTokens.amber,
                                  foregroundColor: Colors.black,
                                ),
                                icon: const Icon(Icons.download_outlined,
                                    size: 16),
                                label: Text(_isAr ? 'فتح آمن' : 'Secure Open'),
                              ),
                              const Spacer(),
                              Text(
                                _isAr ? 'قابل للمشاركة' : 'Shareable',
                                style: const TextStyle(
                                    color: AutomotiveDarkTokens.textSecondary,
                                    fontSize: 12),
                              ),
                              Switch(
                                value: isShareable,
                                activeThumbColor: AutomotiveDarkTokens.amber,
                                onChanged: (val) async {
                                  await ref
                                      .read(
                                          automotiveEcosystemDatasourceProvider)
                                      .toggleDocumentShareable(id, val);
                                  ref.invalidate(
                                      automotiveVaultDocumentsProvider(_docType));
                                },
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
