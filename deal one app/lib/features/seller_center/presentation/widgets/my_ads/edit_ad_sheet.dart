import 'package:flutter/material.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';

/// Result returned when the seller saves an advertisement edit.
class EditAdResult {
  final String title;
  final double price;
  final String? description;
  final bool resubmitForReview;

  const EditAdResult({
    required this.title,
    required this.price,
    this.description,
    this.resubmitForReview = false,
  });
}

/// Bottom sheet for editing an existing advertisement via `PATCH /listings/:id`.
/// Preserves existing data and media on the server without forcing recreation.
class EditAdSheet extends StatefulWidget {
  final SellerListingItemEntity ad;
  final bool defaultResubmit;

  const EditAdSheet({
    super.key,
    required this.ad,
    this.defaultResubmit = false,
  });

  @override
  State<EditAdSheet> createState() => _EditAdSheetState();
}

class _EditAdSheetState extends State<EditAdSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _priceController;
  late final TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.ad.title);
    _priceController = TextEditingController(
      text: widget.ad.price == widget.ad.price.roundToDouble()
          ? widget.ad.price.toInt().toString()
          : widget.ad.price.toString(),
    );
    _descriptionController = TextEditingController(
      text: widget.ad.description ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit({required bool resubmit}) {
    if (!_formKey.currentState!.validate()) return;
    final price = double.tryParse(_priceController.text.trim());
    if (price == null || price < 0) return;
    final desc = _descriptionController.text.trim();
    Navigator.of(context).pop(
      EditAdResult(
        title: _titleController.text.trim(),
        price: price,
        description: desc.isEmpty ? null : desc,
        resubmitForReview: resubmit,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final canResubmit = widget.ad.isDraft || widget.ad.isRejected;

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.md,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: DealOneTokens.cardBorderOf(context),
                    borderRadius: AppRadii.full,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                isArabic ? 'تعديل الإعلان' : 'Edit Advertisement',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: DealOneTokens.textPrimaryOf(context),
                ),
              ),
              if (widget.ad.isPublished) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: DealOneTokens.amberWarm.withValues(alpha: 0.12),
                    borderRadius: AppRadii.md,
                    border: Border.all(
                      color: DealOneTokens.amberWarm.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: DealOneTokens.amberWarm,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isArabic
                              ? 'تعديل إعلان منشور سيعيده تلقائياً للمراجعة من الإدارة قبل إعادة ظهوره للعامة.'
                              : 'Editing a published ad will automatically send it back for admin review before public visibility.',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: DealOneTokens.textPrimaryOf(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: isArabic ? 'عنوان الإعلان' : 'Advertisement Title',
                  border: const OutlineInputBorder(borderRadius: AppRadii.md),
                ),
                maxLength: 200,
                validator: (v) {
                  if (v == null || v.trim().length < 3) {
                    return isArabic
                        ? 'أدخل عنواناً لا يقل عن 3 أحرف'
                        : 'Enter a title of at least 3 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: isArabic
                      ? 'السعر (${widget.ad.currency})'
                      : 'Price (${widget.ad.currency})',
                  border: const OutlineInputBorder(borderRadius: AppRadii.md),
                ),
                validator: (v) {
                  final parsed = double.tryParse((v ?? '').trim());
                  if (parsed == null || parsed < 0) {
                    return isArabic ? 'أدخل سعراً صحيحاً' : 'Enter a valid price';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: isArabic
                      ? 'الوصف (اختياري — اتركه فارغاً للإبقاء على الوصف الحالي)'
                      : 'Description (optional — leave blank to keep current)',
                  border: const OutlineInputBorder(borderRadius: AppRadii.md),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _submit(resubmit: false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadii.md,
                        ),
                      ),
                      child: Text(
                        isArabic ? 'حفظ التعديلات' : 'Save Changes',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  if (canResubmit) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DealOneTokens.navy,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppRadii.md,
                          ),
                        ),
                        onPressed: () => _submit(resubmit: true),
                        child: Text(
                          isArabic
                              ? 'حفظ وإرسال للمراجعة'
                              : 'Save & Submit',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
