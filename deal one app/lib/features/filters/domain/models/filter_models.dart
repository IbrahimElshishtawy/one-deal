import 'dart:convert';

class FilterOptionModel {
  final String value;
  final String labelAr;
  final String labelEn;
  final String? parentOptionValue;
  final String? colorHex;

  const FilterOptionModel({
    required this.value,
    required this.labelAr,
    required this.labelEn,
    this.parentOptionValue,
    this.colorHex,
  });

  factory FilterOptionModel.fromJson(Map<String, dynamic> json) {
    return FilterOptionModel(
      value: (json['value'] ?? '').toString(),
      labelAr: (json['labelAr'] ?? json['label_ar'] ?? json['value'] ?? '').toString(),
      labelEn: (json['labelEn'] ?? json['label_en'] ?? json['value'] ?? '').toString(),
      parentOptionValue: json['parentOptionValue']?.toString() ?? json['parent_option_value']?.toString(),
      colorHex: json['colorHex']?.toString() ?? json['color_hex']?.toString(),
    );
  }

  String label(bool isArabic) => isArabic ? labelAr : labelEn;
}

class FilterConditionModel {
  final String dependsOnKey;
  final String operatorType;
  final dynamic expectedValue;
  final String logicGroup;
  final String action;
  final bool isActive;

  const FilterConditionModel({
    required this.dependsOnKey,
    required this.operatorType,
    required this.expectedValue,
    this.logicGroup = 'AND',
    this.action = 'show',
    this.isActive = true,
  });

  factory FilterConditionModel.fromJson(Map<String, dynamic> json) {
    return FilterConditionModel(
      dependsOnKey: (json['dependsOnKey'] ?? json['depends_on_key'] ?? '').toString(),
      operatorType: (json['operator'] ?? 'eq').toString(),
      expectedValue: json['expectedValue'] ?? json['expected_value'],
      logicGroup: (json['logicGroup'] ?? json['logic_group'] ?? 'AND').toString(),
      action: (json['action'] ?? 'show').toString(),
      isActive: json['isActive'] != false,
    );
  }
}

class FilterGroupModel {
  final String id;
  final String key;
  final String labelAr;
  final String labelEn;
  final String? icon;
  final int sortOrder;
  final bool isCollapsible;
  final bool isExpandedByDefault;

  const FilterGroupModel({
    required this.id,
    required this.key,
    required this.labelAr,
    required this.labelEn,
    this.icon,
    this.sortOrder = 0,
    this.isCollapsible = true,
    this.isExpandedByDefault = true,
  });

  factory FilterGroupModel.fromJson(Map<String, dynamic> json) {
    return FilterGroupModel(
      id: (json['id'] ?? '').toString(),
      key: (json['key'] ?? '').toString(),
      labelAr: (json['labelAr'] ?? json['label_ar'] ?? '').toString(),
      labelEn: (json['labelEn'] ?? json['label_en'] ?? '').toString(),
      icon: json['icon']?.toString(),
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      isCollapsible: json['isCollapsible'] != false,
      isExpandedByDefault: json['isExpandedByDefault'] != false,
    );
  }

  String label(bool isArabic) => isArabic ? labelAr : labelEn;
}

class FilterDefinitionModel {
  final String id;
  final String? groupId;
  final String key;
  final String labelAr;
  final String labelEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final String? unitAr;
  final String? unitEn;
  final String controlType;
  final String dataType;
  final List<String> allowedOperators;
  final String defaultOperator;
  final double? minValue;
  final double? maxValue;
  final double? stepValue;
  final bool isRequired;
  final bool isMultiSelect;
  final bool isSearchable;
  final bool isVisible;
  final Map<String, dynamic> uiConfig;
  final List<FilterOptionModel> options;
  final List<FilterConditionModel> conditions;

  const FilterDefinitionModel({
    required this.id,
    this.groupId,
    required this.key,
    required this.labelAr,
    required this.labelEn,
    this.descriptionAr,
    this.descriptionEn,
    this.unitAr,
    this.unitEn,
    required this.controlType,
    required this.dataType,
    this.allowedOperators = const ['eq'],
    this.defaultOperator = 'eq',
    this.minValue,
    this.maxValue,
    this.stepValue,
    this.isRequired = false,
    this.isMultiSelect = false,
    this.isSearchable = false,
    this.isVisible = true,
    this.uiConfig = const {},
    this.options = const [],
    this.conditions = const [],
  });

  factory FilterDefinitionModel.fromJson(Map<String, dynamic> json) {
    return FilterDefinitionModel(
      id: (json['id'] ?? '').toString(),
      groupId: json['groupId']?.toString(),
      key: (json['key'] ?? '').toString(),
      labelAr: (json['labelAr'] ?? json['label_ar'] ?? '').toString(),
      labelEn: (json['labelEn'] ?? json['label_en'] ?? '').toString(),
      descriptionAr: json['descriptionAr']?.toString(),
      descriptionEn: json['descriptionEn']?.toString(),
      unitAr: json['unitAr']?.toString(),
      unitEn: json['unitEn']?.toString(),
      controlType: (json['controlType'] ?? 'text').toString(),
      dataType: (json['dataType'] ?? 'string').toString(),
      allowedOperators: (json['allowedOperators'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const ['eq'],
      defaultOperator: (json['defaultOperator'] ?? 'eq').toString(),
      minValue: (json['minValue'] as num?)?.toDouble(),
      maxValue: (json['maxValue'] as num?)?.toDouble(),
      stepValue: (json['stepValue'] as num?)?.toDouble(),
      isRequired: json['isRequired'] == true,
      isMultiSelect: json['isMultiSelect'] == true,
      isSearchable: json['isSearchable'] == true,
      isVisible: json['isVisible'] != false,
      uiConfig: (json['uiConfig'] as Map<String, dynamic>?) ?? const {},
      options: (json['options'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(FilterOptionModel.fromJson)
              .toList() ??
          const [],
      conditions: (json['conditions'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(FilterConditionModel.fromJson)
              .toList() ??
          const [],
    );
  }

  String label(bool isArabic) => isArabic ? labelAr : labelEn;
  String? unit(bool isArabic) => isArabic ? unitAr : unitEn;
  String? get dependsOnKey => uiConfig['dependsOnKey']?.toString();
}

class FilterSortOptionModel {
  final String value;
  final String labelAr;
  final String labelEn;

  const FilterSortOptionModel({
    required this.value,
    required this.labelAr,
    required this.labelEn,
  });

  factory FilterSortOptionModel.fromJson(Map<String, dynamic> json) {
    return FilterSortOptionModel(
      value: (json['value'] ?? 'newest').toString(),
      labelAr: (json['labelAr'] ?? '').toString(),
      labelEn: (json['labelEn'] ?? '').toString(),
    );
  }

  String label(bool isArabic) => isArabic ? labelAr : labelEn;
}

class UniversalFiltersModel {
  final bool priceEnabled;
  final bool supportsNegotiable;
  final bool supportsFree;
  final bool unitAwarePrice;
  final bool locationEnabled;
  final bool listingKindEnabled;
  final List<FilterOptionModel> listingKindOptions;
  final bool conditionEnabled;
  final List<FilterOptionModel> conditionOptions;
  final bool verifiedSellerEnabled;
  final List<FilterOptionModel> sellerTypeOptions;

  const UniversalFiltersModel({
    this.priceEnabled = true,
    this.supportsNegotiable = true,
    this.supportsFree = true,
    this.unitAwarePrice = false,
    this.locationEnabled = true,
    this.listingKindEnabled = true,
    this.listingKindOptions = const [],
    this.conditionEnabled = true,
    this.conditionOptions = const [],
    this.verifiedSellerEnabled = true,
    this.sellerTypeOptions = const [],
  });

  factory UniversalFiltersModel.fromJson(Map<String, dynamic> json) {
    final price = (json['price'] as Map<String, dynamic>?) ?? const {};
    final location = (json['location'] as Map<String, dynamic>?) ?? const {};
    final kind = (json['listingKind'] as Map<String, dynamic>?) ?? const {};
    final cond = (json['condition'] as Map<String, dynamic>?) ?? const {};
    final seller = (json['seller'] as Map<String, dynamic>?) ?? const {};

    return UniversalFiltersModel(
      priceEnabled: price['enabled'] != false,
      supportsNegotiable: price['supportsNegotiable'] != false,
      supportsFree: price['supportsFree'] == true,
      unitAwarePrice: price['unitAware'] == true,
      locationEnabled: location['enabled'] != false,
      listingKindEnabled: kind['enabled'] == true,
      listingKindOptions: (kind['options'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(FilterOptionModel.fromJson)
              .toList() ??
          const [],
      conditionEnabled: cond['enabled'] == true,
      conditionOptions: (cond['options'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(FilterOptionModel.fromJson)
              .toList() ??
          const [],
      verifiedSellerEnabled: seller['verifiedOnly'] != false,
      sellerTypeOptions: (seller['sellerTypes'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(FilterOptionModel.fromJson)
              .toList() ??
          const [],
    );
  }
}

class PublishedFilterConfigModel {
  final String? categoryId;
  final String? categorySlug;
  final String? rootSlug;
  final int versionNumber;
  final UniversalFiltersModel universalFilters;
  final List<FilterSortOptionModel> sortOptions;
  final List<FilterGroupModel> groups;
  final List<FilterDefinitionModel> definitions;

  const PublishedFilterConfigModel({
    this.categoryId,
    this.categorySlug,
    this.rootSlug,
    this.versionNumber = 0,
    this.universalFilters = const UniversalFiltersModel(),
    this.sortOptions = const [],
    this.groups = const [],
    this.definitions = const [],
  });

  factory PublishedFilterConfigModel.fromJson(Map<String, dynamic> json) {
    return PublishedFilterConfigModel(
      categoryId: json['categoryId']?.toString(),
      categorySlug: json['categorySlug']?.toString(),
      rootSlug: json['rootSlug']?.toString(),
      versionNumber: (json['versionNumber'] as num?)?.toInt() ?? 0,
      universalFilters: json['universalFilters'] is Map<String, dynamic>
          ? UniversalFiltersModel.fromJson(
              json['universalFilters'] as Map<String, dynamic>,
            )
          : const UniversalFiltersModel(),
      sortOptions: (json['sortOptions'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(FilterSortOptionModel.fromJson)
              .toList() ??
          const [],
      groups: (json['groups'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(FilterGroupModel.fromJson)
              .toList() ??
          const [],
      definitions: (json['definitions'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(FilterDefinitionModel.fromJson)
              .toList() ??
          const [],
    );
  }
}

class SavedSearchModel {
  final String id;
  final String name;
  final String? categoryId;
  final String? subcategoryId;
  final String? queryText;
  final Map<String, dynamic> filters;
  final String? sortBy;

  const SavedSearchModel({
    required this.id,
    required this.name,
    this.categoryId,
    this.subcategoryId,
    this.queryText,
    this.filters = const {},
    this.sortBy,
  });

  factory SavedSearchModel.fromJson(Map<String, dynamic> json) {
    return SavedSearchModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      categoryId: json['categoryId']?.toString(),
      subcategoryId: json['subcategoryId']?.toString(),
      queryText: json['queryText']?.toString(),
      filters: (json['filters'] as Map<String, dynamic>?) ?? const {},
      sortBy: json['sortBy']?.toString(),
    );
  }
}

/// Evaluates admin-configured conditional visibility rules without any hardcoded category logic.
bool evaluateFilterVisibility(
  FilterDefinitionModel def,
  Map<String, dynamic> activeValues,
) {
  final activeConditions = def.conditions.where((c) => c.isActive).toList();
  if (activeConditions.isEmpty) return true;

  bool evalSingle(FilterConditionModel c) {
    final actual = activeValues[c.dependsOnKey];
    final expected = c.expectedValue;
    switch (c.operatorType) {
      case 'exists':
        return actual != null && actual.toString().isNotEmpty;
      case 'bool':
        return (actual == true) == (expected == true);
      case 'eq':
        return actual != null && actual.toString() == expected?.toString();
      case 'neq':
        if (actual == null || actual.toString().isEmpty) return true;
        return actual.toString() != expected?.toString();
      case 'in':
        final list = expected is List
            ? expected.map((e) => e.toString()).toList()
            : [expected?.toString() ?? ''];
        if (actual is List) {
          return actual.any((v) => list.contains(v.toString()));
        }
        return actual != null && list.contains(actual.toString());
      case 'not_in':
        if (actual == null || actual.toString().isEmpty) return true;
        final list = expected is List
            ? expected.map((e) => e.toString()).toList()
            : [expected?.toString() ?? ''];
        if (actual is List) {
          return !actual.any((v) => list.contains(v.toString()));
        }
        return !list.contains(actual.toString());
      default:
        return true;
    }
  }

  for (final cond in activeConditions) {
    final matched = evalSingle(cond);
    if (cond.action == 'hide' && matched) return false;
    if (cond.action == 'show' && !matched) return false;
  }
  return true;
}

String? serializeDynamicFiltersJson(Map<String, dynamic> filters) {
  final cleaned = <String, dynamic>{};
  for (final entry in filters.entries) {
    final val = entry.value;
    if (val == null) continue;
    if (val is String && val.trim().isEmpty) continue;
    if (val is List && val.isEmpty) continue;
    if (val is Map) {
      final minVal = val['min'];
      final maxVal = val['max'];
      if ((minVal == null || minVal.toString().trim().isEmpty) &&
          (maxVal == null || maxVal.toString().trim().isEmpty)) {
        continue;
      }
    }
    cleaned[entry.key] = val;
  }
  if (cleaned.isEmpty) return null;
  return jsonEncode(cleaned);
}
