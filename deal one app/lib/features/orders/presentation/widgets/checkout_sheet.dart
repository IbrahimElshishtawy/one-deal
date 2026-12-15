import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';
import 'package:market_space/features/orders/domain/entities/order_entity.dart';

class CheckoutSheet extends ConsumerStatefulWidget {
  final String sellerAccountId;
  final String sellerDisplayName;

  const CheckoutSheet({
    super.key,
    required this.sellerAccountId,
    required this.sellerDisplayName,
  });

  @override
  ConsumerState<CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends ConsumerState<CheckoutSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _govCtrl = TextEditingController(text: 'Cairo');
  final _cityCtrl = TextEditingController();
  final _streetCtrl = TextEditingController();

  // Stable idempotency key per checkout session prevents duplicate orders on retry/double-tap
  late final String _idempotencyKey = _generateIdempotencyKey();

  static String _generateIdempotencyKey() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
  String _paymentMethod = 'CASH_ON_DELIVERY';
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _govCtrl.dispose();
    _cityCtrl.dispose();
    _streetCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final result = await ref
          .read(buyerOrdersNotifierProvider.notifier)
          .checkout(
            sellerAccountId: widget.sellerAccountId,
            idempotencyKey: _idempotencyKey,
            paymentMethod: _paymentMethod,
            address: OrderAddressInput(
              recipientName: _nameCtrl.text,
              recipientPhone: _phoneCtrl.text,
              governorate: _govCtrl.text,
              city: _cityCtrl.text,
              streetAddress: _streetCtrl.text,
            ),
          );
      if (mounted) {
        Navigator.of(context).pop(result);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _submitting = false;
        });
      }
    }
  }

  InputDecoration _fieldDecoration(String label) => InputDecoration(
    labelText: label,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
  );

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isAr
                      ? 'إتمام الطلب — ${widget.sellerDisplayName}'
                      : 'Checkout — ${widget.sellerDisplayName}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _nameCtrl,
                  decoration: _fieldDecoration(
                    isAr ? 'اسم المستلم' : 'Recipient Name',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? (isAr ? 'مطلوب' : 'Required')
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: _fieldDecoration(
                    isAr ? 'رقم الهاتف' : 'Phone Number',
                  ),
                  validator: (v) => (v == null || v.trim().length < 8)
                      ? (isAr ? 'رقم غير صالح' : 'Invalid phone')
                      : null,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _govCtrl,
                        decoration: _fieldDecoration(
                          isAr ? 'المحافظة' : 'Governorate',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? (isAr ? 'مطلوب' : 'Required')
                            : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _cityCtrl,
                        decoration: _fieldDecoration(
                          isAr ? 'المدينة' : 'City',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? (isAr ? 'مطلوب' : 'Required')
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _streetCtrl,
                  decoration: _fieldDecoration(
                    isAr ? 'العنوان بالتفصيل' : 'Street Address',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? (isAr ? 'مطلوب' : 'Required')
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _paymentMethod,
                  decoration: _fieldDecoration(
                    isAr ? 'طريقة الدفع' : 'Payment Method',
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'CASH_ON_DELIVERY',
                      child: Text(isAr ? 'الدفع عند الاستلام' : 'Cash on Delivery'),
                    ),
                    DropdownMenuItem(
                      value: 'BANK_TRANSFER',
                      child: Text(isAr ? 'تحويل بنكي' : 'Bank Transfer'),
                    ),
                    DropdownMenuItem(
                      value: 'WALLET_TRANSFER',
                      child: Text(isAr ? 'تحويل محفظة' : 'Wallet Transfer'),
                    ),
                    DropdownMenuItem(
                      value: 'ONLINE_GATEWAY',
                      child: Text(isAr ? 'دفع إلكتروني' : 'Online Gateway'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _paymentMethod = v);
                  },
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(isAr ? 'تأكيد الطلب' : 'Confirm Order'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
