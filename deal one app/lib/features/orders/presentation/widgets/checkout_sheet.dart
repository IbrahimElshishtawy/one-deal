import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/loading/loading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/security/auth_action_guard.dart';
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
    if (!AuthActionGuard.requireAuth(context, ref)) return;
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
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Text(
                  isAr
                      ? 'إتمام الطلب — ${widget.sellerDisplayName}'
                      : 'Checkout — ${widget.sellerDisplayName}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                // Classic E-Commerce Step Bar
                Row(
                  children: [
                    _StepBadge(number: '1', label: isAr ? 'التوصيل' : 'Delivery', active: true),
                    const Expanded(child: Divider(indent: 6, endIndent: 6)),
                    _StepBadge(number: '2', label: isAr ? 'الدفع' : 'Payment', active: true),
                    const Expanded(child: Divider(indent: 6, endIndent: 6)),
                    _StepBadge(number: '3', label: isAr ? 'التأكيد' : 'Confirm', active: false),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  isAr ? '1. بيانات المستلم وعنوان التوصيل' : '1. Delivery Address',
                  style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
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
                const SizedBox(height: 14),
                Text(
                  isAr ? '2. اختر طريقة الدفع' : '2. Payment Method',
                  style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ...[
                  ('CASH_ON_DELIVERY', isAr ? 'الدفع عند الاستلام' : 'Cash on Delivery', Icons.payments_outlined),
                  ('BANK_TRANSFER', isAr ? 'تحويل بنكي' : 'Bank Transfer', Icons.account_balance_outlined),
                  ('WALLET_TRANSFER', isAr ? 'محفظة إلكترونية' : 'Mobile Wallet', Icons.account_balance_wallet_outlined),
                  ('ONLINE_GATEWAY', isAr ? 'بطاقة بنكية (دفع إلكتروني)' : 'Online Card Payment', Icons.credit_card_rounded),
                ].map((opt) {
                  final selected = _paymentMethod == opt.$1;
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _paymentMethod = opt.$1),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: selected
                            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.25)
                            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                        border: Border.all(
                          color: selected
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outlineVariant,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            selected
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            size: 20,
                            color: selected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 10),
                          Icon(opt.$3, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              opt.$2,
                              style: TextStyle(
                                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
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
                DealOneLoadingButton(
                  label: isAr ? 'تأكيد الطلب' : 'Confirm Order',
                  loadingLabel: isAr ? 'جاري التأكيد...' : 'Confirming...',
                  isLoading: _submitting,
                  onPressed: _submit,
                  borderRadius: BorderRadius.circular(10),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepBadge extends StatelessWidget {
  final String number;
  final String label;
  final bool active;

  const _StepBadge({
    required this.number,
    required this.label,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 11,
          backgroundColor: active
              ? theme.colorScheme.primary
              : theme.colorScheme.surfaceContainerHighest,
          child: Text(
            number,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: active
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}
