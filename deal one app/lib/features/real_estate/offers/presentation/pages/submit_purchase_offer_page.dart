import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/real_estate/offers/data/repositories/real_estate_offers_repository.dart';
import 'package:market_space/features/real_estate/offers/domain/models/real_estate_offer_models.dart';

class SubmitPurchaseOfferPage extends ConsumerStatefulWidget {
  final String listingId;
  final String listingTitle;
  final double listedPrice;
  final String currency;
  final String? counterWorkflowId;

  const SubmitPurchaseOfferPage({
    super.key,
    required this.listingId,
    required this.listingTitle,
    required this.listedPrice,
    this.currency = 'EGP',
    this.counterWorkflowId,
  });

  @override
  ConsumerState<SubmitPurchaseOfferPage> createState() =>
      _SubmitPurchaseOfferPageState();
}

class _SubmitPurchaseOfferPageState
    extends ConsumerState<SubmitPurchaseOfferPage> {
  final _formKey = GlobalKey<FormState>();
  final _priceCtrl = TextEditingController();
  final _downPaymentCtrl = TextEditingController();
  final _installmentCountCtrl = TextEditingController();
  final _installmentAmountCtrl = TextEditingController();
  final _inspectionTermsCtrl = TextEditingController();
  final _specialTermsCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  PurchasePaymentMethod _paymentMethod = PurchasePaymentMethod.cash;
  OfferPaymentFrequency _frequency = OfferPaymentFrequency.monthly;
  DateTime? _handoverDate;
  final DateTime _expiresAt = DateTime.now().add(const Duration(hours: 72));
  bool _isReviewStep = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  late final String _idempotencyKey;

  @override
  void initState() {
    super.initState();
    _priceCtrl.text = widget.listedPrice > 0
        ? widget.listedPrice.toStringAsFixed(0)
        : '';
    _idempotencyKey =
        're-buy-${widget.listingId}-${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    _downPaymentCtrl.dispose();
    _installmentCountCtrl.dispose();
    _installmentAmountCtrl.dispose();
    _inspectionTermsCtrl.dispose();
    _specialTermsCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double get _proposedPrice => double.tryParse(_priceCtrl.text.trim()) ?? 0;
  double get _downPayment => double.tryParse(_downPaymentCtrl.text.trim()) ?? 0;
  double get _remainingAmount =>
      _paymentMethod == PurchasePaymentMethod.cash
          ? 0
          : (_proposedPrice - _downPayment).clamp(0, double.infinity);

  String? _validateFinancials() {
    if (_proposedPrice <= 0) return 'يرجى إدخال سعر شراء مقترح صحيح';
    if (_paymentMethod != PurchasePaymentMethod.cash) {
      if (_downPayment < 0 || _downPayment >= _proposedPrice) {
        return 'قيمة المقدم يجب أن تكون أقل من سعر الشراء المقترح';
      }
      final count = int.tryParse(_installmentCountCtrl.text.trim()) ?? 0;
      final amount = double.tryParse(_installmentAmountCtrl.text.trim()) ?? 0;
      if (count <= 0 || amount <= 0) {
        return 'يرجى إدخال عدد وقيمة الأقساط بشكل صحيح';
      }
      if (count * amount + 1 < _remainingAmount) {
        return 'إجمالي الأقساط أقل من المبلغ المتبقي';
      }
    }
    return null;
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final err = _validateFinancials();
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
        'proposedPrice': _proposedPrice,
        'currency': widget.currency,
        'paymentMethod': purchasePaymentMethodToApi(_paymentMethod),
        'expiresAt': _expiresAt.toUtc().toIso8601String(),
        if (_paymentMethod != PurchasePaymentMethod.cash) ...{
          'downPayment': _downPayment,
          'remainingAmount': _remainingAmount,
          'installmentCount': int.tryParse(_installmentCountCtrl.text.trim()),
          'installmentAmount':
              double.tryParse(_installmentAmountCtrl.text.trim()),
          'paymentFrequency': paymentFrequencyToApi(_frequency),
        },
        if (_handoverDate != null)
          'handoverDate': _handoverDate!.toIso8601String().split('T').first,
        if (_inspectionTermsCtrl.text.trim().isNotEmpty)
          'inspectionTerms': _inspectionTermsCtrl.text.trim(),
        if (_specialTermsCtrl.text.trim().isNotEmpty)
          'specialTerms': _specialTermsCtrl.text.trim(),
        if (_notesCtrl.text.trim().isNotEmpty)
          'buyerNotes': _notesCtrl.text.trim(),
        'idempotencyKey': _idempotencyKey,
      };

      final result = widget.counterWorkflowId != null
          ? await repo.counterPurchaseOffer(widget.counterWorkflowId!, payload)
          : await repo.submitPurchaseOffer(payload);

      if (!mounted) return;
      Navigator.of(context).pop(result);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'تعذر إرسال العرض: $e';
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
            isCounter ? 'عرض شراء مقابل' : 'تقديم عرض شراء عقار',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _HeaderCard(
                title: widget.listingTitle,
                subtitle:
                    'السعر المعلن: ${widget.listedPrice.toStringAsFixed(0)} ${widget.currency}',
              ),
              const SizedBox(height: 16),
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
                _buildField(
                  controller: _priceCtrl,
                  label: 'سعر الشراء المقترح (${widget.currency})',
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                const Text(
                  'طريقة الدفع',
                  style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                SegmentedButton<PurchasePaymentMethod>(
                  segments: const [
                    ButtonSegment(value: PurchasePaymentMethod.cash, label: Text('كاش')),
                    ButtonSegment(
                      value: PurchasePaymentMethod.installment,
                      label: Text('تقسيط'),
                    ),
                    ButtonSegment(
                      value: PurchasePaymentMethod.financing,
                      label: Text('تمويل عقاري'),
                    ),
                  ],
                  selected: {_paymentMethod},
                  onSelectionChanged: (s) => setState(() => _paymentMethod = s.first),
                ),
                if (_paymentMethod != PurchasePaymentMethod.cash) ...[
                  const SizedBox(height: 12),
                  _buildField(
                    controller: _downPaymentCtrl,
                    label: 'قيمة المقدم',
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'المبلغ المتبقي المحسوب: ${_remainingAmount.toStringAsFixed(0)} ${widget.currency}',
                    style: const TextStyle(color: Color(0xFFF5A623), fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildField(
                          controller: _installmentCountCtrl,
                          label: 'عدد الأقساط',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildField(
                          controller: _installmentAmountCtrl,
                          label: 'قيمة القسط',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<OfferPaymentFrequency>(
                    initialValue: _frequency,
                    dropdownColor: const Color(0xFF1B202C),
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDecoration('دورية السداد'),
                    items: const [
                      DropdownMenuItem(
                        value: OfferPaymentFrequency.monthly,
                        child: Text('شهري'),
                      ),
                      DropdownMenuItem(
                        value: OfferPaymentFrequency.quarterly,
                        child: Text('ربع سنوي'),
                      ),
                      DropdownMenuItem(
                        value: OfferPaymentFrequency.semiAnnual,
                        child: Text('نصف سنوي'),
                      ),
                      DropdownMenuItem(
                        value: OfferPaymentFrequency.annual,
                        child: Text('سنوي'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _frequency = v);
                    },
                  ),
                ],
                const SizedBox(height: 12),
                _buildField(
                  controller: _inspectionTermsCtrl,
                  label: 'شروط المعاينة (اختياري)',
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                _buildField(
                  controller: _specialTermsCtrl,
                  label: 'شروط خاصة (اختياري)',
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                _buildField(
                  controller: _notesCtrl,
                  label: 'ملاحظات المشتري (اختياري)',
                  maxLines: 2,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF5A623),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () {
                    final err = _validateFinancials();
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
                    'مراجعة العرض قبل الإرسال',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ] else ...[
                _ReviewCard(
                  rows: [
                    ('سعر الشراء المقترح', '${_proposedPrice.toStringAsFixed(0)} ${widget.currency}'),
                    ('طريقة الدفع', purchasePaymentMethodToApi(_paymentMethod)),
                    if (_paymentMethod != PurchasePaymentMethod.cash) ...[
                      ('المقدم', '${_downPayment.toStringAsFixed(0)} ${widget.currency}'),
                      ('المتبقي', '${_remainingAmount.toStringAsFixed(0)} ${widget.currency}'),
                      ('عدد الأقساط', _installmentCountCtrl.text.trim()),
                      ('قيمة القسط', _installmentAmountCtrl.text.trim()),
                    ],
                    if (_specialTermsCtrl.text.trim().isNotEmpty)
                      ('شروط خاصة', _specialTermsCtrl.text.trim()),
                  ],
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
                                'تأكيد وإرسال العرض',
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
      ),
    );
  }

  InputDecoration _inputDecoration(String label) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: Colors.white70),
    filled: true,
    fillColor: const Color(0xFF151922),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    TextInputType? keyboardType,
    int maxLines = 1,
    ValueChanged<String>? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      onChanged: onChanged,
      style: const TextStyle(color: Colors.white),
      decoration: _inputDecoration(label),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final String title;
  final String subtitle;
  const _HeaderCard({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF151922),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: Color(0xFFF5A623))),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final List<(String, String)> rows;
  const _ReviewCard({required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF151922),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF5A623).withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ملخص عرض الشراء',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Divider(color: Colors.white12, height: 20),
          for (final (k, v) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(k, style: const TextStyle(color: Colors.white70)),
                  Flexible(
                    child: Text(
                      v,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
