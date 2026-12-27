import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/loading/deal_one_shimmer.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/appliances_decor/presentation/screens/appliances_orders_screen.dart';
import 'package:market_space/features/media/presentation/providers/media_upload_provider.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/application/providers/seller_center_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';

class _EditableMediaItem {
  final String id;
  final String? storageKey;
  final String? publicUrl;
  final String? localPath;
  final MediaUploadStatus status;
  final double progress;
  final String? errorMessage;

  const _EditableMediaItem({
    required this.id,
    this.storageKey,
    this.publicUrl,
    this.localPath,
    this.status = MediaUploadStatus.done,
    this.progress = 1.0,
    this.errorMessage,
  });

  bool get isUploaded =>
      status == MediaUploadStatus.done &&
      storageKey != null &&
      storageKey!.isNotEmpty;
}

class _EditableSpecRow {
  final TextEditingController keyCtrl;
  final TextEditingController valueCtrl;

  _EditableSpecRow(String key, String value)
      : keyCtrl = TextEditingController(text: key),
        valueCtrl = TextEditingController(text: value);

  void dispose() {
    keyCtrl.dispose();
    valueCtrl.dispose();
  }
}

/// Complete Appliances & Decor Product Editor.
/// Strictly isolated from Real Estate property fields.
/// Covers Basic Info, Product Gallery, Pricing & Offers, Inventory,
/// Dynamic Specifications, and Additional Info (Warranty & Delivery).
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
  static const _dedicatedAttrKeys = {
    'brand',
    'warranty',
    'sku',
    'condition',
    'salePrice',
    'sale_price',
    'discountPercentage',
    'discount_percentage',
    'offerStartDate',
    'offer_start_date',
    'offerExpiryDate',
    'offer_expiry_date',
    'lowStockThreshold',
    'low_stock_threshold',
    'deliveryInfo',
    'delivery_info',
  };

  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  // 1. Basic Info
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _skuCtrl = TextEditingController();

  // 3. Pricing
  final _priceCtrl = TextEditingController();
  final _salePriceCtrl = TextEditingController();
  final _discountCtrl = TextEditingController();
  DateTime? _offerStartDate;
  DateTime? _offerExpiryDate;

  // 4. Inventory
  final _qtyCtrl = TextEditingController();
  final _lowStockCtrl = TextEditingController();

  // 6. Additional Info
  final _warrantyCtrl = TextEditingController();
  final _deliveryCtrl = TextEditingController();

  // 2. Gallery & 5. Specs
  List<_EditableMediaItem> _mediaItems = [];
  final List<_EditableSpecRow> _specRows = [];

  bool _initialized = false;
  bool _isSaving = false;
  bool _isActiveStatus = true;
  bool _initialIsActiveStatus = true;
  String _condition = 'new';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(mediaUploadProvider.notifier).reset();
      }
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _brandCtrl.dispose();
    _skuCtrl.dispose();
    _priceCtrl.dispose();
    _salePriceCtrl.dispose();
    _discountCtrl.dispose();
    _qtyCtrl.dispose();
    _lowStockCtrl.dispose();
    _warrantyCtrl.dispose();
    _deliveryCtrl.dispose();
    for (final row in _specRows) {
      row.dispose();
    }
    super.dispose();
  }

  String _normalizeCondition(String? raw) {
    final v = (raw ?? '').trim().toLowerCase();
    if (v == 'pre_owned' || v == 'used' || v.contains('مستعمل')) {
      return 'pre_owned';
    }
    return 'new';
  }

  DateTime? _parseDate(dynamic raw) {
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString());
  }

  void _populateOnce(SellerListingDetailEntity detail) {
    if (_initialized) return;
    _initialized = true;
    final ad = detail.listing;
    final attrs = detail.attributes;

    _titleCtrl.text = ad.title;
    _descCtrl.text = ad.description ?? '';
    _priceCtrl.text = ad.price.toStringAsFixed(0);
    _qtyCtrl.text = (ad.availableQuantity ?? detail.availableQuantity).toString();
    _brandCtrl.text = attrs['brand']?.toString() ?? '';
    _warrantyCtrl.text = attrs['warranty']?.toString() ?? '';
    _skuCtrl.text = attrs['sku']?.toString() ?? '';
    _deliveryCtrl.text =
        (attrs['deliveryInfo'] ?? attrs['delivery_info'])?.toString() ?? '';
    _condition = _normalizeCondition(attrs['condition']?.toString());
    _isActiveStatus = ad.publicationStatus == 'published';
    _initialIsActiveStatus = _isActiveStatus;

    final salePrice = attrs['salePrice'] ?? attrs['sale_price'];
    if (salePrice != null && salePrice.toString().isNotEmpty) {
      _salePriceCtrl.text = salePrice.toString();
    }
    final discount =
        attrs['discountPercentage'] ?? attrs['discount_percentage'];
    if (discount != null && discount.toString().isNotEmpty) {
      _discountCtrl.text = discount.toString();
    }
    _offerStartDate =
        _parseDate(attrs['offerStartDate'] ?? attrs['offer_start_date']);
    _offerExpiryDate =
        _parseDate(attrs['offerExpiryDate'] ?? attrs['offer_expiry_date']);

    final lowStock =
        attrs['lowStockThreshold'] ?? attrs['low_stock_threshold'] ?? 5;
    _lowStockCtrl.text = lowStock.toString();

    final existingMedia = detail.media
        .where((m) => m.mediaType == 'image' && m.storageKey.isNotEmpty)
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    _mediaItems = existingMedia
        .map(
          (m) => _EditableMediaItem(
            id: m.id.isNotEmpty ? m.id : m.storageKey,
            storageKey: m.storageKey,
            publicUrl: m.publicUrl,
            status: MediaUploadStatus.done,
            progress: 1.0,
          ),
        )
        .toList();

    for (final entry in attrs.entries) {
      if (_dedicatedAttrKeys.contains(entry.key)) continue;
      if (entry.value == null) continue;
      if (entry.value is Map || entry.value is List) continue;
      _specRows.add(_EditableSpecRow(entry.key, entry.value.toString()));
    }
  }

  void _syncUploadState(MediaUploadState uploadState) {
    final existingDone = _mediaItems.where((m) => m.localPath == null).toList();
    final uploadedEntries = uploadState.items.map(
      (u) => _EditableMediaItem(
        id: u.id,
        storageKey: u.storageKey,
        localPath: u.localPath,
        status: u.status,
        progress: u.progress,
        errorMessage: u.errorMessage,
      ),
    );
    _mediaItems = [...existingDone, ...uploadedEntries];
  }

  Future<void> _pickAndUploadImages(bool isArabic) async {
    try {
      final picked = await _picker.pickMultiImage(imageQuality: 85);
      if (picked.isEmpty) return;
      if (_mediaItems.length + picked.length > 10) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'الحد الأقصى 10 صور للمنتج'
                  : 'Maximum 10 images allowed per product',
            ),
            backgroundColor: DealOneTokens.dangerRed,
          ),
        );
        return;
      }
      await ref.read(mediaUploadProvider.notifier).addImages(picked);
      if (mounted) {
        setState(() {
          _syncUploadState(ref.read(mediaUploadProvider));
        });
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تعذر الوصول للصور: ${e.message ?? "يرجى التحقق من الأذونات"}'
                : 'Unable to access photos: ${e.message ?? "Check permissions"}',
          ),
          backgroundColor: DealOneTokens.dangerRed,
        ),
      );
    }
  }

  void _setAsPrimary(int index) {
    if (index <= 0 || index >= _mediaItems.length) return;
    setState(() {
      final item = _mediaItems.removeAt(index);
      _mediaItems.insert(0, item);
    });
  }

  void _removeMediaAt(int index) {
    if (index < 0 || index >= _mediaItems.length) return;
    final removed = _mediaItems[index];
    setState(() {
      _mediaItems.removeAt(index);
    });
    if (removed.localPath != null) {
      ref.read(mediaUploadProvider.notifier).removeItem(removed.id);
    }
  }

  void _onSalePriceChanged(String raw) {
    final base = double.tryParse(_priceCtrl.text.trim());
    final sale = double.tryParse(raw.trim());
    if (base != null && base > 0 && sale != null && sale > 0 && sale < base) {
      final pct = ((base - sale) / base * 100).round();
      _discountCtrl.text = pct.toString();
    } else if (raw.trim().isEmpty) {
      _discountCtrl.clear();
    }
  }

  void _onDiscountChanged(String raw) {
    final base = double.tryParse(_priceCtrl.text.trim());
    final pct = double.tryParse(raw.trim());
    if (base != null && base > 0 && pct != null && pct > 0 && pct < 100) {
      final sale = base * (1 - pct / 100);
      _salePriceCtrl.text = sale.toStringAsFixed(0);
    } else if (raw.trim().isEmpty) {
      _salePriceCtrl.clear();
    }
  }

  Future<void> _pickDate({
    required bool isStart,
    required bool isArabic,
  }) async {
    final now = DateTime.now();
    final initial = isStart
        ? (_offerStartDate ?? now)
        : (_offerExpiryDate ?? (_offerStartDate ?? now).add(const Duration(days: 7)));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _offerStartDate = picked;
      } else {
        _offerExpiryDate = picked;
      }
    });
  }

  String _formatDate(DateTime? dt, bool isArabic) {
    if (dt == null) return isArabic ? 'غير محدد' : 'Not set';
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  Future<void> _save(SellerListingDetailEntity detail) async {
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) return;
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    final uploading = _mediaItems.any(
      (m) => m.status == MediaUploadStatus.uploading,
    );
    if (uploading) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'يرجى الانتظار حتى انتهاء رفع الصور'
                : 'Please wait until image uploads finish',
          ),
        ),
      );
      return;
    }

    final price = double.tryParse(_priceCtrl.text.trim());
    final qty = int.tryParse(_qtyCtrl.text.trim());
    final lowStock = int.tryParse(_lowStockCtrl.text.trim()) ?? 5;
    final salePrice = _salePriceCtrl.text.trim().isEmpty
        ? null
        : double.tryParse(_salePriceCtrl.text.trim());
    final discountPct = _discountCtrl.text.trim().isEmpty
        ? null
        : double.tryParse(_discountCtrl.text.trim());

    if (price == null || price < 0 || qty == null || qty < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'يرجى إدخال سعر وكمية صالحة'
                : 'Please enter a valid price and quantity',
          ),
          backgroundColor: DealOneTokens.dangerRed,
        ),
      );
      return;
    }
    if (salePrice != null && (salePrice < 0 || salePrice >= price)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'سعر العرض يجب أن يكون أقل من السعر الأساسي وأكبر من صفر'
                : 'Sale price must be less than base price and non-negative',
          ),
          backgroundColor: DealOneTokens.dangerRed,
        ),
      );
      return;
    }
    if (discountPct != null && (discountPct < 0 || discountPct >= 100)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'نسبة الخصم يجب أن تكون بين 0 و 99%'
                : 'Discount percentage must be between 0 and 99%',
          ),
          backgroundColor: DealOneTokens.dangerRed,
        ),
      );
      return;
    }
    if (_offerStartDate != null &&
        _offerExpiryDate != null &&
        _offerExpiryDate!.isBefore(_offerStartDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تاريخ انتهاء العرض يجب أن يكون بعد تاريخ البداية'
                : 'Offer expiry date must be after start date',
          ),
          backgroundColor: DealOneTokens.dangerRed,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(sellerCenterRepositoryProvider);

      // Preserve all non-scalar attributes (e.g., nested maps/lists) so nothing is lost
      final updatedAttrs = <String, dynamic>{};
      for (final entry in detail.attributes.entries) {
        if (entry.value is Map || entry.value is List) {
          updatedAttrs[entry.key] = entry.value;
        }
      }

      // Dedicated commerce attributes
      if (_brandCtrl.text.trim().isNotEmpty) {
        updatedAttrs['brand'] = _brandCtrl.text.trim();
      }
      if (_warrantyCtrl.text.trim().isNotEmpty) {
        updatedAttrs['warranty'] = _warrantyCtrl.text.trim();
      }
      if (_skuCtrl.text.trim().isNotEmpty) {
        updatedAttrs['sku'] = _skuCtrl.text.trim();
      }
      if (_deliveryCtrl.text.trim().isNotEmpty) {
        updatedAttrs['deliveryInfo'] = _deliveryCtrl.text.trim();
      }
      updatedAttrs['condition'] = _condition;
      updatedAttrs['lowStockThreshold'] = lowStock < 0 ? 0 : lowStock;

      if (salePrice != null) {
        updatedAttrs['salePrice'] = salePrice;
      }
      if (discountPct != null) {
        updatedAttrs['discountPercentage'] = discountPct;
      }
      if (_offerStartDate != null) {
        updatedAttrs['offerStartDate'] = _offerStartDate!.toIso8601String();
      }
      if (_offerExpiryDate != null) {
        updatedAttrs['offerExpiryDate'] = _offerExpiryDate!.toIso8601String();
      }

      // Dynamic specification rows
      for (final row in _specRows) {
        final k = row.keyCtrl.text.trim();
        final v = row.valueCtrl.text.trim();
        if (k.isNotEmpty && v.isNotEmpty && !_dedicatedAttrKeys.contains(k)) {
          updatedAttrs[k] = v;
        }
      }

      final uploadedKeys = _mediaItems
          .where((m) => m.isUploaded)
          .map((m) => m.storageKey!)
          .toList();

      await repo.updateListingDetails(
        widget.listingId,
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        price: price,
        availableQuantity: qty,
        mediaKeys: uploadedKeys.isNotEmpty ? uploadedKeys : null,
        attributes: updatedAttrs,
      );

      await ref.read(apiClientProvider).patch(
        '/seller-center/commerce/products/${widget.listingId}/pricing-stock',
        data: {
          'price': price,
          'availableQuantity': qty,
          if (salePrice != null) 'salePrice': salePrice,
          if (discountPct != null) 'discountPercentage': discountPct,
          'lowStockThreshold': lowStock < 0 ? 0 : lowStock,
          if (_offerStartDate != null)
            'offerStartDate': _offerStartDate!.toIso8601String(),
          if (_offerExpiryDate != null)
            'offerExpiryDate': _offerExpiryDate!.toIso8601String(),
        },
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

      ref.read(mediaUploadProvider.notifier).reset();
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

  Widget _sectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFFF59E0B)),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: DealOneTokens.textPrimaryOf(context),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final detailAsync = ref.watch(sellerListingDetailProvider(widget.listingId));
    final uploadState = ref.watch(mediaUploadProvider);

    if (_initialized && uploadState.items.isNotEmpty) {
      _syncUploadState(uploadState);
    }

    final qty = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
    final lowThresh = int.tryParse(_lowStockCtrl.text.trim()) ?? 5;
    final stockLabel = qty <= 0
        ? (isArabic ? 'نفد المخزون' : 'Out of Stock')
        : (qty <= lowThresh
            ? (isArabic ? 'مخزون منخفض' : 'Low Stock')
            : (isArabic ? 'متوفر بالمخزون' : 'In Stock'));
    final stockColor = qty <= 0
        ? DealOneTokens.dangerRed
        : (qty <= lowThresh ? Colors.amber : DealOneTokens.successGreen);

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
        loading: () => DealOneShimmer(
          baseColor: const Color(0xFF23272D),
          highlightColor: const Color(0xFF323841),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            physics: const NeverScrollableScrollPhysics(),
            children: [
              ...List.generate(
                3,
                (_) => Container(
                  height: 54,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF262B31),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 116,
                child: Row(
                  children: List.generate(
                    3,
                    (_) => Expanded(
                      child: Container(
                        margin: const EdgeInsetsDirectional.only(end: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF262B31),
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              ...List.generate(
                3,
                (_) => Container(
                  height: 54,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF262B31),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
              children: [
                // ── 1. Basic Information ─────────────────────────────
                _sectionHeader(
                  isArabic ? 'المعلومات الأساسية' : 'Basic Information',
                  Icons.inventory_2_outlined,
                ),
                if ((detail.listing.categorySlug ?? '').isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Chip(
                        avatar: const Icon(Icons.category_outlined, size: 16),
                        label: Text(detail.listing.categorySlug!),
                      ),
                    ),
                  ),
                TextFormField(
                  controller: _titleCtrl,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'اسم المنتج' : 'Product Name',
                    border: const OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().length < 3)
                      ? (isArabic ? 'أدخل اسماً صالحاً' : 'Enter a valid name')
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'وصف المنتج' : 'Description',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _brandCtrl,
                        decoration: InputDecoration(
                          labelText: isArabic ? 'الماركة' : 'Brand',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _skuCtrl,
                        decoration: InputDecoration(
                          labelText: isArabic ? 'رمز المنتج (SKU)' : 'SKU',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _isActiveStatus,
                  onChanged: (v) => setState(() => _isActiveStatus = v),
                  title: Text(
                    isArabic ? 'نشر المنتج للعملاء' : 'Published to buyers',
                  ),
                  subtitle: Text(
                    _isActiveStatus
                        ? (isArabic ? 'نشط ومرئي في المتجر' : 'Active & visible')
                        : (isArabic ? 'مخفي مؤقتاً' : 'Hidden'),
                  ),
                ),

                // ── 2. Product Gallery ───────────────────────────────
                _sectionHeader(
                  isArabic ? 'معرض صور المنتج' : 'Product Gallery',
                  Icons.photo_library_outlined,
                ),
                SizedBox(
                  height: 124,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _mediaItems.length + 1,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      if (index == _mediaItems.length) {
                        return InkWell(
                          onTap: () => _pickAndUploadImages(isArabic),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 108,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFF59E0B).withValues(
                                  alpha: 0.6,
                                ),
                              ),
                              color: DealOneTokens.cardSurfaceOf(context),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_a_photo_outlined,
                                  color: const Color(0xFFF59E0B),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  isArabic ? 'إضافة صور' : 'Add Photos',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      final item = _mediaItems[index];
                      return Stack(
                        children: [
                          Container(
                            width: 108,
                            height: 124,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: index == 0
                                    ? const Color(0xFFF59E0B)
                                    : Colors.white24,
                                width: index == 0 ? 2 : 1,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: item.localPath != null
                                ? Image.file(
                                    File(item.localPath!),
                                    fit: BoxFit.cover,
                                  )
                                : (item.publicUrl != null &&
                                        item.publicUrl!.isNotEmpty)
                                    ? Image.network(
                                        item.publicUrl!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => const Icon(
                                          Icons.broken_image_outlined,
                                        ),
                                      )
                                    : const Icon(Icons.image_outlined),
                          ),
                          if (index == 0)
                            Positioned(
                              bottom: 4,
                              left: 4,
                              right: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 2,
                                  horizontal: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.72),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  isArabic ? 'الرئيسية' : 'Primary',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.amber,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            )
                          else
                            Positioned(
                              bottom: 4,
                              left: 4,
                              child: InkWell(
                                onTap: () => _setAsPrimary(index),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.7),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.star_outline_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: InkWell(
                              onTap: () => _removeMediaAt(index),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.72),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          if (item.status == MediaUploadStatus.uploading)
                            Positioned.fill(
                              child: Container(
                                color: Colors.black45,
                                child: Center(
                                  child: CircularProgressIndicator(
                                    value: item.progress > 0
                                        ? item.progress
                                        : null,
                                    strokeWidth: 2.5,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),

                // ── 3. Pricing & Offers ──────────────────────────────
                _sectionHeader(
                  isArabic ? 'التسعير والعروض' : 'Pricing & Offers',
                  Icons.sell_outlined,
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: isArabic
                              ? 'السعر الأساسي (ج.م)'
                              : 'Base Price (EGP)',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) {
                          final n = double.tryParse((v ?? '').trim());
                          if (n == null || n < 0) {
                            return isArabic ? 'سعر غير صالح' : 'Invalid price';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _salePriceCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: _onSalePriceChanged,
                        decoration: InputDecoration(
                          labelText: isArabic
                              ? 'سعر العرض (اختياري)'
                              : 'Sale Price (optional)',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _discountCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: _onDiscountChanged,
                  decoration: InputDecoration(
                    labelText: isArabic
                        ? 'نسبة الخصم % (اختياري)'
                        : 'Discount % (optional)',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _pickDate(isStart: true, isArabic: isArabic),
                        icon: const Icon(Icons.event_outlined, size: 16),
                        label: Text(
                          '${isArabic ? "بداية العرض" : "Start"}: ${_formatDate(_offerStartDate, isArabic)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _pickDate(isStart: false, isArabic: isArabic),
                        icon: const Icon(Icons.event_busy_outlined, size: 16),
                        label: Text(
                          '${isArabic ? "انتهاء العرض" : "Expiry"}: ${_formatDate(_offerExpiryDate, isArabic)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),

                // ── 4. Inventory ─────────────────────────────────────
                _sectionHeader(
                  isArabic ? 'المخزون' : 'Inventory',
                  Icons.warehouse_outlined,
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _qtyCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: isArabic
                              ? 'الكمية المتاحة'
                              : 'Available Quantity',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) {
                          final n = int.tryParse((v ?? '').trim());
                          if (n == null || n < 0) {
                            return isArabic ? 'كمية غير صالحة' : 'Invalid qty';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _lowStockCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: isArabic
                              ? 'حد تنبيه انخفاض المخزون'
                              : 'Low Stock Threshold',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: stockColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: stockColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      stockLabel,
                      style: TextStyle(
                        color: stockColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),

                // ── 5. Product Specifications ────────────────────────
                _sectionHeader(
                  isArabic ? 'المواصفات والخصائص' : 'Product Specifications',
                  Icons.tune_rounded,
                ),
                ..._specRows.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final row = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: row.keyCtrl,
                            decoration: InputDecoration(
                              labelText: isArabic ? 'الخاصية' : 'Attribute',
                              border: const OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: row.valueCtrl,
                            decoration: InputDecoration(
                              labelText: isArabic ? 'القيمة' : 'Value',
                              border: const OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: DealOneTokens.dangerRed,
                          ),
                          onPressed: () {
                            setState(() {
                              _specRows.removeAt(idx).dispose();
                            });
                          },
                        ),
                      ],
                    ),
                  );
                }),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _specRows.add(_EditableSpecRow('', ''));
                      });
                    },
                    icon: const Icon(Icons.add_circle_outline_rounded),
                    label: Text(
                      isArabic ? 'إضافة خاصية جديدة' : 'Add Specification',
                    ),
                  ),
                ),

                // ── 6. Additional Information ────────────────────────
                _sectionHeader(
                  isArabic ? 'معلومات إضافية' : 'Additional Information',
                  Icons.verified_user_outlined,
                ),
                TextFormField(
                  controller: _warrantyCtrl,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'الضمان' : 'Warranty',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _deliveryCtrl,
                  decoration: InputDecoration(
                    labelText: isArabic
                        ? 'معلومات التوصيل والشحن'
                        : 'Delivery Information',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _condition,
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
                      child: Text(isArabic ? 'مستعمل' : 'Pre-owned'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _condition = v);
                  },
                ),

                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _isSaving ? null : () => _save(detail),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(
                    isArabic ? 'حفظ تعديلات المنتج' : 'Save Product Changes',
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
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
