import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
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
  bool _locating = false;
  bool _requiresLogin = false;
  List<Map<String, dynamic>> _garageVehicles = const [];
  Map<String, dynamic>? _submittedRequest;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _idempotencyKey =
        'sos_${widget.serviceSlug}_${DateTime.now().millisecondsSinceEpoch}';
    _problemCtrl.text = _defaultProblemForSlug(widget.serviceSlug);
    _prefillQuickData();
  }

  Future<void> _prefillQuickData() async {
    try {
      final api = ref.read(apiClientProvider);
      final results = await Future.wait([
        api.get('/automotive/garage/vehicles', queryParameters: {'includeArchived': false}),
        api.get('/users/me'),
      ]);
      final garageRaw = results[0].data;
      final garageData = garageRaw is Map<String, dynamic> && garageRaw['data'] is Map<String, dynamic>
          ? garageRaw['data'] as Map<String, dynamic>
          : (garageRaw is Map<String, dynamic> ? garageRaw : const <String, dynamic>{});
      final vehicles = (garageData['vehicles'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

      final userRaw = results[1].data;
      final userData = userRaw is Map<String, dynamic> && userRaw['data'] is Map<String, dynamic>
          ? userRaw['data'] as Map<String, dynamic>
          : (userRaw is Map<String, dynamic> ? userRaw : const <String, dynamic>{});
      final phone = (userData['phone'] ?? '').toString();

      if (!mounted) return;
      setState(() {
        _garageVehicles = vehicles;
        if (_phoneCtrl.text.trim().isEmpty && phone.isNotEmpty) {
          _phoneCtrl.text = phone;
        }
        if (vehicles.length == 1 && _vehicleBrandCtrl.text.trim().isEmpty) {
          _applyGarageVehicle(vehicles.first);
        }
      });
    } catch (_) {
      // Non-blocking quick autofill
    }
  }

  void _applyGarageVehicle(Map<String, dynamic> v) {
    _vehicleBrandCtrl.text = (v['make'] ?? '').toString();
    _vehicleModelCtrl.text = (v['model'] ?? '').toString();
    _plateCtrl.text = (v['plateNumber'] ?? '').toString();
    setState(() {});
  }

  Future<void> _detectCurrentLocation() async {
    setState(() {
      _locating = true;
      _errorMessage = null;
    });
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _locating = false;
            _errorMessage = 'يرجى السماح بصلاحية الموقع لتحديد موقعك تلقائيًا.';
          });
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (!mounted) return;
      setState(() {
        _latCtrl.text = pos.latitude.toStringAsFixed(6);
        _lngCtrl.text = pos.longitude.toStringAsFixed(6);
        if (_addressCtrl.text.trim().isEmpty) {
          _addressCtrl.text =
              'موقعي الحالي (${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)})';
        }
        _locating = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _locating = false;
          _errorMessage = 'تعذر تحديد الموقع تلقائيًا، يمكنك كتابة أقرب معلم يدويًا.';
        });
      }
    }
  }

  List<String> _quickProblemsForSlug(String slug) {
    switch (slug) {
      case 'fuel-delivery':
        return const ['نفاد بنزين 92', 'نفاد بنزين 95', 'نفاد سولار'];
      case 'battery-jumpstart':
        return const ['البطارية لا تدور', 'نسيت الأنوار مفتوحة', 'شحن فوري للبطارية'];
      default:
        return const ['عطل مفاجئ على الطريق', 'حادث سير', 'إطار تالف', 'سخونة المحرك'];
    }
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
      _requiresLogin = false;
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
      String msg = 'تعذر إرسال طلب الطوارئ، يرجى المحاولة مرة أخرى.';
      bool needsLogin = false;
      if (e is DioException) {
        final code = e.response?.statusCode;
        if (code == 401) {
          msg = 'انتهت جلسة تسجيل الدخول، يرجى تسجيل الدخول مرة أخرى لإرسال الطلب.';
          needsLogin = true;
        } else if (code == 400 || code == 422) {
          msg = 'يرجى التأكد من صحة البيانات المدخلة (الموقع ورقم التواصل) والمحاولة مرة أخرى.';
        } else if (code == 404) {
          msg = 'خدمة الطوارئ غير متاحة حاليًا، يرجى المحاولة لاحقًا.';
        } else if (code == 429) {
          msg = 'تم إرسال عدة طلبات في وقت قصير، يرجى الانتظار قليلًا ثم المحاولة.';
        } else if (code != null && code >= 500) {
          msg = 'حدث خطأ مؤقت في الخادم، يرجى المحاولة مرة أخرى بعد قليل.';
        } else if (e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.connectionError) {
          msg = 'تعذر الاتصال بالإنترنت، يرجى التحقق من الشبكة والمحاولة مرة أخرى.';
        }
      }
      if (mounted) {
        setState(() {
          _submitting = false;
          _errorMessage = msg;
          _requiresLogin = needsLogin;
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _errorMessage!,
                            style: const TextStyle(color: DealOneTokens.dangerRed),
                          ),
                          if (_requiresLogin) ...[
                            const SizedBox(height: 8),
                            FilledButton.tonal(
                              onPressed: () => context.push('/login'),
                              child: const Text('تسجيل الدخول الآن'),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  // 1-Tap GPS Location Detection
                  FilledButton.icon(
                    onPressed: _locating ? null : _detectCurrentLocation,
                    icon: Icon(_locating ? Icons.gps_not_fixed : Icons.my_location),
                    label: Text(
                      _locating ? 'جاري تحديد موقعك...' : 'تحديد موقعي تلقائيًا بـ GPS (ضغطة واحدة)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  // 1-Tap Pick from My Garage
                  if (_garageVehicles.isNotEmpty) ...[
                    const Text(
                      'اختر سيارتك من جراجي (ملء تلقائي):',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final v in _garageVehicles)
                          ActionChip(
                            avatar: const Icon(Icons.directions_car, size: 16),
                            label: Text('${v['make'] ?? ''} ${v['model'] ?? ''}'),
                            onPressed: () => _applyGarageVehicle(v),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  // 1-Tap Quick Problem Chips
                  const Text(
                    'اختيار سريع لنوع المشكلة:',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final p in _quickProblemsForSlug(widget.serviceSlug))
                        ChoiceChip(
                          label: Text(p),
                          selected: _problemCtrl.text.trim() == p,
                          onSelected: (_) => setState(() => _problemCtrl.text = p),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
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
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'رقم التواصل',
                      hintText: '01xxxxxxxxx',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final trimmed = (v ?? '').trim();
                      if (trimmed.isEmpty) return 'يرجى إدخال رقم التواصل';
                      if (trimmed.length < 8) return 'رقم التواصل غير مكتمل';
                      return null;
                    },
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
