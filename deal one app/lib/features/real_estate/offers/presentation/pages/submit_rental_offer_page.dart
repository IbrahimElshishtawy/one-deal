import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/real_estate/offers/data/repositories/real_estate_offers_repository.dart';
import 'package:market_space/features/real_estate/offers/domain/models/real_estate_offer_models.dart';

class SubmitRentalOfferPage extends ConsumerStatefulWidget {
  final String listingId;
  final String listingTitle;
  final double listedRent;
  final String currency;
  final String? counterWorkflowId;

  const SubmitRentalOfferPage({
    super.key,
    required this.listingId,
    required this.listingTitle,
    required this.listedRent,
    this.currency = 'EGP',
    this.counterWorkflowId,
  });

  @override
  ConsumerState<SubmitRentalOfferPage> createState() =>
      _SubmitRentalOfferPageState();
}

class _SubmitRentalOfferPageState extends ConsumerState<SubmitRentalOfferPage> {
  final _rentCtrl = TextEditingController();
  final _depositCtrl = TextEditingController(text: '0');
  final _advanceCtrl = TextEditingController();
  final _durationCtrl = TextEditingController(text: '12');
  final _renewalCtrl = TextEditingController();
  final _escalationCtrl = TextEditingController();
  final _terminationCtrl = TextEditingController();
  final _maintenanceCtrl = TextEditingController();
  final _utilitiesCtrl = TextEditingController();
  final _specialTermsCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  RentalPeriodType _periodType = RentalPeriodType.monthly;
  final OfferPaymentFrequency _frequency = OfferPaymentFrequency.monthly;
  final DateTime _leaseStartDate = DateTime.now().add(const Duration(days: 7));
  bool _isReviewStep = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  late final String _idempotencyKey;

  @override
  void initState() {
    super.initState();
    _rentCtrl.text =
        widget.listedRent > 0 ? widget.listedRent.toStringAsFixed(0) : '';
    _idempotencyKey =
        're-rent-${widget.listingId}-${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  void dispose() {
    _rentCtrl.dispose();
    _depositCtrl.dispose();
    _advanceCtrl.dispose();
    _durationCtrl.dispose();
    _renewalCtrl.dispose();
    _escalationCtrl.dispose();
    _terminationCtrl.dispose();
    _maintenanceCtrl.dispose();
    _utilitiesCtrl.dispose();
    _specialTermsCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  String? _validate() {
    final rent = double.tryParse(_rentCtrl.text.trim()) ?? 0;
    final deposit = double.tryParse(_depositCtrl.text.trim()) ?? -1;
    final duration = int.tryParse(_durationCtrl.text.trim()) ?? 0;
    if (rent <= 0) return 'يرجى إدخال قيمة إيجار مقترحة صحيحة';
    if (deposit < 0) return 'قيمة التأمين لا يمكن أن تكون سالبة';
    if (duration <= 0) return 'يرجى إدخال مدة إيجار صحيحة بالأشهر';
    return null;
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final err = _validate();
    if (err != null) {
      setState(() => _errorMessage = err);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final repo = ref.read(realEstateOffersRepositoryProvider);
      final payload = <String, dynamic>{
        if (widget.counterWorkflowId == null) 'listingId': widget.listingId,
        'rentalPeriodType': rentalPeriodTypeToApi(_periodType),
        'proposedRent': double.parse(_rentCtrl.text.trim()),
        'currency': widget.currency,
        'securityDeposit': double.parse(_depositCtrl.text.trim()),
        if (_advanceCtrl.text.trim().isNotEmpty)
          'advancePayment': double.tryParse(_advanceCtrl.text.trim()),
        'paymentFrequency': paymentFrequencyToApi(_frequency),
        'leaseDurationMonths': int.parse(_durationCtrl.text.trim()),
        'leaseStartDate': _leaseStartDate.toIso8601String().split('T').first,
        if (_renewalCtrl.text.trim().isNotEmpty)
          'renewalTerms': _renewalCtrl.text.trim(),
        if (_escalationCtrl.text.trim().isNotEmpty)
          'rentEscalationTerms': _escalationCtrl.text.trim(),
        if (_terminationCtrl.text.trim().isNotEmpty)
          'terminationTerms': _terminationCtrl.text.trim(),
        if (_maintenanceCtrl.text.trim().isNotEmpty)
          'maintenanceResponsibility': _maintenanceCtrl.text.trim(),
        if (_utilitiesCtrl.text.trim().isNotEmpty)
          'utilitiesResponsibility': _utilitiesCtrl.text.trim(),
        if (_specialTermsCtrl.text.trim().isNotEmpty)
          'specialTerms': _specialTermsCtrl.text.trim(),
        if (_notesCtrl.text.trim().isNotEmpty) 'notes': _notesCtrl.text.trim(),
        'idempotencyKey': _idempotencyKey,
      };

      final result = widget.counterWorkflowId != null
          ? await repo.counterRentalOffer(widget.counterWorkflowId!, payload)
          : await repo.submitRentalOffer(payload);

      if (!mounted) return;
      Navigator.of(context).pop(result);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'تعذر إرسال عرض الإيجار: $e';
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCounter = widget.counterWorkflowId != null;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0E1116),
        appBar: AppBar(
          backgroundColor: const Color(0xFF151922),
          title: Text(
            isCounter ? 'عرض إيجار مقابل' : 'تقديم عرض إيجار عقار',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.redAccent),
                ),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            if (!_isReviewStep) ...[
              const Text(
                'نوع مدة الإيجار',
                style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              SegmentedButton<RentalPeriodType>(
                segments: const [
                  ButtonSegment(value: RentalPeriodType.monthly, label: Text('شهري')),
                  ButtonSegment(value: RentalPeriodType.yearly, label: Text('سنوي')),
                  ButtonSegment(
                    value: RentalPeriodType.fixedTerm,
                    label: Text('مدة محددة'),
                  ),
                ],
                selected: {_periodType},
                onSelectionChanged: (s) => setState(() => _periodType = s.first),
              ),
              const SizedBox(height: 12),
              _field(_rentCtrl, 'قيمة الإيجار المقترحة (${widget.currency})', TextInputType.number),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _field(_depositCtrl, 'قيمة التأمين', TextInputType.number),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _field(_advanceCtrl, 'المقدم (اختياري)', TextInputType.number),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _field(_durationCtrl, 'مدة الإيجار (بالأشهر)', TextInputType.number),
              const SizedBox(height: 12),
              _field(_renewalCtrl, 'شروط التجديد (اختياري)', null, maxLines: 2),
              const SizedBox(height: 12),
              _field(_escalationCtrl, 'شروط الزيادة الإيجارية (اختياري)', null, maxLines: 2),
              const SizedBox(height: 12),
              _field(_terminationCtrl, 'شروط إنهاء العقد والإلغاء (اختياري)', null, maxLines: 2),
              const SizedBox(height: 12),
              _field(_maintenanceCtrl, 'مسؤولية الصيانة (اختياري)', null),
              const SizedBox(height: 12),
              _field(_utilitiesCtrl, 'مسؤولية المرافق (اختياري)', null),
              const SizedBox(height: 12),
              _field(_notesCtrl, 'ملاحظات إضافية (اختياري)', null, maxLines: 2),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF5A623),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  final err = _validate();
                  if (err != null) {
                    setState(() => _errorMessage = err);
                    return;
                  }
                  setState(() {
                    _errorMessage = null;
                    _isReviewStep = true;
                  });
                },
                child: const Text(
                  'مراجعة عرض الإيجار',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF151922),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFF5A623).withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.listingTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Divider(color: Colors.white12, height: 20),
                    Text(
                      'الإيجار المقترح: ${_rentCtrl.text} ${widget.currency}',
                      style: const TextStyle(color: Colors.white),
                    ),
                    Text(
                      'التأمين: ${_depositCtrl.text} ${widget.currency}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    Text(
                      'المدة: ${_durationCtrl.text} شهر',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => setState(() => _isReviewStep = false),
                      child: const Text('تعديل'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF5A623),
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text(
                              'تأكيد وإرسال عرض الإيجار',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label,
    TextInputType? type, {
    int maxLines = 1,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: const Color(0xFF151922),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
