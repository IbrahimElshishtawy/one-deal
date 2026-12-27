import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/providers/core_providers.dart';

/// Dedicated Roadside Emergency Request Screen (Phase 3A).
/// Supports winch-rescue, fuel-delivery, and battery-jumpstart with
/// idempotent backend persistence (`POST /automotive/emergency-requests`).
class EmergencyRequestPage extends ConsumerStatefulWidget {
  final String serviceSlug;
  final String? serviceLabelAr;

  const EmergencyRequestPage({
    super.key,
    required this.serviceSlug,
    this.serviceLabelAr,
  });

  @override
  ConsumerState<EmergencyRequestPage> createState() =>
      _EmergencyRequestPageState();
}

class _EmergencyRequestPageState extends ConsumerState<EmergencyRequestPage> {
  final _formKey = GlobalKey<FormState>();
  final _addressCtrl = TextEditingController();
  final _latCtrl = TextEditingController(text: '30.0444');
  final _lngCtrl = TextEditingController(text: '31.2357');
  final _vehicleBrandCtrl = TextEditingController();
  final _vehicleModelCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();
  final _problemCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  late final String _idempotencyKey;
  bool _submitting = false;
  Map<String, dynamic>? _submittedRequest;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _idempotencyKey =
        'sos_${widget.serviceSlug}_${DateTime.now().millisecondsSinceEpoch}';
    _problemCtrl.text = _defaultProblemForSlug(widget.serviceSlug);
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    _vehicleBrandCtrl.dispose();
    _vehicleModelCtrl.dispose();
    _plateCtrl.dispose();
    _problemCtrl.dispose();
    _notesCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  String _titleForSlug(String slug) {
    if (widget.serviceLabelAr != null && widget.serviceLabelAr!.isNotEmpty) {
      return widget.serviceLabelAr!;
    }
    switch (slug) {
      case 'winch-rescue':
        return 'طلب ونش إنقاذ';
      case 'fuel-delivery':
        return 'طلب توصيل بنزين';
      case 'battery-jumpstart':
        return 'طلب شحن بطارية';
      default:
        return 'طلب طوارئ الطريق';
    }
  }

  String _defaultProblemForSlug(String slug) {
    switch (slug) {
      case 'winch-rescue':
        return 'تعطل السيارة على الطريق';
      case 'fuel-delivery':
        return 'نفاد الوقود';
      case 'battery-jumpstart':
        return 'نفاد شحن البطارية';
      default:
        return '';
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final lat = double.tryParse(_latCtrl.text.trim());
    final lng = double.tryParse(_lngCtrl.text.trim());
    if (lat == null || lng == null || lat < -90 || lat > 90 || lng < -180 || lng > 180) {
      setState(() => _errorMessage = 'يرجى إدخال إحداثيات موقع صحيحة.');
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      final res = await ref.read(apiClientProvider).post(
        '/automotive/emergency-requests',
        data: {
          'serviceTypeSlug': widget.serviceSlug,
          'latitude': lat,
          'longitude': lng,
          'locationAddress': _addressCtrl.text.trim(),
          'vehicleInfo': {
            'brand': _vehicleBrandCtrl.text.trim(),
            'model': _vehicleModelCtrl.text.trim(),
            'plate': _plateCtrl.text.trim(),
          },
          'problemType': _problemCtrl.text.trim(),
          'notes': _notesCtrl.text.trim(),
          'contactPhone': _phoneCtrl.text.trim(),
          'idempotencyKey': _idempotencyKey,
        },
      );
      final raw = res.data is Map<String, dynamic>
          ? res.data as Map<String, dynamic>
          : <String, dynamic>{};
      final data = raw['data'] is Map<String, dynamic>
          ? raw['data'] as Map<String, dynamic>
          : raw;
      if (mounted) {
        setState(() {
          _submittedRequest = data;
          _submitting = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _errorMessage = 'تعذر إرسال طلب الطوارئ، يرجى المحاولة مرة أخرى.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        foregroundColor: DealOneTokens.textPrimaryOf(context),
        title: Text(
          _titleForSlug(widget.serviceSlug),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      body: _submittedRequest != null
          ? _buildConfirmation(context)
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: DealOneTokens.dangerRed.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(color: DealOneTokens.dangerRed),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: _addressCtrl,
                    decoration: const InputDecoration(
                      labelText: 'وصف الموقع الحالي / أقرب معلم',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _latCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'خط العرض (Latitude)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _lngCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'خط الطول (Longitude)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _vehicleBrandCtrl,
                          decoration: const InputDecoration(
                            labelText: 'ماركة السيارة',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _vehicleModelCtrl,
                          decoration: const InputDecoration(
                            labelText: 'الموديل',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _problemCtrl,
                    decoration: const InputDecoration(
                      labelText: 'نوع المشكلة',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'رقم التواصل',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notesCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'ملاحظات إضافية (اختياري)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _submitting ? null : _submit,
                    icon: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.emergency_share_rounded),
                    label: Text(
                      _submitting ? 'جاري إرسال الطلب...' : 'إرسال طلب الطوارئ',
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildConfirmation(BuildContext context) {
    final refCode = _submittedRequest?['reference']?.toString() ?? '-';
    final status = _submittedRequest?['status']?.toString() ?? 'PENDING';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: DealOneTokens.successGreen,
              size: 64,
            ),
            const SizedBox(height: 14),
            const Text(
              'تم تسجيل طلب الطوارئ بنجاح',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text('رقم الطلب: $refCode'),
            const SizedBox(height: 4),
            Text('الحالة الحالية: $status'),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('العودة'),
            ),
          ],
        ),
      ),
    );
  }
}
