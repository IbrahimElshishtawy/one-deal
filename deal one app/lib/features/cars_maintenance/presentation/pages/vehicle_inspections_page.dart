import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/automotive_ecosystem_providers.dart';
import '../theme/automotive_dark_tokens.dart';

class VehicleInspectionsPage extends ConsumerStatefulWidget {
  const VehicleInspectionsPage({super.key});

  @override
  ConsumerState<VehicleInspectionsPage> createState() =>
      _VehicleInspectionsPageState();
}

class _VehicleInspectionsPageState
    extends ConsumerState<VehicleInspectionsPage> {
  String? _status;

  bool get _isAr => Localizations.localeOf(context).languageCode == 'ar';

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(automotiveInspectionsProvider(_status));

    return Scaffold(
      backgroundColor: AutomotiveDarkTokens.canvas,
      appBar: AppBar(
        backgroundColor: AutomotiveDarkTokens.surface,
        foregroundColor: AutomotiveDarkTokens.textPrimary,
        title: Text(_isAr ? 'تقارير الفحص الفني' : 'Vehicle Inspection Reports'),
      ),
      body: asyncData.when(
        loading: () =>
            const LinearProgressIndicator(color: AutomotiveDarkTokens.amber),
        error: (_, __) => Center(
          child: ElevatedButton(
            onPressed: () =>
                ref.invalidate(automotiveInspectionsProvider(_status)),
            child: Text(_isAr ? 'إعادة المحاولة' : 'Retry'),
          ),
        ),
        data: (data) {
          final items = (data['items'] as List<dynamic>? ?? const []);
          if (items.isEmpty) {
            return Center(
              child: Text(
                _isAr
                    ? 'لا توجد طلبات أو تقارير فحص بعد'
                    : 'No inspection requests or reports yet',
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
              final req = items[i] as Map<String, dynamic>;
              final report = req['report'] as Map<String, dynamic>?;
              final status = req['status']?.toString() ?? 'PENDING';
              final pdfUrl = report?['pdfUrl']?.toString();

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
                            req['centerName']?.toString() ??
                                req['reference']?.toString() ??
                                '',
                            style: const TextStyle(
                              color: AutomotiveDarkTokens.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        Chip(
                          label: Text(status, style: const TextStyle(fontSize: 11)),
                          backgroundColor: AutomotiveDarkTokens.surfaceElevated,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${_isAr ? 'نوع الفحص:' : 'Type:'} ${req['inspectionType'] ?? 'COMPREHENSIVE'}',
                      style: const TextStyle(
                          color: AutomotiveDarkTokens.textSecondary),
                    ),
                    if (report != null) ...[
                      const Divider(color: Colors.white12, height: 20),
                      if (report['overallScore'] != null)
                        Text(
                          '${_isAr ? 'التقييم العام:' : 'Overall Score:'} ${report['overallScore']}/100',
                          style: const TextStyle(
                            color: AutomotiveDarkTokens.amber,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      if (report['overallSummary'] != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            report['overallSummary'].toString(),
                            style: const TextStyle(
                                color: AutomotiveDarkTokens.textPrimary),
                          ),
                        ),
                      if (report['estimatedRepairCost'] != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${_isAr ? 'تكلفة الإصلاح التقديرية:' : 'Est. Repair Cost:'} ${report['estimatedRepairCost']} ${report['currency'] ?? 'EGP'}',
                            style: const TextStyle(
                                color: AutomotiveDarkTokens.textSecondary),
                          ),
                        ),
                      if (pdfUrl != null && pdfUrl.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        ElevatedButton.icon(
                          onPressed: () async {
                            final uri = Uri.tryParse(pdfUrl);
                            if (uri != null) {
                              await launchUrl(uri,
                                  mode: LaunchMode.externalApplication);
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AutomotiveDarkTokens.amber,
                            foregroundColor: Colors.black,
                          ),
                          icon: const Icon(Icons.picture_as_pdf, size: 16),
                          label: Text(_isAr ? 'تحميل تقرير PDF' : 'Download PDF'),
                        ),
                      ],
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
