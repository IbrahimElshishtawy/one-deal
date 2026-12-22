import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';

class _SubcategoryOption {
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String? descriptionAr;

  const _SubcategoryOption({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    this.descriptionAr,
  });

  factory _SubcategoryOption.fromJson(Map<String, dynamic> json) {
    return _SubcategoryOption(
      id: (json['id'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      nameAr: (json['nameAr'] ?? json['nameEn'] ?? '').toString(),
      nameEn: (json['nameEn'] ?? '').toString(),
      descriptionAr: json['descriptionAr']?.toString(),
    );
  }
}

class _DynamicCategoryField {
  final String fieldKey;
  final String labelAr;
  final String labelEn;
  final String fieldType; // text, number, boolean, select, multiselect
  final bool isRequired;
  final List<String> options;

  const _DynamicCategoryField({
    required this.fieldKey,
    required this.labelAr,
    required this.labelEn,
    required this.fieldType,
    required this.isRequired,
    required this.options,
  });

  factory _DynamicCategoryField.fromJson(Map<String, dynamic> json) {
    final rules = json['validationRules'] is Map
        ? Map<String, dynamic>.from(json['validationRules'] as Map)
        : const <String, dynamic>{};
    final rawOpts = rules['options'] is List ? rules['options'] as List : const [];
    return _DynamicCategoryField(
      fieldKey: (json['fieldKey'] ?? '').toString(),
      labelAr: (json['labelAr'] ?? json['fieldKey'] ?? '').toString(),
      labelEn: (json['labelEn'] ?? '').toString(),
      fieldType: (json['fieldType'] ?? 'text').toString().toLowerCase(),
      isRequired: json['isRequired'] == true,
      options: rawOpts.map((e) => e.toString()).toList(),
    );
  }
}

class _ProductVariantDraft {
  String color = '';
  String size = '';
  String sku = '';
  double? price;
  int stock = 1;

  _ProductVariantDraft();

  Map<String, dynamic> toJson() => {
    if (color.isNotEmpty) 'color': color,
    if (size.isNotEmpty) 'size': size,
    if (sku.isNotEmpty) 'sku': sku,
    if (price != null) 'price': price,
    'stock': stock,
  };
}

/// Production-grade 8-step Product Creation Wizard for Home Appliances & Decor.
/// Connected directly to live backend `/categories/home-appliances/children`,
/// `/categories/:slug/fields`, and `POST /listings`.
class AppliancesCreateProductWizardPage extends ConsumerStatefulWidget {
  final String? initialListingKind;

  const AppliancesCreateProductWizardPage({
    super.key,
    this.initialListingKind,
  });

  @override
  ConsumerState<AppliancesCreateProductWizardPage> createState() =>
      _AppliancesCreateProductWizardPageState();
}

class _AppliancesCreateProductWizardPageState
    extends ConsumerState<AppliancesCreateProductWizardPage> {
  int _stepIndex = 0;
  bool _isSubmitting = false;

  // Step 1: Product Condition / Listing Type
  String _productType = 'new'; // new | used | refurbished | open_box

  // Step 2: Live Subcategories from Backend
  bool _loadingCategories = true;
  String? _categoriesError;
  List<_SubcategoryOption> _subcategories = const [];
  _SubcategoryOption? _selectedSubcategory;

  // Step 3: Core Product Info
  final _titleCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _colorCtrl = TextEditingController();
  final _originCtrl = TextEditingController();

  // Step 4: Dynamic Category Attributes from Backend
  bool _loadingFields = false;
  List<_DynamicCategoryField> _dynamicFields = const [];
  final Map<String, dynamic> _dynamicValues = {};

  // Step 5: Price, Stock & Variants
  final _priceCtrl = TextEditingController();
  final _originalPriceCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _skuCtrl = TextEditingController();
  final _lowStockCtrl = TextEditingController(text: '3');
  final List<_ProductVariantDraft> _variants = [];

  // Step 6: Warranty & Delivery
  bool _hasWarranty = false;
  final _warrantyDurationCtrl = TextEditingController();
  final _warrantySourceCtrl = TextEditingController();
  bool _deliveryAvailable = true;
  final _deliveryCostCtrl = TextEditingController(text: '0');
  bool _storePickup = true;
  bool _needsInstallation = false;
  final _installationCostCtrl = TextEditingController(text: '0');

  // Step 7: Pre-Owned Details (when _productType != 'new')
  final _usageDurationCtrl = TextEditingController();
  final _defectsCtrl = TextEditingController();
  final _repairsCtrl = TextEditingController();
  final _packagingCtrl = TextEditingController();

  bool get _isPreOwned => _productType != 'new';

  List<String> get _stepTitles => [
    'نوع المنتج',
    'القسم والتصنيف',
    'بيانات المنتج',
    'المواصفات',
    'السعر والمخزون',
    'الضمان والتوصيل',
    if (_isPreOwned) 'حالة المنتج',
    'مراجعة ونشر',
  ];

  @override
  void initState() {
    super.initState();
    _loadSubcategories();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _brandCtrl.dispose();
    _modelCtrl.dispose();
    _descCtrl.dispose();
    _colorCtrl.dispose();
    _originCtrl.dispose();
    _priceCtrl.dispose();
    _originalPriceCtrl.dispose();
    _qtyCtrl.dispose();
    _skuCtrl.dispose();
    _lowStockCtrl.dispose();
    _warrantyDurationCtrl.dispose();
    _warrantySourceCtrl.dispose();
    _deliveryCostCtrl.dispose();
    _installationCostCtrl.dispose();
    _usageDurationCtrl.dispose();
    _defectsCtrl.dispose();
    _repairsCtrl.dispose();
    _packagingCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSubcategories() async {
    setState(() {
      _loadingCategories = true;
      _categoriesError = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final res = await api.get('/categories/home-appliances/children');
      final raw = res.data is Map ? (res.data['data'] ?? res.data) : res.data;
      final itemsRaw = raw is Map && raw['items'] is List
          ? raw['items'] as List
          : (raw is List ? raw : const []);
      final list = itemsRaw
          .whereType<Map>()
          .map((e) => _SubcategoryOption.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      if (!mounted) return;
      setState(() {
        _subcategories = list;
        _loadingCategories = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _categoriesError = e.toString();
        _loadingCategories = false;
      });
    }
  }

  Future<void> _loadDynamicFields(String slug) async {
    setState(() {
      _loadingFields = true;
      _dynamicFields = const [];
      _dynamicValues.clear();
    });
    try {
      final api = ref.read(apiClientProvider);
      final res = await api.get('/categories/$slug/fields');
      final raw = res.data is Map ? (res.data['data'] ?? const []) : res.data;
      final list = (raw is List ? raw : const [])
          .whereType<Map>()
          .map((e) => _DynamicCategoryField.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      if (!mounted) return;
      setState(() {
        _dynamicFields = list;
        _loadingFields = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingFields = false);
    }
  }

  String? _validateCurrentStep() {
    final title = _stepTitles[_stepIndex];
    if (title == 'القسم والتصنيف' && _selectedSubcategory == null) {
      return 'يرجى اختيار التصنيف الفرعي للمنتج';
    }
    if (title == 'بيانات المنتج') {
      if (_titleCtrl.text.trim().length < 10) {
        return 'اسم المنتج يجب أن يكون 10 أحرف على الأقل';
      }
      if (_descCtrl.text.trim().length < 20) {
        return 'وصف المنتج يجب أن يكون 20 حرفاً على الأقل';
      }
    }
    if (title == 'المواصفات') {
      for (final f in _dynamicFields) {
        if (f.isRequired) {
          final v = _dynamicValues[f.fieldKey];
          if (v == null || v.toString().trim().isEmpty) {
            return 'يرجى إدخال الحقل الإلزامي: ${f.labelAr}';
          }
        }
      }
    }
    if (title == 'السعر والمخزون') {
      final price = double.tryParse(_priceCtrl.text.trim());
      if (price == null || price <= 0) {
        return 'يرجى إدخال سعر بيع صحيح أكبر من صفر';
      }
      final qty = int.tryParse(_qtyCtrl.text.trim());
      if (qty == null || qty < 1) {
        return 'الكمية المتاحة يجب أن تكون 1 على الأقل';
      }
    }
    return null;
  }

  void _nextStep() {
    final err = _validateCurrentStep();
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    if (_stepIndex < _stepTitles.length - 1) {
      setState(() => _stepIndex++);
    }
  }

  void _prevStep() {
    if (_stepIndex > 0) {
      setState(() => _stepIndex--);
    }
  }

  Future<void> _submit({required bool saveAsDraft}) async {
    if (_isSubmitting) return;
    if (_selectedSubcategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى اختيار التصنيف الفرعي أولاً')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final api = ref.read(apiClientProvider);
      final price = double.tryParse(_priceCtrl.text.trim()) ?? 0;
      final originalPrice = double.tryParse(_originalPriceCtrl.text.trim());
      final qty = int.tryParse(_qtyCtrl.text.trim()) ?? 1;

      final attributes = <String, dynamic>{
        ..._dynamicValues,
        'condition': _productType,
        if (_brandCtrl.text.trim().isNotEmpty) 'brand': _brandCtrl.text.trim(),
        if (_modelCtrl.text.trim().isNotEmpty) 'model': _modelCtrl.text.trim(),
        if (_colorCtrl.text.trim().isNotEmpty) 'color': _colorCtrl.text.trim(),
        if (_originCtrl.text.trim().isNotEmpty)
          'countryOfOrigin': _originCtrl.text.trim(),
        if (originalPrice != null && originalPrice > price)
          'originalPrice': originalPrice,
        if (_skuCtrl.text.trim().isNotEmpty) 'sku': _skuCtrl.text.trim(),
        'lowStockThreshold': int.tryParse(_lowStockCtrl.text.trim()) ?? 3,
        if (_variants.isNotEmpty)
          'variants': _variants.map((v) => v.toJson()).toList(),
        'hasWarranty': _hasWarranty,
        if (_hasWarranty && _warrantyDurationCtrl.text.trim().isNotEmpty)
          'warrantyDuration': _warrantyDurationCtrl.text.trim(),
        if (_hasWarranty && _warrantySourceCtrl.text.trim().isNotEmpty)
          'warrantySource': _warrantySourceCtrl.text.trim(),
        'deliveryAvailable': _deliveryAvailable,
        'deliveryCost': double.tryParse(_deliveryCostCtrl.text.trim()) ?? 0,
        'storePickup': _storePickup,
        'needsInstallation': _needsInstallation,
        if (_needsInstallation)
          'installationCost':
              double.tryParse(_installationCostCtrl.text.trim()) ?? 0,
        if (_isPreOwned) ...{
          if (_usageDurationCtrl.text.trim().isNotEmpty)
            'usageDuration': _usageDurationCtrl.text.trim(),
          if (_defectsCtrl.text.trim().isNotEmpty)
            'defectsNotes': _defectsCtrl.text.trim(),
          if (_repairsCtrl.text.trim().isNotEmpty)
            'previousRepairs': _repairsCtrl.text.trim(),
          if (_packagingCtrl.text.trim().isNotEmpty)
            'packagingDetails': _packagingCtrl.text.trim(),
        },
      };

      await api.post(
        '/listings',
        data: {
          'categoryId': _selectedSubcategory!.id,
          'cityId': 1,
          'title': _titleCtrl.text.trim(),
          'description': _descCtrl.text.trim(),
          'price': price,
          'availableQuantity': qty,
          'condition': _productType == 'new' ? 'NEW' : 'USED',
          'listingKind': 'sale',
          'saveAsDraft': saveAsDraft,
          'attributes': attributes,
        },
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saveAsDraft
                ? 'تم حفظ المنتج كمسودة بنجاح'
                : 'تم إرسال المنتج للمراجعة بنجاح',
          ),
        ),
      );
      context.go(
        RouteNames.sellerCenterTabFor(
          sectionSlug: 'home-appliances',
          tab: 1,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر حفظ المنتج: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final titles = _stepTitles;
    if (_stepIndex >= titles.length) _stepIndex = titles.length - 1;
    final progress = (_stepIndex + 1) / titles.length;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: DealOneTokens.pageBgOf(context),
        appBar: AppBar(
          title: Text('إضافة منتج — ${titles[_stepIndex]}'),
          elevation: 0,
        ),
        body: SafeArea(
          child: Column(
            children: [
              LinearProgressIndicator(
                value: progress,
                minHeight: 3,
                color: const Color(0xFFF59E0B),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'الخطوة ${_stepIndex + 1} من ${titles.length}',
                      style: TextStyle(
                        color: DealOneTokens.textSecondaryOf(context),
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      titles[_stepIndex],
                      style: TextStyle(
                        color: DealOneTokens.textPrimaryOf(context),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: _buildStepBody(titles[_stepIndex]),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                decoration: BoxDecoration(
                  color: DealOneTokens.cardSurfaceOf(context),
                  border: Border(
                    top: BorderSide(color: DealOneTokens.cardBorderOf(context)),
                  ),
                ),
                child: Row(
                  children: [
                    if (_stepIndex > 0)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isSubmitting ? null : _prevStep,
                          child: const Text('السابق'),
                        ),
                      ),
                    if (_stepIndex > 0) const SizedBox(width: 10),
                    if (_stepIndex < titles.length - 1)
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: _nextStep,
                          child: const Text('التالي'),
                        ),
                      )
                    else ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isSubmitting
                              ? null
                              : () => _submit(saveAsDraft: true),
                          child: const Text('حفظ كمسودة'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: _isSubmitting
                              ? null
                              : () => _submit(saveAsDraft: false),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('إرسال للمراجعة'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepBody(String stepTitle) {
    switch (stepTitle) {
      case 'نوع المنتج':
        return _buildStep1Type();
      case 'القسم والتصنيف':
        return _buildStep2Category();
      case 'بيانات المنتج':
        return _buildStep3BasicInfo();
      case 'المواصفات':
        return _buildStep4DynamicAttributes();
      case 'السعر والمخزون':
        return _buildStep5PricingStock();
      case 'الضمان والتوصيل':
        return _buildStep6WarrantyDelivery();
      case 'حالة المنتج':
        return _buildStep7PreOwned();
      default:
        return _buildStep8Review();
    }
  }

  Widget _buildStep1Type() {
    final options = [
      ('new', 'منتج جديد', 'جديد بالكرتونة ولم يُستخدم من قبل', Icons.new_releases_outlined),
      ('used', 'منتج مستعمل', 'استعمال شخصي بحالة واضحة وموصوفة', Icons.recycling_rounded),
      ('refurbished', 'منتج مجدد', 'تم تجديده وفحصه وإعادة تجهيزه', Icons.build_circle_outlined),
      ('open_box', 'مفتوح العلبة', 'تم فتح العبوة فقط دون استخدام فعلي', Icons.inventory_2_outlined),
    ];
    return Column(
      children: options.map((opt) {
        final (val, title, sub, icon) = opt;
        final selected = _productType == val;
        return GestureDetector(
          onTap: () => setState(() => _productType = val),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: DealOneTokens.cardSurfaceOf(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected
                    ? const Color(0xFFF59E0B)
                    : DealOneTokens.cardBorderOf(context),
                width: selected ? 1.8 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: selected
                      ? const Color(0xFFF59E0B)
                      : DealOneTokens.textSecondaryOf(context),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: DealOneTokens.textPrimaryOf(context),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sub,
                        style: TextStyle(
                          color: DealOneTokens.textSecondaryOf(context),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  const Icon(Icons.check_circle, color: Color(0xFFF59E0B)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStep2Category() {
    if (_loadingCategories) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_categoriesError != null) {
      return Column(
        children: [
          Text(_categoriesError!, style: const TextStyle(color: Colors.redAccent)),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _loadSubcategories,
            child: const Text('إعادة المحاولة'),
          ),
        ],
      );
    }
    return Column(
      children: _subcategories.map((cat) {
        final selected = _selectedSubcategory?.id == cat.id;
        return GestureDetector(
          onTap: () {
            setState(() => _selectedSubcategory = cat);
            _loadDynamicFields(cat.slug);
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: DealOneTokens.cardSurfaceOf(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected
                    ? const Color(0xFFF59E0B)
                    : DealOneTokens.cardBorderOf(context),
                width: selected ? 1.8 : 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cat.nameAr,
                        style: TextStyle(
                          color: DealOneTokens.textPrimaryOf(context),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (cat.descriptionAr != null &&
                          cat.descriptionAr!.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          cat.descriptionAr!,
                          style: TextStyle(
                            color: DealOneTokens.textSecondaryOf(context),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (selected)
                  const Icon(Icons.check_circle, color: Color(0xFFF59E0B)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStep3BasicInfo() {
    return Column(
      children: [
        _field(_titleCtrl, 'اسم المنتج (10 أحرف على الأقل) *'),
        _field(_brandCtrl, 'الماركة (مثال: Sharp, Samsung, IKEA)'),
        _field(_modelCtrl, 'الموديل'),
        _field(_colorCtrl, 'اللون'),
        _field(_originCtrl, 'بلد المنشأ (اختياري)'),
        _field(
          _descCtrl,
          'وصف تفصيلي للمنتج (20 حرفاً على الأقل) *',
          maxLines: 4,
        ),
      ],
    );
  }

  Widget _buildStep4DynamicAttributes() {
    if (_loadingFields) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_dynamicFields.isEmpty) {
      return Text(
        'لا توجد مواصفات إضافية مطلوبة لهذا التصنيف. يمكنك المتابعة للخطوة التالية.',
        style: TextStyle(color: DealOneTokens.textSecondaryOf(context)),
      );
    }
    return Column(
      children: _dynamicFields.map((f) {
        final label = f.isRequired ? '${f.labelAr} *' : f.labelAr;
        if (f.fieldType == 'boolean') {
          return SwitchListTile(
            title: Text(label),
            value: _dynamicValues[f.fieldKey] == true,
            onChanged: (v) => setState(() => _dynamicValues[f.fieldKey] = v),
          );
        }
        if (f.fieldType == 'select' && f.options.isNotEmpty) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DropdownButtonFormField<String>(
              initialValue: _dynamicValues[f.fieldKey]?.toString(),
              decoration: InputDecoration(
                labelText: label,
                filled: true,
                fillColor: DealOneTokens.cardSurfaceOf(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: f.options
                  .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                  .toList(),
              onChanged: (v) => setState(() => _dynamicValues[f.fieldKey] = v),
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(
            initialValue: _dynamicValues[f.fieldKey]?.toString() ?? '',
            keyboardType: f.fieldType == 'number'
                ? TextInputType.number
                : TextInputType.text,
            decoration: InputDecoration(
              labelText: label,
              filled: true,
              fillColor: DealOneTokens.cardSurfaceOf(context),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onChanged: (v) => _dynamicValues[f.fieldKey] =
                f.fieldType == 'number' ? num.tryParse(v) ?? v : v,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStep5PricingStock() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _field(_priceCtrl, 'سعر البيع (ج.م) *', isNumber: true),
        _field(_originalPriceCtrl, 'السعر قبل الخصم (اختياري)', isNumber: true),
        _field(_qtyCtrl, 'الكمية المتاحة *', isNumber: true),
        _field(_skuCtrl, 'كود المنتج SKU (اختياري)'),
        _field(_lowStockCtrl, 'الحد الأدنى لتنبيه المخزون', isNumber: true),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'المتغيرات (ألوان / مقاسات)',
              style: TextStyle(
                color: DealOneTokens.textPrimaryOf(context),
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton.icon(
              onPressed: () => setState(() => _variants.add(_ProductVariantDraft())),
              icon: const Icon(Icons.add),
              label: const Text('إضافة متغير'),
            ),
          ],
        ),
        ..._variants.asMap().entries.map((entry) {
          final idx = entry.key;
          final v = entry.value;
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: DealOneTokens.cardSurfaceOf(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: DealOneTokens.cardBorderOf(context)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        initialValue: v.color,
                        decoration: const InputDecoration(labelText: 'اللون'),
                        onChanged: (val) => v.color = val,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        initialValue: v.size,
                        decoration: const InputDecoration(labelText: 'المقاس'),
                        onChanged: (val) => v.size = val,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                      onPressed: () => setState(() => _variants.removeAt(idx)),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        initialValue: v.stock.toString(),
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'المخزون'),
                        onChanged: (val) => v.stock = int.tryParse(val) ?? 1,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        initialValue: v.price?.toString() ?? '',
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'سعر خاص (اختياري)'),
                        onChanged: (val) => v.price = double.tryParse(val),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildStep6WarrantyDelivery() {
    return Column(
      children: [
        SwitchListTile(
          title: const Text('يوجد ضمان'),
          value: _hasWarranty,
          onChanged: (v) => setState(() => _hasWarranty = v),
        ),
        if (_hasWarranty) ...[
          _field(_warrantyDurationCtrl, 'مدة الضمان (مثال: سنتان)'),
          _field(_warrantySourceCtrl, 'مصدر الضمان (الوكيل / المتجر)'),
        ],
        SwitchListTile(
          title: const Text('التوصيل متاح'),
          value: _deliveryAvailable,
          onChanged: (v) => setState(() => _deliveryAvailable = v),
        ),
        if (_deliveryAvailable)
          _field(_deliveryCostCtrl, 'تكلفة التوصيل (ج.م)', isNumber: true),
        SwitchListTile(
          title: const Text('متاح الاستلام من المتجر'),
          value: _storePickup,
          onChanged: (v) => setState(() => _storePickup = v),
        ),
        SwitchListTile(
          title: const Text('يحتاج تركيب'),
          value: _needsInstallation,
          onChanged: (v) => setState(() => _needsInstallation = v),
        ),
        if (_needsInstallation)
          _field(_installationCostCtrl, 'تكلفة التركيب (ج.م)', isNumber: true),
      ],
    );
  }

  Widget _buildStep7PreOwned() {
    return Column(
      children: [
        _field(_usageDurationCtrl, 'مدة الاستخدام (مثال: 6 أشهر)'),
        _field(_defectsCtrl, 'الخدوش أو العيوب إن وجدت', maxLines: 3),
        _field(_repairsCtrl, 'الإصلاحات السابقة إن وجدت', maxLines: 2),
        _field(_packagingCtrl, 'تفاصيل التغليف والملحقات'),
      ],
    );
  }

  Widget _buildStep8Review() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: DealOneTokens.cardSurfaceOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DealOneTokens.cardBorderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _titleCtrl.text.trim().isEmpty
                ? 'اسم المنتج'
                : _titleCtrl.text.trim(),
            style: TextStyle(
              color: DealOneTokens.textPrimaryOf(context),
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${_priceCtrl.text.trim()} ج.م',
            style: const TextStyle(
              color: Color(0xFFF59E0B),
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'التصنيف: ${_selectedSubcategory?.nameAr ?? '-'} • الحالة: $_productType • الكمية: ${_qtyCtrl.text}',
            style: TextStyle(
              color: DealOneTokens.textSecondaryOf(context),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _descCtrl.text.trim(),
            style: TextStyle(color: DealOneTokens.textPrimaryOf(context)),
          ),
          if (_variants.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'المتغيرات: ${_variants.length}',
              style: TextStyle(
                color: DealOneTokens.textSecondaryOf(context),
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label, {
    bool isNumber = false,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctrl,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: DealOneTokens.cardSurfaceOf(context),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
