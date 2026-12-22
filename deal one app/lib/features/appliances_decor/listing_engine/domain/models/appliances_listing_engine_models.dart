// Domain models, modular wizard step definitions, and pure validation rules
// for the independent Appliances & Decor Listing Engine.
// Zero dependency on Real Estate models or workflows.

class AppliancesSubcategory {
  final String id;
  final String slug;
  final String nameAr;
  final String? descriptionAr;

  const AppliancesSubcategory({
    required this.id,
    required this.slug,
    required this.nameAr,
    this.descriptionAr,
  });

  factory AppliancesSubcategory.fromJson(Map<String, dynamic> json) {
    return AppliancesSubcategory(
      id: (json['id'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      nameAr: (json['nameAr'] ?? json['nameEn'] ?? '').toString(),
      descriptionAr: json['descriptionAr']?.toString(),
    );
  }
}

class AppliancesAttributeField {
  final String fieldKey;
  final String labelAr;
  final String fieldType; // text | number | boolean | select | multiselect | measurement | date
  final bool isRequired;
  final List<String> options;
  final int schemaVersion;

  const AppliancesAttributeField({
    required this.fieldKey,
    required this.labelAr,
    required this.fieldType,
    required this.isRequired,
    required this.options,
    this.schemaVersion = 1,
  });

  factory AppliancesAttributeField.fromJson(Map<String, dynamic> json) {
    final rules = json['validationRules'] is Map
        ? Map<String, dynamic>.from(json['validationRules'] as Map)
        : const <String, dynamic>{};
    final rawOpts =
        rules['options'] is List ? rules['options'] as List : const [];
    return AppliancesAttributeField(
      fieldKey: (json['fieldKey'] ?? '').toString(),
      labelAr: (json['labelAr'] ?? json['fieldKey'] ?? '').toString(),
      fieldType: (json['fieldType'] ?? 'text').toString().toLowerCase(),
      isRequired: json['isRequired'] == true,
      options: rawOpts.map((e) => e.toString()).toList(),
      schemaVersion: (json['version'] as num?)?.toInt() ?? 1,
    );
  }
}

class AppliancesVariantDraft {
  final String color;
  final String size;
  final String sku;
  final double? price;
  final int stock;

  const AppliancesVariantDraft({
    this.color = '',
    this.size = '',
    this.sku = '',
    this.price,
    this.stock = 1,
  });

  AppliancesVariantDraft copyWith({
    String? color,
    String? size,
    String? sku,
    double? price,
    int? stock,
  }) {
    return AppliancesVariantDraft(
      color: color ?? this.color,
      size: size ?? this.size,
      sku: sku ?? this.sku,
      price: price ?? this.price,
      stock: stock ?? this.stock,
    );
  }

  Map<String, dynamic> toJson() => {
    if (color.isNotEmpty) 'color': color,
    if (size.isNotEmpty) 'size': size,
    if (sku.isNotEmpty) 'sku': sku,
    if (price != null) 'price': price,
    'stock': stock,
  };
}

class AppliancesListingDraft {
  final String productType; // new | used | refurbished | open_box
  final AppliancesSubcategory? subcategory;
  final String title;
  final String brand;
  final String model;
  final String color;
  final String description;
  final Map<String, dynamic> dynamicAttributes;
  final String usageDuration;
  final String defectsNotes;
  final String previousRepairs;
  final double? price;
  final double? originalPrice;
  final int availableQuantity;
  final String sku;
  final List<AppliancesVariantDraft> variants;
  final bool hasWarranty;
  final String warrantyDuration;
  final String warrantySource;
  final bool deliveryAvailable;
  final double deliveryCost;
  final bool storePickup;
  final bool needsInstallation;
  final double installationCost;

  const AppliancesListingDraft({
    this.productType = 'new',
    this.subcategory,
    this.title = '',
    this.brand = '',
    this.model = '',
    this.color = '',
    this.description = '',
    this.dynamicAttributes = const {},
    this.usageDuration = '',
    this.defectsNotes = '',
    this.previousRepairs = '',
    this.price,
    this.originalPrice,
    this.availableQuantity = 1,
    this.sku = '',
    this.variants = const [],
    this.hasWarranty = false,
    this.warrantyDuration = '',
    this.warrantySource = '',
    this.deliveryAvailable = true,
    this.deliveryCost = 0,
    this.storePickup = true,
    this.needsInstallation = false,
    this.installationCost = 0,
  });

  bool get isPreOwned => productType != 'new';

  AppliancesListingDraft copyWith({
    String? productType,
    AppliancesSubcategory? subcategory,
    String? title,
    String? brand,
    String? model,
    String? color,
    String? description,
    Map<String, dynamic>? dynamicAttributes,
    String? usageDuration,
    String? defectsNotes,
    String? previousRepairs,
    double? price,
    double? originalPrice,
    int? availableQuantity,
    String? sku,
    List<AppliancesVariantDraft>? variants,
    bool? hasWarranty,
    String? warrantyDuration,
    String? warrantySource,
    bool? deliveryAvailable,
    double? deliveryCost,
    bool? storePickup,
    bool? needsInstallation,
    double? installationCost,
  }) {
    return AppliancesListingDraft(
      productType: productType ?? this.productType,
      subcategory: subcategory ?? this.subcategory,
      title: title ?? this.title,
      brand: brand ?? this.brand,
      model: model ?? this.model,
      color: color ?? this.color,
      description: description ?? this.description,
      dynamicAttributes: dynamicAttributes ?? this.dynamicAttributes,
      usageDuration: usageDuration ?? this.usageDuration,
      defectsNotes: defectsNotes ?? this.defectsNotes,
      previousRepairs: previousRepairs ?? this.previousRepairs,
      price: price ?? this.price,
      originalPrice: originalPrice ?? this.originalPrice,
      availableQuantity: availableQuantity ?? this.availableQuantity,
      sku: sku ?? this.sku,
      variants: variants ?? this.variants,
      hasWarranty: hasWarranty ?? this.hasWarranty,
      warrantyDuration: warrantyDuration ?? this.warrantyDuration,
      warrantySource: warrantySource ?? this.warrantySource,
      deliveryAvailable: deliveryAvailable ?? this.deliveryAvailable,
      deliveryCost: deliveryCost ?? this.deliveryCost,
      storePickup: storePickup ?? this.storePickup,
      needsInstallation: needsInstallation ?? this.needsInstallation,
      installationCost: installationCost ?? this.installationCost,
    );
  }
}

/// Extensible wizard step definition (not hardcoded to a fixed step count).
class AppliancesWizardStepDefinition {
  final String id;
  final String title;
  final String subtitle;
  final bool Function(AppliancesListingDraft draft)? isVisible;

  const AppliancesWizardStepDefinition({
    required this.id,
    required this.title,
    required this.subtitle,
    this.isVisible,
  });
}

class AppliancesListingValidator {
  static const List<AppliancesWizardStepDefinition> defaultSteps = [
    AppliancesWizardStepDefinition(
      id: 'type_category',
      title: 'نوع المنتج والتصنيف',
      subtitle:
          'اختر حالة المنتج والتصنيف الفرعي ليظهر إعلانك للمشترين المهتمين بالمواصفات الصحيحة.',
    ),
    AppliancesWizardStepDefinition(
      id: 'media',
      title: 'صور وفيديو المنتج',
      subtitle:
          'أضف صوراً واضحة بإضاءة جيدة من عدة زوايا (صورة واحدة على الأقل مطلوبة للنشر)، ويمكنك إضافة فيديو اختياري.',
    ),
    AppliancesWizardStepDefinition(
      id: 'details_specs',
      title: 'بيانات المنتج ومواصفاته',
      subtitle:
          'أدخل الاسم والوصف وأكمل المواصفات الخاصة بالتصنيف المختار لمساعدة المشتري على اتخاذ القرار.',
    ),
    AppliancesWizardStepDefinition(
      id: 'pricing_stock_delivery',
      title: 'السعر والمخزون والتوصيل',
      subtitle:
          'حدد السعر والكمية المتاحة وخيارات الضمان والتوصيل بشكل واضح ومنظم.',
    ),
    AppliancesWizardStepDefinition(
      id: 'review',
      title: 'المراجعة والنشر',
      subtitle:
          'راجع تفاصيل إعلانك كما سيظهر للمشتري قبل حفظه كمسودة أو إرساله للمراجعة.',
    ),
  ];

  static List<AppliancesWizardStepDefinition> resolveVisibleSteps(
    AppliancesListingDraft draft, {
    List<AppliancesWizardStepDefinition> steps = defaultSteps,
  }) {
    return steps
        .where((s) => s.isVisible == null || s.isVisible!(draft))
        .toList();
  }

  static String? validateStep({
    required String stepId,
    required AppliancesListingDraft draft,
    required List<AppliancesAttributeField> dynamicFields,
    required int confirmedImageCount,
    required bool hasPendingUploads,
  }) {
    switch (stepId) {
      case 'type_category':
        if (draft.subcategory == null) {
          return 'يرجى اختيار التصنيف الفرعي للمنتج';
        }
        return null;
      case 'media':
        if (hasPendingUploads) {
          return 'يرجى الانتظار حتى اكتمال رفع الصور/الفيديو';
        }
        if (confirmedImageCount < 1) {
          return 'يرجى رفع صورة واحدة واضحة للمنتج على الأقل';
        }
        return null;
      case 'details_specs':
        if (draft.title.trim().length < 10) {
          return 'اسم المنتج يجب أن يكون 10 أحرف على الأقل';
        }
        if (draft.description.trim().length < 20) {
          return 'وصف المنتج يجب أن يكون 20 حرفاً على الأقل';
        }
        for (final f in dynamicFields) {
          if (f.isRequired) {
            final v = draft.dynamicAttributes[f.fieldKey];
            if (v == null || v.toString().trim().isEmpty) {
              return 'يرجى إدخال الحقل الإلزامي: ${f.labelAr}';
            }
          }
        }
        return null;
      case 'pricing_stock_delivery':
        if (draft.price == null || draft.price! <= 0) {
          return 'يرجى إدخال سعر بيع صحيح أكبر من صفر';
        }
        if (draft.originalPrice != null &&
            draft.originalPrice! > 0 &&
            draft.originalPrice! <= draft.price!) {
          return 'السعر قبل الخصم يجب أن يكون أكبر من سعر البيع';
        }
        if (draft.availableQuantity < 1) {
          return 'الكمية المتاحة يجب أن تكون 1 على الأقل';
        }
        for (final v in draft.variants) {
          if (v.stock < 0) {
            return 'مخزون المتغير لا يمكن أن يكون سالباً';
          }
        }
        return null;
      default:
        return null;
    }
  }
}
