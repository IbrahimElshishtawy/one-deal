import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/loading/loading.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/security/auth_action_guard.dart';
import 'package:market_space/features/activity_hub/application/providers/bookings_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/services_engineering/domain/entities/services_home_entities.dart';
import 'package:market_space/features/services_engineering/presentation/providers/services_home_providers.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// 3-Step Urgent Home Service Booking Workflow (Plumbing / Electrical / AC).
/// Reuses `servicesHomeFeedProvider` and `bookingsProvider.createBookingAndReturn`
/// (`POST /bookings`) with zero duplicated repositories or mock data.
class UrgentHomeServiceFlowPage extends ConsumerStatefulWidget {
  final String initialServiceType;

  const UrgentHomeServiceFlowPage({
    super.key,
    this.initialServiceType = 'plumbing',
  });

  @override
  ConsumerState<UrgentHomeServiceFlowPage> createState() =>
      _UrgentHomeServiceFlowPageState();
}

class _UrgentHomeServiceFlowPageState
    extends ConsumerState<UrgentHomeServiceFlowPage> {
  static const Map<String, ({String labelAr, String labelEn, IconData icon})>
  _serviceMeta = {
    'plumbing': (
      labelAr: 'سباك فوري',
      labelEn: 'Urgent Plumber',
      icon: Icons.plumbing_rounded,
    ),
    'electrical': (
      labelAr: 'كهربائي طوارئ',
      labelEn: 'Emergency Electrician',
      icon: Icons.electrical_services_rounded,
    ),
    'ac': (
      labelAr: 'صيانة تكييف',
      labelEn: 'AC Maintenance',
      icon: Icons.ac_unit_rounded,
    ),
  };

  static const Map<String, List<String>> _commonProblemsAr = {
    'plumbing': [
      'تسريب مياه',
      'انسداد الصرف',
      'عطل في الحنفيات',
      'مشكلة في ضغط المياه',
    ],
    'electrical': [
      'انقطاع الكهرباء',
      'ماس كهربائي أو رائحة احتراق',
      'عطل في المفاتيح',
      'مشكلة في الإضاءة',
    ],
    'ac': ['التكييف لا يبرد', 'تسريب مياه', 'صوت غير طبيعي', 'التكييف لا يعمل'],
  };

  static const List<String> _urgencyOptions = [
    'عاجل (أقرب وقت متاح)',
    'اليوم',
    'موعد مجدول',
  ];

  static const List<String> _timeSlots = [
    '10:00',
    '12:00',
    '15:00',
    '18:00',
    '20:00',
  ];

  int _currentStep = 0;
  late String _serviceType;
  String _urgency = _urgencyOptions.first;
  String? _selectedProblem;
  final _notesController = TextEditingController();
  final _addressController = TextEditingController();

  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  String _selectedTimeSlot = '12:00';
  String? _selectedProviderId;
  String? _selectedProviderName;

  bool _locatingGps = false;
  String? _gpsError;
  String? _stepError;
  bool _submitting = false;
  BookingEntity? _createdBooking;

  @override
  void initState() {
    super.initState();
    _serviceType = _serviceMeta.containsKey(widget.initialServiceType)
        ? widget.initialServiceType
        : 'plumbing';
    _selectedProblem = _commonProblemsAr[_serviceType]!.first;
  }

  @override
  void dispose() {
    _notesController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  BookingType get _bookingType => switch (_serviceType) {
    'electrical' => BookingType.electricity,
    'ac' => BookingType.airConditioning,
    _ => BookingType.plumbing,
  };

  DateTime _combinedDateTime() {
    final parts = _selectedTimeSlot.split(':');
    final h = int.tryParse(parts[0]) ?? 12;
    final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      h,
      m,
    );
  }

  Future<void> _detectGpsLocation() async {
    setState(() {
      _locatingGps = true;
      _gpsError = null;
    });
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        setState(() => _gpsError = 'خدمة الموقع (GPS) غير مفعلة على الجهاز.');
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        setState(
          () => _gpsError = 'تم رفض صلاحية الموقع. يمكنك إدخال العنوان يدوياً.',
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      _addressController.text =
          'GPS: ${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}';
    } catch (_) {
      setState(
        () =>
            _gpsError = 'تعذر تحديد الموقع حالياً. يرجى إدخال العنوان يدوياً.',
      );
    } finally {
      if (mounted) setState(() => _locatingGps = false);
    }
  }

  void _nextStep() {
    setState(() => _stepError = null);
    if (_currentStep == 0) {
      if (_selectedProblem == null || _selectedProblem!.trim().isEmpty) {
        setState(() => _stepError = 'يرجى اختيار نوع المشكلة للمتابعة.');
        return;
      }
      setState(() => _currentStep = 1);
      return;
    }

    if (_currentStep == 1) {
      if (_addressController.text.trim().isEmpty) {
        setState(
          () => _stepError = 'يرجى إدخال عنوان الموقع أو تحديده عبر GPS.',
        );
        return;
      }
      if (_selectedProviderId == null || _selectedProviderId!.isEmpty) {
        setState(() => _stepError = 'يرجى اختيار مقدم خدمة من القائمة.');
        return;
      }
      if (!_combinedDateTime().isAfter(DateTime.now())) {
        setState(() => _stepError = 'يجب اختيار تاريخ ووقت في المستقبل.');
        return;
      }
      setState(() => _currentStep = 2);
    }
  }

  Future<void> _submitBooking() async {
    if (_submitting) return;
    if (!AuthActionGuard.requireAuth(context, ref)) return;

    if (!_combinedDateTime().isAfter(DateTime.now())) {
      setState(() => _stepError = 'يجب اختيار موعد في المستقبل.');
      return;
    }

    setState(() {
      _submitting = true;
      _stepError = null;
    });

    final meta = _serviceMeta[_serviceType]!;
    final composedNotes = [
      'المشكلة: ${_selectedProblem ?? ''}',
      'الاستعجال: $_urgency',
      if (_notesController.text.trim().isNotEmpty)
        'ملاحظات: ${_notesController.text.trim()}',
    ].join(' | ');

    final payload = CreateBookingPayload(
      providerAccountId: _selectedProviderId,
      category: BookingCategory.servicesEngineering,
      type: _bookingType,
      title: '${meta.labelAr} — ${_selectedProblem ?? ''}',
      providerName: _selectedProviderName ?? meta.labelAr,
      date: _selectedDate,
      timeSlot: _selectedTimeSlot,
      address: _addressController.text.trim(),
      notes: composedNotes,
    );

    final created = await ref
        .read(bookingsProvider.notifier)
        .createBookingAndReturn(payload);

    if (!mounted) return;
    setState(() => _submitting = false);

    if (created != null) {
      setState(() => _createdBooking = created);
    } else {
      final err = ref.read(bookingsProvider).mutationError;
      setState(() {
        _stepError = err != null
            ? 'تعذر تأكيد الحجز: $err'
            : 'تعذر تأكيد الحجز. يرجى المحاولة مرة أخرى.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: ServicesDarkTokens.canvas,
        appBar: AppBar(
          backgroundColor: ServicesDarkTokens.surface,
          title: const Text('خدمة فورية للمنزل'),
        ),
        body: _createdBooking != null
            ? _UrgentBookingSuccessView(
                booking: _createdBooking!,
                onTrackOrder: () =>
                    context.go('${RouteNames.activityHub}?tab=bookings'),
                onOpenChat: () => context.push(RouteNames.conversations),
              )
            : Column(
                children: [
                  _StepProgressHeader(currentStep: _currentStep),
                  if (_stepError != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.red.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        _stepError!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: switch (_currentStep) {
                        0 => _buildStepOne(),
                        1 => _buildStepTwo(),
                        _ => _buildStepThree(),
                      },
                    ),
                  ),
                  _buildBottomBar(),
                ],
              ),
      ),
    );
  }

  Widget _buildStepOne() {
    final problems = _commonProblemsAr[_serviceType] ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '1. اختر نوع الخدمة',
          style: TextStyle(
            color: ServicesDarkTokens.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entry in _serviceMeta.entries)
              ChoiceChip(
                avatar: Icon(entry.value.icon, size: 16),
                label: Text(entry.value.labelAr),
                selected: _serviceType == entry.key,
                onSelected: (_) => setState(() {
                  _serviceType = entry.key;
                  _selectedProblem = _commonProblemsAr[entry.key]!.first;
                }),
              ),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'درجة الاستعجال',
          style: TextStyle(
            color: ServicesDarkTokens.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final opt in _urgencyOptions)
              ChoiceChip(
                label: Text(opt),
                selected: _urgency == opt,
                onSelected: (_) => setState(() => _urgency = opt),
              ),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'المشكلة الشائعة',
          style: TextStyle(
            color: ServicesDarkTokens.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in problems)
              ChoiceChip(
                label: Text(p),
                selected: _selectedProblem == p,
                onSelected: (_) => setState(() => _selectedProblem = p),
              ),
          ],
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _notesController,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: 'وصف إضافي للمشكلة (اختياري)',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }

  Widget _buildStepTwo() {
    final feedAsync = ref.watch(servicesHomeFeedProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '2. الموقع وتحديد العنوان',
          style: TextStyle(
            color: ServicesDarkTokens.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _addressController,
          decoration: InputDecoration(
            labelText: 'عنوان الموقع *',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            suffixIcon: IconButton(
              tooltip: 'تحديد الموقع من GPS',
              onPressed: _locatingGps ? null : _detectGpsLocation,
              icon: _locatingGps
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location_rounded),
            ),
          ),
        ),
        if (_gpsError != null) ...[
          const SizedBox(height: 6),
          Text(
            _gpsError!,
            style: const TextStyle(color: Colors.amber, fontSize: 12),
          ),
        ],
        const SizedBox(height: 18),
        const Text(
          'اختر مقدم الخدمة',
          style: TextStyle(
            color: ServicesDarkTokens.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        feedAsync.when(
          loading: () => const DealOneShimmer(
            child: SizedBox(height: 80, width: double.infinity),
          ),
          error: (err, _) => Text(
            'تعذر تحميل مقدمي الخدمة: $err',
            style: const TextStyle(color: Colors.redAccent),
          ),
          data: (feed) {
            final providers = feed.providers;
            if (providers.isEmpty) {
              return const Text(
                'لا يوجد مقدمو خدمة متاحون حالياً في منطقتك.',
                style: TextStyle(color: ServicesDarkTokens.textSecondary),
              );
            }
            return Column(
              children: [
                for (final p in providers)
                  _ProviderSelectTile(
                    provider: p,
                    selected: _selectedProviderId == p.id,
                    onTap: () => setState(() {
                      _selectedProviderId = p.id;
                      _selectedProviderName = p.name;
                    }),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        const Text(
          'الموعد المناسب',
          style: TextStyle(
            color: ServicesDarkTokens.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 60)),
                  );
                  if (picked != null) setState(() => _selectedDate = picked);
                },
                icon: const Icon(Icons.calendar_today_rounded, size: 16),
                label: Text(
                  '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _selectedTimeSlot,
                dropdownColor: ServicesDarkTokens.surfaceElevated,
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                items: _timeSlots
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedTimeSlot = v);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStepThree() {
    final meta = _serviceMeta[_serviceType]!;
    final dateStr =
        '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')} • $_selectedTimeSlot';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ServicesDarkTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ServicesDarkTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'مراجعة وتأكيد الطلب',
            style: TextStyle(
              color: ServicesDarkTokens.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Divider(height: 20),
          _SummaryRow(label: 'الخدمة', value: meta.labelAr),
          _SummaryRow(label: 'المشكلة', value: _selectedProblem ?? '-'),
          _SummaryRow(label: 'درجة الاستعجال', value: _urgency),
          if (_notesController.text.trim().isNotEmpty)
            _SummaryRow(label: 'ملاحظات', value: _notesController.text.trim()),
          _SummaryRow(
            label: 'مقدم الخدمة',
            value: _selectedProviderName ?? '-',
          ),
          _SummaryRow(label: 'العنوان', value: _addressController.text.trim()),
          _SummaryRow(label: 'الموعد', value: dateStr),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: ServicesDarkTokens.surface,
          border: Border(top: BorderSide(color: ServicesDarkTokens.border)),
        ),
        child: Row(
          children: [
            if (_currentStep > 0) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: _submitting
                      ? null
                      : () => setState(() => _currentStep -= 1),
                  child: const Text('السابق'),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: _submitting
                    ? null
                    : (_currentStep < 2 ? _nextStep : _submitBooking),
                child: Text(
                  _submitting
                      ? 'جاري تأكيد الحجز...'
                      : (_currentStep < 2 ? 'التالي' : 'تأكيد الحجز'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepProgressHeader extends StatelessWidget {
  final int currentStep;
  const _StepProgressHeader({required this.currentStep});

  @override
  Widget build(BuildContext context) {
    const labels = ['تفاصيل المشكلة', 'الموقع والفني', 'التأكيد'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          for (int i = 0; i < labels.length; i++) ...[
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: i <= currentStep
                      ? ServicesDarkTokens.amber.withValues(alpha: 0.2)
                      : ServicesDarkTokens.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: i <= currentStep
                        ? ServicesDarkTokens.amber
                        : ServicesDarkTokens.border,
                  ),
                ),
                child: Text(
                  '${i + 1}. ${labels[i]}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: i <= currentStep
                        ? ServicesDarkTokens.amber
                        : ServicesDarkTokens.textSecondary,
                  ),
                ),
              ),
            ),
            if (i < labels.length - 1) const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }
}

class _ProviderSelectTile extends StatelessWidget {
  final VerifiedServiceProvider provider;
  final bool selected;
  final VoidCallback onTap;

  const _ProviderSelectTile({
    required this.provider,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ServicesDarkTokens.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? ServicesDarkTokens.amber
                : ServicesDarkTokens.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            const CircleAvatar(child: Icon(Icons.engineering_outlined)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    provider.name,
                    style: const TextStyle(
                      color: ServicesDarkTokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '⭐ ${provider.rating.toStringAsFixed(1)} (${provider.completedJobs})',
                    style: const TextStyle(
                      color: ServicesDarkTokens.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle, color: ServicesDarkTokens.amber),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                color: ServicesDarkTokens.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: ServicesDarkTokens.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UrgentBookingSuccessView extends StatelessWidget {
  final BookingEntity booking;
  final VoidCallback onTrackOrder;
  final VoidCallback onOpenChat;

  const _UrgentBookingSuccessView({
    required this.booking,
    required this.onTrackOrder,
    required this.onOpenChat,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Colors.greenAccent,
              size: 64,
            ),
            const SizedBox(height: 12),
            const Text(
              'تم تأكيد طلب الخدمة الفورية بنجاح',
              style: TextStyle(
                color: ServicesDarkTokens.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            _SummaryRow(label: 'رقم الحجز', value: booking.id),
            _SummaryRow(label: 'الحالة', value: booking.status.name),
            _SummaryRow(label: 'مقدم الخدمة', value: booking.providerName),
            _SummaryRow(label: 'العنوان', value: booking.address),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: onTrackOrder,
                    child: const Text('متابعة الطلب'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: onOpenChat,
                    child: const Text('محادثة مقدم الخدمة'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
