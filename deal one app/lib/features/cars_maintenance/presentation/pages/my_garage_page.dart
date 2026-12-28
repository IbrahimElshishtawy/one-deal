import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/cars_maintenance/presentation/providers/automotive_workspace_providers.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';

/// My Garage Dashboard ("ملف سياراتي") — Premium Dark RTL.
/// Displays user's personal vehicles, service alerts, odometer, warranty status,
/// and actions to add a new vehicle or inspect a vehicle's profile & history.
class MyGaragePage extends ConsumerWidget {
  const MyGaragePage({super.key});

  Future<void> _showAddVehicleSheet(BuildContext context, WidgetRef ref) async {
    final makeCtrl = TextEditingController();
    final modelCtrl = TextEditingController();
    final yearCtrl = TextEditingController(text: '${DateTime.now().year}');
    final odometerCtrl = TextEditingController(text: '0');
    final plateCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AutomotiveDarkTokens.surface,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'إضافة سيارة جديدة إلى جراجي',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: makeCtrl,
                decoration: const InputDecoration(labelText: 'الشركة المصنعة (مثال: Toyota)'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: modelCtrl,
                decoration: const InputDecoration(labelText: 'الموديل (مثال: Corolla)'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: yearCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'سنة الصنع'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: odometerCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'قراءة العداد (كم)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: plateCtrl,
                decoration: const InputDecoration(labelText: 'رقم اللوحة (اختياري)'),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () async {
                  if (makeCtrl.text.trim().isEmpty || modelCtrl.text.trim().isEmpty) {
                    return;
                  }
                  final ds = ref.read(automotiveGarageMaintenanceDataSourceProvider);
                  await ds.createVehicle({
                    'make': makeCtrl.text.trim(),
                    'model': modelCtrl.text.trim(),
                    'year': int.tryParse(yearCtrl.text.trim()) ?? DateTime.now().year,
                    'odometerKm': int.tryParse(odometerCtrl.text.trim()) ?? 0,
                    if (plateCtrl.text.trim().isNotEmpty)
                      'plateNumber': plateCtrl.text.trim(),
                  });
                  ref.invalidate(myGarageDashboardProvider);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('حفظ السيارة'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncGarage = ref.watch(myGarageDashboardProvider);

    return Scaffold(
      backgroundColor: AutomotiveDarkTokens.canvas,
      appBar: AppBar(
        title: const Text('ملف سياراتي (My Garage)'),
        backgroundColor: AutomotiveDarkTokens.surface,
        actions: [
          IconButton(
            tooltip: 'إضافة سيارة',
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: () => _showAddVehicleSheet(context, ref),
          ),
        ],
      ),
      body: asyncGarage.when(
        loading: () => ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: 3,
          itemBuilder: (_, _) => Container(
            height: 120,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        error: (err, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.amber, size: 42),
              const SizedBox(height: 10),
              const Text('تعذر تحميل سياراتك', style: TextStyle(color: Colors.white)),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref.invalidate(myGarageDashboardProvider),
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
        data: (data) {
          final vehicles = (data['vehicles'] as List? ?? const []).cast<Map>();
          final alerts = (data['alerts'] as List? ?? const []).cast<Map>();

          if (vehicles.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.garage_outlined,
                      size: 64,
                      color: AutomotiveDarkTokens.amber,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'لا توجد سيارات مسجلة في جراجك بعد',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'أضف سيارتك لمتابعة الصيانة الدورية والمستندات وتاريخ السيارة وطلب عروض الأسعار.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: () => _showAddVehicleSheet(context, ref),
                      icon: const Icon(Icons.add),
                      label: const Text('إضافة أول سيارة'),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(myGarageDashboardProvider),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (alerts.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.amber.withValues(alpha: 0.45)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'تنبيهات مهمة',
                          style: TextStyle(
                            color: Colors.amber,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        for (final alert in alerts)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '• ${alert['messageAr'] ?? ''}',
                              style: const TextStyle(color: Colors.white, fontSize: 13),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                for (final v in vehicles)
                  Card(
                    color: AutomotiveDarkTokens.surface,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: Colors.white12),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(14),
                      leading: const CircleAvatar(
                        backgroundColor: AutomotiveDarkTokens.surfaceElevated,
                        child: Icon(
                          Icons.directions_car_rounded,
                          color: AutomotiveDarkTokens.amber,
                        ),
                      ),
                      title: Text(
                        '${v['make']} ${v['model']} (${v['year']})',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            'العداد: ${v['odometerKm'] ?? 0} كم'
                            '${v['warrantyStatus'] != null ? ' • الضمان: ${v['warrantyStatus']}' : ''}',
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                          if (v['lastHistoryRecord'] is Map)
                            Text(
                              'آخر سجل: ${(v['lastHistoryRecord'] as Map)['title'] ?? ''}',
                              style: const TextStyle(
                                color: AutomotiveDarkTokens.amber,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_left_rounded, color: Colors.white54),
                      onTap: () => context.push('/cars/garage/${v['id']}'),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
