import 'package:flutter/services.dart';

enum OfferPaymentMethod { cash, installment }

class SubmitOfferParams {
  final String listingId;
  final double askingPrice;
  final double proposedPrice;
  final OfferPaymentMethod paymentMethod;
  final int downPaymentPercent;
  final double downPaymentAmount;
  final int installmentYears;
  final double estimatedMonthlyInstallment;
  final String? note;

  const SubmitOfferParams({
    required this.listingId,
    required this.askingPrice,
    required this.proposedPrice,
    required this.paymentMethod,
    this.downPaymentPercent = 20,
    this.downPaymentAmount = 0,
    this.installmentYears = 5,
    this.estimatedMonthlyInstallment = 0,
    this.note,
  });

  bool get isInstallment => paymentMethod == OfferPaymentMethod.installment;

  double get remainingAmount =>
      isInstallment ? (proposedPrice - downPaymentAmount).clamp(0, double.infinity) : 0;

  Map<String, dynamic> toPurchaseOfferApiPayload({
    required String currency,
    required String idempotencyKey,
  }) {
    final months = installmentYears * 12;
    return <String, dynamic>{
      'listingId': listingId,
      'proposedPrice': proposedPrice,
      'currency': currency,
      'paymentMethod': isInstallment ? 'INSTALLMENT' : 'CASH',
      if (isInstallment) ...{
        'downPayment': double.parse(downPaymentAmount.toStringAsFixed(2)),
        'remainingAmount': double.parse(remainingAmount.toStringAsFixed(2)),
        'installmentCount': months,
        'installmentAmount': double.parse(
          estimatedMonthlyInstallment.toStringAsFixed(2),
        ),
        'paymentFrequency': 'MONTHLY',
      },
      if (note != null && note!.trim().isNotEmpty) 'buyerNotes': note!.trim(),
      'idempotencyKey': idempotencyKey,
    };
  }
}

class OfferCalculator {
  const OfferCalculator._();

  /// Returns signed percentage difference vs askingPrice.
  /// Negative means lower than asking price, positive means higher.
  static double percentDiff({
    required double askingPrice,
    required double proposedPrice,
  }) {
    if (askingPrice <= 0 || proposedPrice <= 0) return 0;
    return ((proposedPrice - askingPrice) / askingPrice) * 100.0;
  }

  static double downPaymentAmount({
    required double proposedPrice,
    required int downPaymentPercent,
  }) {
    if (proposedPrice <= 0 || downPaymentPercent <= 0) return 0;
    return proposedPrice * (downPaymentPercent / 100.0);
  }

  static double estimatedMonthlyInstallment({
    required double proposedPrice,
    required double downPaymentAmount,
    required int installmentYears,
  }) {
    if (proposedPrice <= 0 || installmentYears <= 0) return 0;
    final remaining = (proposedPrice - downPaymentAmount).clamp(0, double.infinity);
    return remaining / (installmentYears * 12);
  }

  /// Formats a numeric value with thousand separators (e.g., 14237500 -> 14,237,500).
  static String formatThousands(num value) {
    final rounded = value.round();
    final negative = rounded < 0;
    final digits = rounded.abs().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final posFromEnd = digits.length - i;
      buffer.write(digits[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buffer.write(',');
      }
    }
    return negative ? '-${buffer.toString()}' : buffer.toString();
  }

  static double parseFormattedNumber(String input) {
    final cleaned = input.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(cleaned) ?? 0;
  }
}

/// Live thousand-separator TextInputFormatter (`14,237,500`) while preserving cursor.
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }
    final parsed = int.tryParse(digitsOnly);
    if (parsed == null) return oldValue;
    final formatted = OfferCalculator.formatThousands(parsed);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
