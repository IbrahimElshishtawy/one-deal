import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/real_estate/offers/domain/offer_calculator.dart';

class RealEstateOfferPayload {
  final double proposedPrice;
  final String paymentMethod; // CASH | INSTALLMENT
  final int? downPaymentPercent;
  final double? downPaymentAmount;
  final int? installmentYears;
  final double? estimatedMonthlyInstallment;
  final String? notes;

  const RealEstateOfferPayload({
    required this.proposedPrice,
    required this.paymentMethod,
    this.downPaymentPercent,
    this.downPaymentAmount,
    this.installmentYears,
    this.estimatedMonthlyInstallment,
    this.notes,
  });

  bool get isInstallment => paymentMethod == 'INSTALLMENT';
}

@immutable
class _OfferSheetState {
  final double askingPrice;
  final double proposedPrice;
  final OfferPaymentMethod paymentMethod;
  final int downPaymentPercent;
  final int installmentYears;
  final String note;
  final bool isSubmitting;
  final String? errorMessage;

  const _OfferSheetState({
    required this.askingPrice,
    required this.proposedPrice,
    this.paymentMethod = OfferPaymentMethod.cash,
    this.downPaymentPercent = 20,
    this.installmentYears = 5,
    this.note = '',
    this.isSubmitting = false,
    this.errorMessage,
  });

  bool get isInstallment => paymentMethod == OfferPaymentMethod.installment;

  double get percentDiff => OfferCalculator.percentDiff(
    askingPrice: askingPrice,
    proposedPrice: proposedPrice,
  );

  double get downPaymentAmount => OfferCalculator.downPaymentAmount(
    proposedPrice: proposedPrice,
    downPaymentPercent: downPaymentPercent,
  );

  double get estimatedMonthlyInstallment =>
      OfferCalculator.estimatedMonthlyInstallment(
        proposedPrice: proposedPrice,
        downPaymentAmount: downPaymentAmount,
        installmentYears: installmentYears,
      );

  bool get isValid =>
      proposedPrice > 0 &&
      (!isInstallment || (downPaymentPercent > 0 && installmentYears > 0));

  _OfferSheetState copyWith({
    double? proposedPrice,
    OfferPaymentMethod? paymentMethod,
    int? downPaymentPercent,
    int? installmentYears,
    String? note,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return _OfferSheetState(
      askingPrice: askingPrice,
      proposedPrice: proposedPrice ?? this.proposedPrice,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      downPaymentPercent: downPaymentPercent ?? this.downPaymentPercent,
      installmentYears: installmentYears ?? this.installmentYears,
      note: note ?? this.note,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class _OfferSheetNotifier extends StateNotifier<_OfferSheetState> {
  _OfferSheetNotifier({required double askingPrice})
    : super(
        _OfferSheetState(
          askingPrice: askingPrice,
          proposedPrice: askingPrice > 0 ? askingPrice : 0,
        ),
      );

  void setProposedPrice(double price) {
    state = state.copyWith(proposedPrice: price, clearError: true);
  }

  void setPaymentMethod(OfferPaymentMethod method) {
    state = state.copyWith(paymentMethod: method, clearError: true);
  }

  void setDownPaymentPercent(int percent) {
    state = state.copyWith(downPaymentPercent: percent, clearError: true);
  }

  void setInstallmentYears(int years) {
    state = state.copyWith(installmentYears: years, clearError: true);
  }

  void setNote(String value) {
    state = state.copyWith(note: value);
  }

  void setSubmitting(bool value) {
    state = state.copyWith(isSubmitting: value);
  }

  void setError(String? message) {
    state = state.copyWith(errorMessage: message, isSubmitting: false);
  }
}

final _offerSheetProvider = StateNotifierProvider.autoDispose
    .family<_OfferSheetNotifier, _OfferSheetState, double>(
      (ref, askingPrice) => _OfferSheetNotifier(askingPrice: askingPrice),
    );

/// Redesigned Dark Mode Arabic RTL Bottom Sheet for submitting a smart
/// Cash / Installment real estate price offer.
class RealEstateOfferSheet extends StatefulWidget {
  final String currency;
  final double? initialPrice;
  final Future<bool> Function(RealEstateOfferPayload payload) onSubmit;

  const RealEstateOfferSheet({
    super.key,
    required this.currency,
    this.initialPrice,
    required this.onSubmit,
  });

  static Future<bool?> show(
    BuildContext context, {
    required String currency,
    double? initialPrice,
    required Future<bool> Function(RealEstateOfferPayload payload) onSubmit,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF16181D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => RealEstateOfferSheet(
        currency: currency,
        initialPrice: initialPrice,
        onSubmit: onSubmit,
      ),
    );
  }

  @override
  State<RealEstateOfferSheet> createState() => _RealEstateOfferSheetState();
}

class _RealEstateOfferSheetState extends State<RealEstateOfferSheet> {
  static const _bgSurface = Color(0xFF16181D);
  static const _inputBg = Color(0xFF1A1D21);
  static const _borderColor = Color(0xFF2A2F36);
  static const _amber = Color(0xFFF59E0B);

  double get _askingPrice =>
      (widget.initialPrice ?? 0) > 0 ? widget.initialPrice! : 0;
  final TextEditingController _priceController = TextEditingController();
  final _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (_askingPrice > 0) {
      _priceController.text = OfferCalculator.formatThousands(_askingPrice);
    }
  }

  @override
  void dispose() {
    _priceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String get _currencyLabel =>
      widget.currency.toUpperCase() == 'EGP' ? 'ج.م' : widget.currency;

  Future<void> _handleSubmit(WidgetRef ref) async {
    final notifier = ref.read(_offerSheetProvider(_askingPrice).notifier);
    final state = ref.read(_offerSheetProvider(_askingPrice));
    if (state.isSubmitting || !state.isValid) return;

    notifier.setSubmitting(true);
    try {
      final ok = await widget.onSubmit(
        RealEstateOfferPayload(
          proposedPrice: state.proposedPrice,
          paymentMethod: state.isInstallment ? 'INSTALLMENT' : 'CASH',
          downPaymentPercent: state.isInstallment
              ? state.downPaymentPercent
              : null,
          downPaymentAmount: state.isInstallment
              ? state.downPaymentAmount
              : null,
          installmentYears: state.isInstallment ? state.installmentYears : null,
          estimatedMonthlyInstallment: state.isInstallment
              ? state.estimatedMonthlyInstallment
              : null,
          notes: state.note.trim().isEmpty ? null : state.note.trim(),
        ),
      );
      if (!mounted) return;
      if (ok) {
        Navigator.of(context).pop(true);
      } else {
        notifier.setSubmitting(false);
      }
    } catch (e) {
      if (!mounted) return;
      notifier.setError('تعذر إرسال العرض حالياً، يرجى المحاولة مرة أخرى');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Consumer(
      builder: (context, ref, _) {
        final state = ref.watch(_offerSheetProvider(_askingPrice));
        final notifier = ref.read(_offerSheetProvider(_askingPrice).notifier);
        return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: const BoxDecoration(
          color: _bgSurface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Drag Handle
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Header Row (RTL: Right title, Left asking price pill)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'تقديم عرض سعر',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (_askingPrice > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _borderColor),
                      ),
                      child: Text(
                        'المطلوب: ${OfferCalculator.formatThousands(_askingPrice)} $_currencyLabel',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),

              // 2. Formatted Price Input Field
              Text(
                'السعر المقترح ($_currencyLabel)',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsSeparatorInputFormatter()],
                onChanged: (v) => notifier.setProposedPrice(
                  OfferCalculator.parseFormattedNumber(v),
                ),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: _inputBg,
                  suffixText: _currencyLabel,
                  suffixStyle: const TextStyle(
                    color: Colors.white54,
                    fontWeight: FontWeight.w700,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _amber, width: 1.4),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _buildPriceHelper(state),
              const SizedBox(height: 18),

              // 3. Payment Method Segmented Toggle
              const Text(
                'طريقة الدفع',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: _inputBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _borderColor),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _PaymentTogglePill(
                        label: 'كاش',
                        selected: !state.isInstallment,
                        onTap: () =>
                            notifier.setPaymentMethod(OfferPaymentMethod.cash),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _PaymentTogglePill(
                        label: 'تقسيط',
                        selected: state.isInstallment,
                        onTap: () => notifier.setPaymentMethod(
                          OfferPaymentMethod.installment,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 4. Animated Expandable Installment Section
              AnimatedSize(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeInOut,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: state.isInstallment
                      ? Padding(
                          key: const ValueKey('installment_box'),
                          padding: const EdgeInsets.only(top: 14),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: _inputBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: _borderColor),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Down Payment Row
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'نسبة المقدم',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      '${OfferCalculator.formatThousands(state.downPaymentAmount)} $_currencyLabel',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [10, 20, 30].map((pct) {
                                    final selected =
                                        state.downPaymentPercent == pct;
                                    return Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 3,
                                        ),
                                        child: _QuickOptionPill(
                                          label: '$pct%',
                                          selected: selected,
                                          onTap: () => notifier
                                              .setDownPaymentPercent(pct),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 14),

                                // Installment Duration Row
                                const Text(
                                  'مدة التقسيط',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [3, 5, 7, 10].map((yrs) {
                                    final selected =
                                        state.installmentYears == yrs;
                                    return Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 2,
                                        ),
                                        child: _QuickOptionPill(
                                          label: '$yrs سنوات',
                                          selected: selected,
                                          onTap: () => notifier
                                              .setInstallmentYears(yrs),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 14),

                                // Live Monthly Summary Strip
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _amber.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: _amber.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Text(
                                    '📅 القسط الشهري التقريبي: ${OfferCalculator.formatThousands(state.estimatedMonthlyInstallment)} $_currencyLabel / شهر',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: _amber,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : const SizedBox.shrink(key: ValueKey('cash_empty')),
                ),
              ),
              const SizedBox(height: 16),

              // 5. Notes Field with 0/500 counter
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'ملاحظة للبائع (اختياري)',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${state.note.length}/500',
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _notesController,
                maxLines: 3,
                maxLength: 500,
                onChanged: notifier.setNote,
                style: const TextStyle(color: Colors.white, fontSize: 13.5),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'أضف أي شروط أو تفاصيل إضافية للعرض...',
                  hintStyle: const TextStyle(color: Colors.white30),
                  filled: true,
                  fillColor: _inputBg,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _amber, width: 1.2),
                  ),
                ),
              ),
              if (state.errorMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  state.errorMessage!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                ),
              ],
              const SizedBox(height: 18),

              // 6. Primary CTA Button
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _amber,
                    disabledBackgroundColor: _amber.withValues(alpha: 0.35),
                    foregroundColor: const Color(0xFF111317),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  onPressed: state.isValid && !state.isSubmitting
                      ? () => _handleSubmit(ref)
                      : null,
                  child: state.isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Color(0xFF111317),
                          ),
                        )
                      : const Text(
                          'إرسال العرض',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
      },
    );
  }

  Widget _buildPriceHelper(_OfferSheetState state) {
    if (state.proposedPrice <= 0) {
      return const Text(
        '● يرجى إدخال سعر مقترح أكبر من صفر',
        style: TextStyle(color: Colors.orangeAccent, fontSize: 12),
      );
    }
    if (_askingPrice <= 0) return const SizedBox.shrink();
    final diff = state.percentDiff;
    if (diff.abs() < 0.5) {
      return const Text(
        '● مطابق للسعر المطلوب',
        style: TextStyle(color: Colors.greenAccent, fontSize: 12),
      );
    }
    final absPct = diff.abs().round();
    final isLower = diff < 0;
    return Text(
      isLower
          ? '● أقل بـ $absPct% من السعر المطلوب'
          : '● أعلى بـ $absPct% من السعر المطلوب',
      style: TextStyle(
        color: isLower ? Colors.greenAccent : _amber,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _PaymentTogglePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _PaymentTogglePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF59E0B) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (selected) ...[
              const Icon(
                Icons.check_rounded,
                size: 16,
                color: Color(0xFF111317),
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? const Color(0xFF111317) : Colors.white70,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickOptionPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _QuickOptionPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFF59E0B).withValues(alpha: 0.18)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? const Color(0xFFF59E0B)
                : const Color(0xFF2A2F36),
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected ? const Color(0xFFF59E0B) : Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
