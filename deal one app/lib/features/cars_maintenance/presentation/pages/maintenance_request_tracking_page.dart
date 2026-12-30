import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/cars_maintenance/presentation/providers/maintenance_center_providers.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';

class MaintenanceRequestTrackingPage extends ConsumerWidget {
  final String requestId;

  const MaintenanceRequestTrackingPage({
    super.key,
    required this.requestId,
  });

  static const Map<String, String> _stageLabelsAr = {
    'DRAFT': 'مسودة',
    'SUBMITTED': 'تم الإرسال',
    'RECEIVED': 'تم الاستلام',
    'UNDER_REVIEW': 'قيد المراجعة',
    'INSPECTION_REQUIRED': 'يتطلب فحص',
    'INSPECTION_SCHEDULED': 'تم تحديد موعد الفحص',
    'INSPECTION_IN_PROGRESS': 'جاري الفحص',
    'ESTIMATE_PREPARED': 'تم إعداد عرض السعر',
    'AWAITING_CUSTOMER_APPROVAL': 'بانتظار موافقة العميل',
    'APPROVED': 'تمت الموافقة',
    'APPOINTMENT_CONFIRMED': 'تم تأكيد الموعد',
    'VEHICLE_RECEIVED': 'تم استلام السيارة',
    'IN_SERVICE': 'قيد الصيانة',
    'WAITING_FOR_PARTS': 'بانتظار قطع الغيار',
    'QUALITY_INSPECTION': 'فحص الجودة النهائي',
    'READY_FOR_DELIVERY': 'جاهزة للتسليم',
    'DELIVERED': 'تم التسليم',
    'COMPLETED': 'مكتمل',
    'CANCELLED': 'ملغي',
    'REJECTED': 'مرفوض',
    'DISPUTED': 'قيد النزاع',
  };

  Future<void> _callHotline(String hotline) async {
    final uri = Uri(scheme: 'tel', path: hotline);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _payInvoice(
    BuildContext context,
    WidgetRef ref,
    String invoiceId,
  ) async {
    try {
      final res = await ref.read(apiClientProvider).post(
        '/automotive/maintenance/invoices/$invoiceId/pay',
        data: {
          'provider': 'PAYMOB',
          'idempotencyKey': 'mnt_inv_$invoiceId',
          'methods': ['CARD', 'WALLET'],
        },
      );
      final raw = res.data;
      final payload = raw is Map<String, dynamic> && raw['data'] is Map
          ? Map<String, dynamic>.from(raw['data'] as Map)
          : (raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{});
      final checkoutUrl = payload['checkoutUrl']?.toString().trim() ?? '';
      final uri = Uri.tryParse(checkoutUrl);
      if (uri == null ||
          (!uri.isScheme('https') && !uri.isScheme('http'))) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('رابط الدفع غير متاح حالياً')),
          );
        }
        return;
      }

      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر فتح صفحة الدفع')),
        );
      }
      ref.invalidate(maintenanceRequestTimelineProvider(requestId));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر بدء عملية الدفع، حاول مرة أخرى')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timelineAsync = ref.watch(maintenanceRequestTimelineProvider(requestId));
    final settingsAsync = ref.watch(maintenanceSettingsProvider);
    final hotline =
        settingsAsync.valueOrNull?['maintenanceHotline']?.toString() ?? '';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AutomotiveDarkTokens.canvas,
        appBar: AppBar(
          backgroundColor: AutomotiveDarkTokens.surface,
          foregroundColor: Colors.white,
          title: const Text(
            'متابعة طلب الصيانة',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          actions: [
            if (hotline.isNotEmpty)
              IconButton(
                tooltip: 'اتصال بالصيانة ($hotline)',
                icon: const Icon(Icons.phone_in_talk_rounded,
                    color: AutomotiveDarkTokens.amber),
                onPressed: () => _callHotline(hotline),
              ),
          ],
        ),
        body: SafeArea(
          child: timelineAsync.when(
            loading: () => ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: 4,
              itemBuilder: (_, _) => Container(
                height: 76,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AutomotiveDarkTokens.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            error: (err, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'تعذر تحميل تفاصيل الطلب',
                    style: TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => ref.invalidate(
                      maintenanceRequestTimelineProvider(requestId),
                    ),
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            ),
            data: (payload) {
              final req = (payload['request'] as Map?)?.cast<String, dynamic>() ??
                  const <String, dynamic>{};
              final vehicle = (req['vehicle'] as Map?)?.cast<String, dynamic>() ??
                  const <String, dynamic>{};
              final logs = (req['workflowLogs'] as List? ?? const [])
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();
              final quotations = (req['quotations'] as List? ?? const [])
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();
              final workOrders = (req['workOrders'] as List? ?? const [])
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();
              final invoices = (payload['invoices'] as List? ?? const [])
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();
              final warranties = (payload['warranties'] as List? ?? const [])
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();

              final stage = req['workflowStage']?.toString() ?? 'SUBMITTED';
              final stageLabel = _stageLabelsAr[stage] ?? stage;

              return RefreshIndicator(
                onRefresh: () async => ref.invalidate(
                  maintenanceRequestTimelineProvider(requestId),
                ),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Summary Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AutomotiveDarkTokens.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AutomotiveDarkTokens.amber.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  req['problemType']?.toString() ?? 'طلب صيانة',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              Chip(
                                label: Text(stageLabel),
                                backgroundColor: AutomotiveDarkTokens.amber
                                    .withValues(alpha: 0.2),
                                labelStyle: const TextStyle(
                                  color: AutomotiveDarkTokens.amber,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'المرجع: ${req['reference'] ?? '-'} • ${vehicle['make'] ?? ''} ${vehicle['model'] ?? ''} (${vehicle['year'] ?? ''})',
                            style: const TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            req['description']?.toString() ?? '',
                            style: const TextStyle(color: Colors.white60, fontSize: 13),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => context.push('/cars/conversations'),
                                icon: const Icon(Icons.chat_bubble_outline, size: 18),
                                label: const Text('محادثة المركز'),
                              ),
                              const SizedBox(width: 8),
                              if (hotline.isNotEmpty)
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AutomotiveDarkTokens.amber,
                                    foregroundColor: Colors.black,
                                  ),
                                  onPressed: () => _callHotline(hotline),
                                  icon: const Icon(Icons.call, size: 18),
                                  label: Text('اتصال $hotline'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Quotations
                    if (quotations.isNotEmpty) ...[
                      const Text(
                        'عروض الأسعار',
                        style: TextStyle(
                          color: AutomotiveDarkTokens.amber,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final q in quotations)
                        Card(
                          color: AutomotiveDarkTokens.surface,
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'عرض رقم ${q['quotationNumber'] ?? ''} — ${q['totalAmount'] ?? 0} ${q['currency'] ?? 'EGP'}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  q['workDescription']?.toString() ?? '',
                                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                                ),
                                if (q['status'] == 'SENT' ||
                                    q['status'] == 'COUNTER_OFFERED') ...[
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      FilledButton(
                                        onPressed: () async {
                                          await ref.read(apiClientProvider).post(
                                              '/automotive/quotations/${q['id']}/accept');
                                          ref.invalidate(
                                            maintenanceRequestTimelineProvider(requestId),
                                          );
                                        },
                                        child: const Text('موافقة'),
                                      ),
                                      const SizedBox(width: 8),
                                      OutlinedButton(
                                        onPressed: () async {
                                          await ref.read(apiClientProvider).post(
                                            '/automotive/quotations/${q['id']}/reject',
                                            data: {'reason': 'رفض من العميل'},
                                          );
                                          ref.invalidate(
                                            maintenanceRequestTimelineProvider(requestId),
                                          );
                                        },
                                        child: const Text('رفض'),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 14),
                    ],

                    // Work Orders
                    if (workOrders.isNotEmpty) ...[
                      const Text(
                        'أوامر العمل والتنفيذ',
                        style: TextStyle(
                          color: AutomotiveDarkTokens.amber,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final wo in workOrders)
                        Card(
                          color: AutomotiveDarkTokens.surface,
                          child: ListTile(
                            leading: const Icon(
                              Icons.build_circle_outlined,
                              color: AutomotiveDarkTokens.amber,
                            ),
                            title: Text(
                              'أمر عمل ${wo['workOrderNumber'] ?? ''}',
                              style: const TextStyle(color: Colors.white),
                            ),
                            subtitle: Text(
                              'الحالة: ${wo['status'] ?? ''} • المبلغ المعتمد: ${wo['authorizedAmount'] ?? 0}',
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ),
                        ),
                      const SizedBox(height: 14),
                    ],

                    // Invoices & Warranties
                    if (invoices.isNotEmpty || warranties.isNotEmpty) ...[
                      const Text(
                        'الفواتير والضمان',
                        style: TextStyle(
                          color: AutomotiveDarkTokens.amber,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final inv in invoices)
                        Builder(
                          builder: (context) {
                            final invId = inv['id']?.toString() ?? '';
                            final invStatus =
                                inv['status']?.toString().toUpperCase() ?? '';
                            final canPay = invId.isNotEmpty &&
                                invStatus != 'PAID' &&
                                invStatus != 'REFUNDED' &&
                                invStatus != 'VOID';
                            return Card(
                              color: AutomotiveDarkTokens.surface,
                              child: ListTile(
                                leading: const Icon(
                                  Icons.receipt_long_outlined,
                                  color: Colors.white70,
                                ),
                                title: Text(
                                  'فاتورة ${inv['invoiceNumber'] ?? ''}',
                                  style: const TextStyle(color: Colors.white),
                                ),
                                subtitle: Text(
                                  'الإجمالي: ${inv['totalAmount'] ?? 0} ${inv['currency'] ?? 'EGP'} • $invStatus',
                                  style: const TextStyle(color: Colors.white70),
                                ),
                                trailing: canPay
                                    ? FilledButton.tonal(
                                        onPressed: () =>
                                            _payInvoice(context, ref, invId),
                                        child: const Text('دفع الفاتورة'),
                                      )
                                    : null,
                              ),
                            );
                          },
                        ),
                      for (final w in warranties)
                        Card(
                          color: AutomotiveDarkTokens.surface,
                          child: ListTile(
                            leading: const Icon(Icons.verified_user_outlined,
                                color: Colors.greenAccent),
                            title: Text(
                              w['title']?.toString() ?? 'ضمان الصيانة',
                              style: const TextStyle(color: Colors.white),
                            ),
                            subtitle: Text(
                              w['coverageScope']?.toString() ?? '',
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ),
                        ),
                      const SizedBox(height: 14),
                    ],

                    // Workflow Audit Timeline
                    const Text(
                      'سجل مراحل الطلب',
                      style: TextStyle(
                        color: AutomotiveDarkTokens.amber,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (logs.isEmpty)
                      const Text(
                        'لا توجد تحديثات مسجلة بعد',
                        style: TextStyle(color: Colors.white60),
                      )
                    else
                      for (final log in logs)
                        ListTile(
                          dense: true,
                          leading: const Icon(
                            Icons.check_circle_outline,
                            color: AutomotiveDarkTokens.amber,
                            size: 20,
                          ),
                          title: Text(
                            _stageLabelsAr[log['toStage']] ??
                                log['toStage']?.toString() ??
                                '',
                            style: const TextStyle(color: Colors.white),
                          ),
                          subtitle: Text(
                            log['reason']?.toString() ?? '',
                            style: const TextStyle(color: Colors.white60, fontSize: 12),
                          ),
                        ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
