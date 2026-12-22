import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/media/presentation/providers/media_upload_provider.dart';
import 'package:market_space/features/media/presentation/widgets/media_picker_upload_section.dart';

class _SubcategoryOption {
  final String id;
  final String slug;
  final String nameAr;
  final String? descriptionAr;

  const _SubcategoryOption({
    required this.id,
    required this.slug,
    required this.nameAr,
    this.descriptionAr,
  });

  factory _SubcategoryOption.fromJson(Map<String, dynamic> json) {
    return _SubcategoryOption(
      id: (json['id'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      nameAr: (json['nameAr'] ?? json['nameEn'] ?? '').toString(),
      descriptionAr: json['descriptionAr']?.toString(),
    );
  }
}

class _DynamicCategoryField {
  final String fieldKey;
  final String labelAr;
  final String fieldType;
  final bool isRequired;
  final List<String> options;

  const _DynamicCategoryField({
    required this.fieldKey,
    required this.labelAr,
    required this.fieldType,
    required this.isRequired,
    required this.options,
  });

  factory _DynamicCategoryField.fromJson(Map<String, dynamic> json) {
    final rules = json['validationRules'] is Map
        ? Map<String, dynamic>.from(json['validationRules'] as Map)
        : const <String, dynamic>{};
    final rawOpts =
        rules['options'] is List ? rules['options'] as List : const [];
    return _DynamicCategoryField(
      fieldKey: (json['fieldKey'] ?? '').toString(),
      labelAr: (json['labelAr'] ?? json['fieldKey'] ?? '').toString(),
      fieldType: (json['fieldType'] ?? 'text').toString().toLowerCase(),
      isRequired: json['isRequired'] == true,
      options: rawOpts.map((e) => e.toString()).toList(),
    );
  }
}

class _ProductVariantDraft {
  String color = '';
  String size = '';
  double? price;
  int stock = 1;

  _ProductVariantDraft();

  Map<String, dynamic> toJson() => {
    if (color.isNotEmpty) 'color': color,
    if (size.isNotEmpty) 'size': size,
    if (price != null) 'price': price,
    'stock': stock,
  };
}

class _WizardStepMeta {
  final String title;
  final String subtitle;
  const _WizardStepMeta(this.title, this.subtitle);
}

const List<_WizardStepMeta> _wizardSteps = [
  _WizardStepMeta(
    'نوع المنتج والتصنيف',
    'اختر حالة المنتج والتصنيف الفرعي ليظهر إعلانك للمشترين المهتمين بالمواصفات الصحيحة.',
  ),
  _WizardStepMeta(
    'صور وفيديو المنتج',
    'أضف صوراً واضحة بإضاءة جيدة من عدة زوايا (صورة واحدة على الأقل مطلوبة للنشر)، ويمكنك إضافة فيديو اختياري.',
  ),
  _WizardStepMeta(
    'بيانات المنتج ومواصفاته',
    'أدخل الاسم والوصف وأكمل المواصفات الخاصة بالتصنيف المختار لمساعدة المشتري على اتخاذ القرار.',
  ),
  _WizardStepMeta(
    'السعر والمخزون والتوصيل',
    'حدد السعر والكمية المتاحة وخيارات الضمان والتوصيل بشكل واضح ومنظم.',
  ),
  _WizardStepMeta(
    'المراجعة والنشر',
    'راجع تفاصيل إعلانك كما سيظهر للمشتري قبل حفظه كمسودة أو إرساله للمراجعة.',
  ),
];

/// Streamlined 5-step Appliances & Decor Product Creation Wizard.
/// Reuses real `MediaPickerUploadSection`, live `/categories/home-appliances/children`,
/// live `/categories/:slug/fields`, and `POST /listings`.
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

  // Step 1: Condition & Live Subcategory
  String _productType = 'new'; // new | used | refurbished | open_box
  bool _loadingCategories = true;
  String? _categoriesError;
  List<_SubcategoryOption> _subcategories = const [];
  _SubcategoryOption? _selectedSubcategory;

  // Step 3: Core Info + Dynamic Specs + Conditional Pre-Owned Details
  final _titleCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _colorCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  bool _loadingFields = false;
  List<_DynamicCategoryField> _dynamicFields = const [];
  final Map<String, dynamic> _dynamicValues = {};
  final _usageDurationCtrl = TextEditingController();
  final _defectsCtrl = TextEditingController();
  final _repairsCtrl = TextEditingController();

  // Step 4: Price, Stock, Variants, Warranty & Delivery
  final _priceCtrl = TextEditingController();
  final _originalPriceCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _skuCtrl = TextEditingController();
  final List<_ProductVariantDraft> _variants = [];
  bool _hasWarranty = false;
  final _warrantyDurationCtrl = TextEditingController();
  final _warrantySourceCtrl = TextEditingController();
  bool _deliveryAvailable = true;
  final _deliveryCostCtrl = TextEditingController(text: '0');
  bool _storePickup = true;
  bool _needsInstallation = false;
  final _installationCostCtrl = TextEditingController(text: '0');

  bool get _isPreOwned => _productType != 'new';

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
    _colorCtrl.dispose();
    _descCtrl.dispose();
    _usageDurationCtrl.dispose();
    _defectsCtrl.dispose();
    _repairsCtrl.dispose();
    _priceCtrl.dispose();
    _originalPriceCtrl.dispose();
    _qtyCtrl.dispose();
    _skuCtrl.dispose();
    _warrantyDurationCtrl.dispose();
    _warrantySourceCtrl.dispose();
    _deliveryCostCtrl.dispose();
    _installationCostCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSubcategories() async {
    setState(() {
      _loadingCategories = true;
      _categoriesError = null;
    });
    try {
      final res = await ref
          .read(apiClientProvider)
          .get('/categories/home-appliances/children');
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
      final res =
          await ref.read(apiClientProvider).get('/categories/$slug/fields');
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
    switch (_stepIndex) {
      case 0:
        if (_selectedSubcategory == null) {
          return 'يرجى اختيار التصنيف الفرعي للمنتج';
        }
        return null;
      case 1:
        final media = ref.read(mediaUploadProvider);
        if (media.items.isNotEmpty && !media.allDone) {
          return 'يرجى الانتظار حتى اكتمال رفع الصور/الفيديو';
        }
        if (media.confirmedImageStorageKeys.isEmpty) {
          return 'يرجى رفع صورة واحدة واضحة للمنتج على الأقل';
        }
        return null;
      case 2:
        if (_titleCtrl.text.trim().length < 10) {
          return 'اسم المنتج يجب أن يكون 10 أحرف على الأقل';
        }
        if (_descCtrl.text.trim().length < 20) {
          return 'وصف المنتج يجب أن يكون 20 حرفاً على الأقل';
        }
        for (final f in _dynamicFields) {
          if (f.isRequired) {
            final v = _dynamicValues[f.fieldKey];
            if (v == null || v.toString().trim().isEmpty) {
              return 'يرجى إدخال الحقل الإلزامي: ${f.labelAr}';
            }
          }
        }
        return null;
      case 3:
        final price = double.tryParse(_priceCtrl.text.trim());
        if (price == null || price <= 0) {
          return 'يرجى إدخال سعر بيع صحيح أكبر من صفر';
        }
        final qty = int.tryParse(_qtyCtrl.text.trim());
        if (qty == null || qty < 1) {
          return 'الكمية المتاحة يجب أن تكون 1 على الأقل';
        }
        return null;
      default:
        return null;
    }
  }

  void _nextStep() {
    final err = _validateCurrentStep();
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    if (_stepIndex < _wizardSteps.length - 1) {
      setState(() => _stepIndex++);
    }
  }

  Future<void> _submit({required bool saveAsDraft}) async {
    if (_isSubmitting || _selectedSubcategory == null) return;
    final mediaState = ref.read(mediaUploadProvider);
    if (!saveAsDraft && mediaState.confirmedImageStorageKeys.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى رفع صورة واحدة على الأقل قبل النشر')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final price = double.tryParse(_priceCtrl.text.trim()) ?? 0;
      final originalPrice = double.tryParse(_originalPriceCtrl.text.trim());
      final qty = int.tryParse(_qtyCtrl.text.trim()) ?? 1;
      final videoUid = mediaState.confirmedVideoStreamUid;

      final attributes = <String, dynamic>{
        ..._dynamicValues,
        'condition': _productType,
        if (_brandCtrl.text.trim().isNotEmpty) 'brand': _brandCtrl.text.trim(),
        if (_modelCtrl.text.trim().isNotEmpty) 'model': _modelCtrl.text.trim(),
        if (_colorCtrl.text.trim().isNotEmpty) 'color': _colorCtrl.text.trim(),
        if (originalPrice != null && originalPrice > price)
          'originalPrice': originalPrice,
        if (_skuCtrl.text.trim().isNotEmpty) 'sku': _skuCtrl.text.trim(),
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
        },
        if (videoUid != null && videoUid.isNotEmpty) 'videoStreamUid': videoUid,
      };

      await ref.read(apiClientProvider).post(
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
          'mediaKeys': mediaState.confirmedImageStorageKeys,
          if (videoUid != null && videoUid.isNotEmpty)
            'videoStreamUid': videoUid,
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
        RouteNames.sellerCenterTabFor(sectionSlug: 'home-appliances', tab: 1),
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
    final step = _wizardSteps[_stepIndex];
    final remaining = _wizardSteps.length - 1 - _stepIndex;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: DealOneTokens.pageBgOf(context),
        appBar: AppBar(
          title: const Text('إضافة منتج — الأجهزة والديكور'),
          elevation: 0,
        ),
        body: SafeArea(
          child: Column(
            children: [
              LinearProgressIndicator(
                value: (_stepIndex + 1) / _wizardSteps.length,
                minHeight: 3,
                color: const Color(0xFFF59E0B),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'الخطوة ${_stepIndex + 1} من ${_wizardSteps.length}',
                          style: const TextStyle(
                            color: Color(0xFFF59E0B),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          remaining == 0
                              ? 'الخطوة الأخيرة'
                              : 'متبقي $remaining خطوات',
                          style: TextStyle(
                            color: DealOneTokens.textSecondaryOf(context),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      step.title,
                      style: TextStyle(
                        color: DealOneTokens.textPrimaryOf(context),
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      step.subtitle,
                      style: TextStyle(
                        color: DealOneTokens.textSecondaryOf(context),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  child: switch (_stepIndex) {
                    0 => _buildStep1TypeAndCategory(),
                    1 => _buildStep2Media(),
                    2 => _buildStep3DetailsAndSpecs(),
                    3 => _buildStep4PriceStockDelivery(),
                    _ => _buildStep5Review(),
                  },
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
                          onPressed: _isSubmitting
                              ? null
                              : () => setState(() => _stepIndex--),
                          child: const Text('السابق'),
                        ),
                      ),
                    if (_stepIndex > 0) const SizedBox(width: 10),
                    if (_stepIndex < _wizardSteps.length - 1)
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

  Widget _buildStep1TypeAndCategory() {
    final conditions = [
      ('new', 'منتج جديد', Icons.new_releases_outlined),
      ('used', 'مستعمل', Icons.recycling_rounded),
      ('refurbished', 'مجدد', Icons.build_circle_outlined),
      ('open_box', 'مفتوح العلبة', Icons.inventory_2_outlined),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('حالة المنتج'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: conditions.map((c) {
            final (val, label, icon) = c;
            final selected = _productType == val;
            return ChoiceChip(
              avatar: Icon(icon, size: 16),
              label: Text(label),
              selected: selected,
              onSelected: (_) => setState(() => _productType = val),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        _sectionHeader('التصنيف الفرعي *'),
        const SizedBox(height: 8),
        if (_loadingCategories)
          const Center(child: CircularProgressIndicator())
        else if (_categoriesError != null)
          Column(
            children: [
              Text(
                _categoriesError!,
                style: const TextStyle(color: Colors.redAccent),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _loadSubcategories,
                child: const Text('إعادة المحاولة'),
              ),
            ],
          )
        else
          ..._subcategories.map((cat) {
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
                            const SizedBox(height: 2),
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
          }),
      ],
    );
  }

  Widget _buildStep2Media() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: DealOneTokens.cardSurfaceOf(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: DealOneTokens.cardBorderOf(context)),
          ),
          child: Text(
            'نصيحة: الصورة الأولى هي الغلاف الرئيسي للمنتج. التقط صوراً واضحة من الأمام والجوانب وملصق الموديل لزيادة فرص البيع.',
            style: TextStyle(
              color: DealOneTokens.textSecondaryOf(context),
              fontSize: 12,
            ),
          ),
        ),
        const MediaPickerUploadSection(),
      ],
    );
  }

  Widget _buildStep3DetailsAndSpecs() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _field(
          _titleCtrl,
          'اسم المنتج *',
          helper: 'مثال: ثلاجة شارب إنفرتر 450 لتر ديجيتال (10 أحرف على الأقل)',
        ),
        Row(
          children: [
            Expanded(child: _field(_brandCtrl, 'الماركة')),
            const SizedBox(width: 10),
            Expanded(child: _field(_modelCtrl, 'الموديل')),
          ],
        ),
        _field(_colorCtrl, 'اللون'),
        _field(
          _descCtrl,
          'الوصف التفصيلي *',
          helper: 'اذكر أهم المميزات والملحقات (20 حرفاً على الأقل)',
          maxLines: 4,
        ),
        if (_loadingFields)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_dynamicFields.isNotEmpty) ...[
          const SizedBox(height: 8),
          _sectionHeader('مواصفات ${_selectedSubcategory?.nameAr ?? 'التصنيف'}'),
          const SizedBox(height: 10),
          ..._dynamicFields.map((f) {
            final label = f.isRequired ? '${f.labelAr} *' : f.labelAr;
            if (f.fieldType == 'boolean') {
              return SwitchListTile(
                title: Text(label),
                value: _dynamicValues[f.fieldKey] == true,
                onChanged: (v) =>
                    setState(() => _dynamicValues[f.fieldKey] = v),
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
                  onChanged: (v) =>
                      setState(() => _dynamicValues[f.fieldKey] = v),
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
          }),
        ],
        if (_isPreOwned) ...[
          const SizedBox(height: 8),
          _sectionHeader('تفاصيل الحالة (للمستعمل / المجدد / مفتوح العلبة)'),
          const SizedBox(height: 10),
          _field(_usageDurationCtrl, 'مدة الاستخدام (مثال: 6 أشهر)'),
          _field(_defectsCtrl, 'الخدوش أو العيوب إن وجدت', maxLines: 2),
          _field(_repairsCtrl, 'الإصلاحات السابقة إن وجدت'),
        ],
      ],
    );
  }

  Widget _buildStep4PriceStockDelivery() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionCard(
          title: 'أ. السعر',
          child: Column(
            children: [
              _field(_priceCtrl, 'سعر البيع (ج.م) *', isNumber: true),
              _field(
                _originalPriceCtrl,
                'السعر قبل الخصم (اختياري)',
                helper: 'يُستخدم لحساب نسبة الخصم تلقائياً للمشتري',
                isNumber: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _sectionCard(
          title: 'ب. المخزون والمتغيرات',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _field(_qtyCtrl, 'الكمية المتاحة *', isNumber: true),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_skuCtrl, 'SKU (اختياري)')),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () =>
                      setState(() => _variants.add(_ProductVariantDraft())),
                  icon: const Icon(Icons.add),
                  label: const Text('إضافة متغير (لون / مقاس)'),
                ),
              ),
              ..._variants.asMap().entries.map((entry) {
                final idx = entry.key;
                final v = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: v.color,
                          decoration: const InputDecoration(labelText: 'اللون'),
                          onChanged: (val) => v.color = val,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextFormField(
                          initialValue: v.size,
                          decoration: const InputDecoration(labelText: 'المقاس'),
                          onChanged: (val) => v.size = val,
                        ),
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 64,
                        child: TextFormField(
                          initialValue: v.stock.toString(),
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'العدد'),
                          onChanged: (val) => v.stock = int.tryParse(val) ?? 1,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.redAccent,
                        ),
                        onPressed: () => setState(() => _variants.removeAt(idx)),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _sectionCard(
          title: 'ج. الضمان والتركيب',
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('يوجد ضمان'),
                value: _hasWarranty,
                onChanged: (v) => setState(() => _hasWarranty = v),
              ),
              if (_hasWarranty) ...[
                _field(_warrantyDurationCtrl, 'مدة الضمان (مثال: سنتان)'),
                _field(_warrantySourceCtrl, 'مصدر الضمان (الوكيل / المتجر)'),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('يحتاج تركيب'),
                value: _needsInstallation,
                onChanged: (v) => setState(() => _needsInstallation = v),
              ),
              if (_needsInstallation)
                _field(_installationCostCtrl, 'تكلفة التركيب (ج.م)', isNumber: true),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _sectionCard(
          title: 'د. التوصيل والاستلام',
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('التوصيل متاح'),
                value: _deliveryAvailable,
                onChanged: (v) => setState(() => _deliveryAvailable = v),
              ),
              if (_deliveryAvailable)
                _field(_deliveryCostCtrl, 'تكلفة التوصيل (ج.م)', isNumber: true),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('متاح الاستلام من المتجر'),
                value: _storePickup,
                onChanged: (v) => setState(() => _storePickup = v),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStep5Review() {
    final media = ref.watch(mediaUploadProvider);
    return _sectionCard(
      title: 'معاينة الإعلان للمشتري',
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
            'التصنيف: ${_selectedSubcategory?.nameAr ?? '-'} • الحالة: $_productType • الصور المرفوعة: ${media.confirmedImageStorageKeys.length}',
            style: TextStyle(
              color: DealOneTokens.textSecondaryOf(context),
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'الكمية: ${_qtyCtrl.text} • المتغيرات: ${_variants.length} • التوصيل: ${_deliveryAvailable ? 'متاح' : 'غير متاح'} • الضمان: ${_hasWarranty ? 'متوفر' : 'لا يوجد'}',
            style: TextStyle(
              color: DealOneTokens.textSecondaryOf(context),
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _descCtrl.text.trim(),
            style: TextStyle(color: DealOneTokens.textPrimaryOf(context)),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Text(
      title,
      style: TextStyle(
        color: DealOneTokens.textPrimaryOf(context),
        fontWeight: FontWeight.bold,
        fontSize: 14,
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DealOneTokens.cardSurfaceOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: DealOneTokens.cardBorderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(title),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label, {
    String? helper,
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
          helperText: helper,
          filled: true,
          fillColor: DealOneTokens.cardSurfaceOf(context),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
