import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/appliances_decor/presentation/screens/appliances_orders_screen.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/application/providers/seller_center_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';

/// Dedicated Appliances & Decor Product Editor.
/// Strictly isolated from Real Estate property fields (no bedrooms/bathrooms/
/// floor/viewings). Edits commerce product fields: title, description, price,
/// availableQuantity, brand, warranty, condition, and publication status.
class AppliancesEditProductPage extends ConsumerStatefulWidget {
  final String listingId;
  final bool submitAfterSave;

  const AppliancesEditProductPage({
    super.key,
    required this.listingId,
    this.submitAfterSave = false,
  });

  @override
  ConsumerState<AppliancesEditProductPage> createState() =>
      _AppliancesEditProductPageState();
}

class _AppliancesEditProductPageState
    extends ConsumerState<AppliancesEditProductPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _warrantyCtrl = TextEditingController();
  final _skuCtrl = TextEditingController();

  bool _initialized = false;
  bool _isSaving = false;
  bool _isActiveStatus = true;
  bool _initialIsActiveStatus = true;
  String _condition = 'new';

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _qtyCtrl.dispose();
    _brandCtrl.dispose();
    _warrantyCtrl.dispose();
    _skuCtrl.dispose();
    super.dispose();
  }

  String _normalizeCondition(String? raw) {
    final v = (raw ?? '').trim().toLowerCase();
    if (v == 'pre_owned' || v == 'used' || v.contains('مستعمل')) {
      return 'pre_owned';
    }
    return 'new';
  }

  void _populateOnce(SellerListingDetailEntity detail) {
    if (_initialized) return;
    _initialized = true;
    final ad = detail.listing;
    final attrs = detail.attributes;
    _titleCtrl.text = ad.title;
    _descCtrl.text = ad.description ?? '';
    _priceCtrl.text = ad.price.toStringAsFixed(0);
    _qtyCtrl.text = (ad.availableQuantity ?? 1).toString();
    _brandCtrl.text = attrs['brand']?.toString() ?? '';
    _warrantyCtrl.text = attrs['warranty']?.toString() ?? '';
    _skuCtrl.text = attrs['sku']?.toString() ?? '';
    _condition = _normalizeCondition(attrs['condition']?.toString());
    _isActiveStatus = ad.publicationStatus == 'published';
    _initialIsActiveStatus = _isActiveStatus;
  }

  Future<void> _save(SellerListingDetailEntity detail) async {
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) return;
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final price = double.tryParse(_priceCtrl.text.trim());
    final qty = int.tryParse(_qtyCtrl.text.trim());
    if (price == null || price < 0 || qty == null || qty < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'يرجى إدخال سعر وكمية صالحة'
                : 'Please enter a valid price and quantity',
          ),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(sellerCenterRepositoryProvider);
      final updatedAttrs = Map<String, dynamic>.from(detail.attributes);
      if (_brandCtrl.text.trim().isNotEmpty) {
        updatedAttrs['brand'] = _brandCtrl.text.trim();
      }
      if (_warrantyCtrl.text.trim().isNotEmpty) {
        updatedAttrs['warranty'] = _warrantyCtrl.text.trim();
      }
      if (_skuCtrl.text.trim().isNotEmpty) {
        updatedAttrs['sku'] = _skuCtrl.text.trim();
      }
      updatedAttrs['condition'] = _condition;

      await repo.updateListingDetails(
        widget.listingId,
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        price: price,
        availableQuantity: qty,
        attributes: updatedAttrs,
      );

      await ref.read(apiClientProvider).patch(
        '/seller-center/commerce/products/${widget.listingId}/pricing-stock',
        data: {'price': price, 'availableQuantity': qty},
      );

      if (_isActiveStatus != _initialIsActiveStatus) {
        await repo.updateListingPublicationStatus(
          widget.listingId,
          _isActiveStatus ? 'published' : 'hidden',
        );
      }

      if (widget.submitAfterSave) {
        await repo.submitListingForModeration(widget.listingId);
      }

      ref.invalidate(sellerListingDetailProvider(widget.listingId));
      ref.invalidate(
        myAdsDepartmentControllerProvider(kHomeAppliancesDepartmentSlug),
      );
      ref.invalidate(myAdsDepartmentControllerProvider(null));
      ref.invalidate(sellerCommerceDashboardProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم حفظ تعديلات المنتج بنجاح'
                : 'Product updated successfully',
          ),
          backgroundColor: DealOneTokens.successGreen,
        ),
      );
      context.pop(true);
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorPresenter.present(err, isArabic: isArabic).message),
          backgroundColor: DealOneTokens.dangerRed,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final detailAsync = ref.watch(sellerListingDetailProvider(widget.listingId));

    return Scaffold(
      key: const Key('appliances_edit_product_page'),
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        foregroundColor: DealOneTokens.textPrimaryOf(context),
        elevation: 0,
        title: Text(
          isArabic ? 'تعديل منتج أجهزة وديكور' : 'Edit Appliance / Decor Product',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  ErrorPresenter.present(err, isArabic: isArabic).message,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => ref.invalidate(
                    sellerListingDetailProvider(widget.listingId),
                  ),
                  child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (detail) {
          _populateOnce(detail);
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                TextFormField(
                  controller: _titleCtrl,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'اسم المنتج' : 'Product Title',
                    border: const OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().length < 3)
                      ? (isArabic ? 'أدخل اسماً صالحاً' : 'Enter a valid title')
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'وصف المنتج' : 'Description',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: isArabic ? 'السعر (ج.م)' : 'Price (EGP)',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) =>
                            (double.tryParse((v ?? '').trim()) == null)
                            ? (isArabic ? 'سعر غير صالح' : 'Invalid price')
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _qtyCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: isArabic ? 'الكمية بالمخزون' : 'Stock Qty',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) =>
                            (int.tryParse((v ?? '').trim()) == null)
                            ? (isArabic ? 'كمية غير صالحة' : 'Invalid qty')
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _brandCtrl,
                        decoration: InputDecoration(
                          labelText: isArabic ? 'العلامة التجارية' : 'Brand',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _warrantyCtrl,
                        decoration: InputDecoration(
                          labelText: isArabic ? 'الضمان' : 'Warranty',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _skuCtrl,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'كود المنتج (SKU)' : 'Product SKU',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _normalizeCondition(_condition),
                  decoration: InputDecoration(
                    labelText: isArabic ? 'حالة المنتج' : 'Condition',
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'new',
                      child: Text(isArabic ? 'جديد' : 'New'),
                    ),
                    DropdownMenuItem(
                      value: 'pre_owned',
                      child: Text(isArabic ? 'مستعمل بحالة ممتازة' : 'Pre-Owned'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _condition = v);
                  },
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    isArabic ? 'المنتج منشور ومتاح للعرض' : 'Published & Visible',
                  ),
                  value: _isActiveStatus,
                  onChanged: (v) => setState(() => _isActiveStatus = v),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  key: const Key('appliances_edit_save_button'),
                  onPressed: _isSaving ? null : () => _save(detail),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(
                    isArabic ? 'حفظ التعديلات' : 'Save Changes',
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
