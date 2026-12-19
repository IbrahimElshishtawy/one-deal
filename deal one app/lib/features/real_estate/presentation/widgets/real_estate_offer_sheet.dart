import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';

class RealEstateOfferPayload {
  final double proposedPrice;
  final String paymentMethod; // CASH | INSTALLMENT
  final String? notes;

  const RealEstateOfferPayload({
    required this.proposedPrice,
    required this.paymentMethod,
    this.notes,
  });
}

/// Bottom sheet for submitting a structured real estate price offer.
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
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _priceController;
  final _notesController = TextEditingController();
  String _paymentMethod = 'CASH';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _priceController = TextEditingController(
      text: widget.initialPrice != null && widget.initialPrice! > 0
          ? widget.initialPrice!.toStringAsFixed(0)
          : '',
    );
  }

  @override
  void dispose() {
    _priceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final price = double.tryParse(_priceController.text.replaceAll(',', '').trim());
    if (price == null || price <= 0) return;

    setState(() => _submitting = true);
    final ok = await widget.onSubmit(
      RealEstateOfferPayload(
        proposedPrice: price,
        paymentMethod: _paymentMethod,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      ),
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md + bottomInset,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isArabic ? 'تقديم عرض سعر' : 'Submit Price Offer',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: DealOneTokens.textPrimaryOf(context),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _priceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: isArabic
                    ? 'السعر المقترح (${widget.currency})'
                    : 'Proposed Price (${widget.currency})',
                border: OutlineInputBorder(borderRadius: AppRadii.md),
              ),
              validator: (val) {
                final parsed = double.tryParse((val ?? '').replaceAll(',', '').trim());
                if (parsed == null || parsed <= 0) {
                  return isArabic ? 'أدخل سعراً صحيحاً' : 'Enter a valid price';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    selected: _paymentMethod == 'CASH',
                    onSelected: (_) => setState(() => _paymentMethod = 'CASH'),
                    label: Text(
                      isArabic ? 'كاش' : 'Cash',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: ChoiceChip(
                    selected: _paymentMethod == 'INSTALLMENT',
                    onSelected: (_) => setState(() => _paymentMethod = 'INSTALLMENT'),
                    label: Text(
                      isArabic ? 'تقسيط' : 'Installment',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _notesController,
              maxLines: 2,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: isArabic ? 'ملاحظة (اختياري)' : 'Notes (optional)',
                border: OutlineInputBorder(borderRadius: AppRadii.md),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(isArabic ? 'إرسال العرض' : 'Send Offer'),
            ),
          ],
        ),
      ),
    );
  }
}
