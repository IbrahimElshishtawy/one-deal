import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/cars_maintenance/presentation/providers/automotive_workspace_providers.dart';
import 'package:market_space/features/cars_maintenance/presentation/providers/maintenance_center_providers.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';

class CreateMaintenanceRequestPage extends ConsumerStatefulWidget {
  final String? initialCenterId;
  final String? initialSpecialty;

  const CreateMaintenanceRequestPage({
    super.key,
    this.initialCenterId,
    this.initialSpecialty,
  });

  @override
  ConsumerState<CreateMaintenanceRequestPage> createState() =>
      _CreateMaintenanceRequestPageState();
}

class _CreateMaintenanceRequestPageState
    extends ConsumerState<CreateMaintenanceRequestPage> {
  final _formKey = GlobalKey<FormState>();
  final _makeCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _yearCtrl = TextEditingController(text: '2022');
  final _plateCtrl = TextEditingController();
  final _problemTypeCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _attachmentCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String? _selectedVehicleId;
  bool _useInlineVehicle = false;
  String _serviceMode = 'CENTER';
  bool _isVehicleDrivable = true;
  String? _selectedSpecialty;
  DateTime? _preferredDate;
  bool _submitting = false;
  late final String _idempotencyKey =
      'mnt_${DateTime.now().millisecondsSinceEpoch}_${Object().hashCode}';

  @override
  void initState() {
    super.initState();
    _selectedSpecialty = widget.initialSpecialty;
  }

  @override
  void dispose() {
    _makeCtrl.dispose();
    _modelCtrl.dispose();
    _yearCtrl.dispose();
    _plateCtrl.dispose();
    _problemTypeCtrl.dispose();
    _descriptionCtrl.dispose();
    _locationCtrl.dispose();
    _attachmentCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _preferredDate ?? now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (date != null && mounted) {
      setState(() => _preferredDate = date);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_useInlineVehicle && (_selectedVehicleId == null || _selectedVehicleId!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختر سيارة من الجراج أو أدخل بيانات سيارة جديدة')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final attachments = _attachmentCtrl.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      final payload = <String, dynamic>{
        if (!_useInlineVehicle && _selectedVehicleId != null)
          'vehicleId': _selectedVehicleId,
        if (_useInlineVehicle)
          'inlineVehicleData': {
            'make': _makeCtrl.text.trim(),
            'model': _modelCtrl.text.trim(),
            'year': int.tryParse(_yearCtrl.text.trim()) ?? 2022,
            if (_plateCtrl.text.trim().isNotEmpty)
              'plateNumber': _plateCtrl.text.trim(),
          },
        'problemType': _problemTypeCtrl.text.trim().isEmpty
            ? (_selectedSpecialty ?? 'general')
            : _problemTypeCtrl.text.trim(),
        'specialty': _selectedSpecialty ?? 'mechanics',
        'description': _descriptionCtrl.text.trim(),
        if (attachments.isNotEmpty) 'attachmentUrls': attachments,
        if (_locationCtrl.text.trim().isNotEmpty)
          'locationAddress': _locationCtrl.text.trim(),
        if (_preferredDate != null)
          'preferredDate': _preferredDate!.toUtc().toIso8601String(),
        'serviceMode': _serviceMode,
        'isVehicleDrivable': _isVehicleDrivable,
        if (_notesCtrl.text.trim().isNotEmpty)
          'additionalNotes': _notesCtrl.text.trim(),
        if (widget.initialCenterId != null)
          'assignedCenterId': widget.initialCenterId,
        'idempotencyKey': _idempotencyKey,
      };

      final res = await ref
          .read(apiClientProvider)
          .post('/automotive/maintenance/requests', data: payload);
      final raw = res.data is Map ? res.data as Map : const {};
      final data = raw['data'] is Map ? raw['data'] as Map : raw;
      final createdId = data['id']?.toString();

      if (!mounted) return;
      ref.invalidate(maintenanceHomeProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إرسال طلب الصيانة بنجاح')),
      );
      if (createdId != null && createdId.isNotEmpty) {
        context.pushReplacement(RouteNames.carsMaintenanceRequestDetailFor(createdId));
      } else {
        context.pop(true);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إرسال الطلب: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final garageAsync = ref.watch(myGarageDashboardProvider);
    final categoriesAsync = ref.watch(maintenanceCategoriesProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AutomotiveDarkTokens.canvas,
        appBar: AppBar(
          backgroundColor: AutomotiveDarkTokens.surface,
          foregroundColor: Colors.white,
          title: const Text(
            'طلب صيانة سيارة',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Vehicle Selection
                const Text(
                  'بيانات السيارة',
                  style: TextStyle(
                    color: AutomotiveDarkTokens.amber,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 8),
                garageAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (garage) {
                    final vehicles = (garage['vehicles'] as List? ?? const [])
                        .whereType<Map>()
                        .map((e) => Map<String, dynamic>.from(e))
                        .toList();
                    if (vehicles.isEmpty) {
                      if (!_useInlineVehicle) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) setState(() => _useInlineVehicle = true);
                        });
                      }
                      return const SizedBox.shrink();
                    }
                    return Column(
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: _selectedVehicleId,
                          dropdownColor: AutomotiveDarkTokens.surface,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: 'اختر من سياراتي المسجلة',
                            filled: true,
                            fillColor: AutomotiveDarkTokens.surface,
                          ),
                          items: vehicles
                              .map(
                                (v) => DropdownMenuItem<String>(
                                  value: v['id']?.toString(),
                                  child: Text(
                                    '${v['make'] ?? ''} ${v['model'] ?? ''} (${v['year'] ?? ''})',
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: _useInlineVehicle
                              ? null
                              : (val) => setState(() => _selectedVehicleId = val),
                        ),
                        SwitchListTile(
                          value: _useInlineVehicle,
                          onChanged: (v) => setState(() => _useInlineVehicle = v),
                          title: const Text(
                            'إدخال بيانات سيارة أخرى يدوياً',
                            style: TextStyle(color: Colors.white, fontSize: 14),
                          ),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ],
                    );
                  },
                ),
                if (_useInlineVehicle) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _makeCtrl,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: 'الماركة (مثال: Toyota)',
                            filled: true,
                            fillColor: AutomotiveDarkTokens.surface,
                          ),
                          validator: (v) => (_useInlineVehicle && (v == null || v.trim().isEmpty))
                              ? 'مطلوب'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _modelCtrl,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: 'الموديل (مثال: Corolla)',
                            filled: true,
                            fillColor: AutomotiveDarkTokens.surface,
                          ),
                          validator: (v) => (_useInlineVehicle && (v == null || v.trim().isEmpty))
                              ? 'مطلوب'
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _yearCtrl,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: 'سنة الصنع',
                            filled: true,
                            fillColor: AutomotiveDarkTokens.surface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _plateCtrl,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: 'رقم اللوحة (اختياري)',
                            filled: true,
                            fillColor: AutomotiveDarkTokens.surface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 18),

                // Service Type
                const Text(
                  'تفاصيل الخدمة والمشكلة',
                  style: TextStyle(
                    color: AutomotiveDarkTokens.amber,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 8),
                categoriesAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (cats) {
                    return DropdownButtonFormField<String>(
                      initialValue: _selectedSpecialty,
                      dropdownColor: AutomotiveDarkTokens.surface,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'نوع الخدمة / التصنيف',
                        filled: true,
                        fillColor: AutomotiveDarkTokens.surface,
                      ),
                      items: cats
                          .map(
                            (c) => DropdownMenuItem<String>(
                              value: c['slug']?.toString(),
                              child: Text(c['nameAr']?.toString() ?? ''),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _selectedSpecialty = v),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'اختر نوع الخدمة' : null,
                    );
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _problemTypeCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'عنوان المشكلة (مثال: صوت في الفرامل)',
                    filled: true,
                    fillColor: AutomotiveDarkTokens.surface,
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'أدخل عنوان المشكلة' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _descriptionCtrl,
                  maxLines: 3,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'وصف تفصيلي للمشكلة',
                    filled: true,
                    fillColor: AutomotiveDarkTokens.surface,
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'أدخل وصف المشكلة' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _attachmentCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'روابط صور أو فيديو للمشكلة (مفصولة بفاصلة - اختياري)',
                    filled: true,
                    fillColor: AutomotiveDarkTokens.surface,
                  ),
                ),
                const SizedBox(height: 14),

                // Service Mode
                const Text(
                  'طريقة تنفيذ الخدمة',
                  style: TextStyle(
                    color: AutomotiveDarkTokens.amber,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'CENTER',
                      label: Text('داخل المركز'),
                      icon: Icon(Icons.home_repair_service_outlined),
                    ),
                    ButtonSegment(
                      value: 'MOBILE',
                      label: Text('خدمة متنقلة'),
                      icon: Icon(Icons.local_shipping_outlined),
                    ),
                  ],
                  selected: {_serviceMode},
                  onSelectionChanged: (s) =>
                      setState(() => _serviceMode = s.first),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _locationCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'الموقع / العنوان',
                    prefixIcon: Icon(Icons.location_on_outlined),
                    filled: true,
                    fillColor: AutomotiveDarkTokens.surface,
                  ),
                ),
                const SizedBox(height: 10),
                ListTile(
                  tileColor: AutomotiveDarkTokens.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  leading: const Icon(
                    Icons.calendar_today_outlined,
                    color: AutomotiveDarkTokens.amber,
                  ),
                  title: Text(
                    _preferredDate == null
                        ? 'تحديد الموعد المناسب (اختياري)'
                        : 'الموعد: ${_preferredDate!.year}-${_preferredDate!.month.toString().padLeft(2, '0')}-${_preferredDate!.day.toString().padLeft(2, '0')}',
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: _pickDate,
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  value: _isVehicleDrivable,
                  onChanged: (v) => setState(() => _isVehicleDrivable = v),
                  title: const Text(
                    'هل السيارة قابلة للحركة؟',
                    style: TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    _isVehicleDrivable
                        ? 'يمكن قيادة السيارة إلى المركز'
                        : 'السيارة لا تتحرك — قد تحتاج ونش أو خدمة متنقلة',
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'ملاحظات إضافية (اختياري)',
                    filled: true,
                    fillColor: AutomotiveDarkTokens.surface,
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: _submitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AutomotiveDarkTokens.amber,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(
                    _submitting ? 'جاري الإرسال...' : 'إرسال طلب الصيانة',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
