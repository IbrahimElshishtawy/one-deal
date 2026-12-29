import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/automotive_ecosystem_providers.dart';
import '../theme/automotive_dark_tokens.dart';

class MaintenanceInvoicesPage extends ConsumerStatefulWidget {
  const MaintenanceInvoicesPage({super.key});

  @override
  ConsumerState<MaintenanceInvoicesPage> createState() =>
      _MaintenanceInvoicesPageState();
}

class _MaintenanceInvoicesPageState
    extends ConsumerState<MaintenanceInvoicesPage> {
  String? _status;

  bool get _isAr => Localizations.localeOf(context).languageCode == 'ar';

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(automotiveInvoicesProvider(_status));

    return Scaffold(
      backgroundColor: AutomotiveDarkTokens.canvas,
      appBar: AppBar(
        backgroundColor: AutomotiveDarkTokens.surface,
        foregroundColor: AutomotiveDarkTokens.textPrimary,
        title: Text(_isAr ? 'فواتير الصيانة' : 'Maintenance Invoices'),
      ),
      body: asyncData.when(
        loading: () =>
            const LinearProgressIndicator(color: AutomotiveDarkTokens.amber),
        error: (_, __) => Center(
          child: ElevatedButton(
            onPressed: () =>
                ref.invalidate(automotiveInvoicesProvider(_status)),
            child: Text(_isAr ? 'إعادة المحاولة' : 'Retry'),
          ),
        ),
        data: (data) {
          final items = (data['items'] as List<dynamic>? ?? const []);
          if (items.isEmpty) {
            return Center(
              child: Text(
                _isAr ? 'لا توجد فواتير صيانة بعد' : 'No maintenance invoices yet',
                style:
                    const TextStyle(color: AutomotiveDarkTokens.textSecondary),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final inv = items[i] as Map<String, dynamic>;
              final pdfUrl = inv['pdfUrl']?.toString();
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
                            inv['invoiceNumber']?.toString() ?? '',
                            style: const TextStyle(
                              color: AutomotiveDarkTokens.textPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Chip(
                          label: Text(inv['status']?.toString() ?? 'ISSUED',
                              style: const TextStyle(fontSize: 10)),
                          backgroundColor: AutomotiveDarkTokens.surfaceElevated,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${_isAr ? 'الإجمالي:' : 'Total:'} ${inv['totalAmount']} ${inv['currency'] ?? 'EGP'}',
                      style: const TextStyle(
                        color: AutomotiveDarkTokens.amber,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    if (pdfUrl != null && pdfUrl.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final uri = Uri.tryParse(pdfUrl);
                          if (uri != null) {
                            await launchUrl(uri,
                                mode: LaunchMode.externalApplication);
                          }
                        },
                        icon: const Icon(Icons.picture_as_pdf, size: 16),
                        label: Text(_isAr ? 'تنزيل الفاتورة' : 'Download PDF'),
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
