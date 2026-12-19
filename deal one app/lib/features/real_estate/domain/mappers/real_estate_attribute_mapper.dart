/// Centralized presentation mapper for Real Estate attributes.
/// Prevents internal metadata (`seedMeta`, `section`, `condition`, raw enums)
/// from leaking into customer-facing UI widgets.
class RealEstateAttributeMapper {
  RealEstateAttributeMapper._();

  /// Internal keys that must NEVER be rendered in the UI.
  static const Set<String> blockedKeys = {
    'seedmeta',
    'seed_meta',
    'section',
    'sectionslug',
    'section_slug',
    'categoryslug',
    'category_slug',
    'condition',
    'listingkind',
    'listing_kind',
    'source',
    'debug',
    'internal',
    'meta',
    'metadata',
    'idempotencykey',
    'idempotency_key',
    'workflowid',
    'workflow_id',
    'accountid',
    'account_id',
  };

  /// Explicit allowlist of user-facing real estate specification keys.
  static const Set<String> allowedSpecKeys = {
    'rooms',
    'bedrooms',
    'baths',
    'bathrooms',
    'area_sqm',
    'land_area_sqm',
    'finishing',
    'floor',
    'view',
    'direction',
    'elevator',
    'elevators',
    'gas',
    'utilities',
    'parking',
    'garage',
    'furnished',
    'delivery_date',
    'delivery_year',
    'land_type',
    'property_type',
    'payment_method',
    'down_payment',
    'installment_years',
    'monthly_installment',
    'security_deposit',
    'lease_duration_months',
  };

  static const Map<String, String> _enumLabelsAr = {
    'used': 'مستعمل',
    'new': 'جديد',
    'cash': 'كاش',
    'installment': 'تقسيط',
    'both': 'كاش أو تقسيط',
    'super_lux': 'سوبر لوكس',
    'ultra_super_lux': 'ألترا سوبر لوكس',
    'lux': 'لوكس',
    'semi_finished': 'نصف تشطيب',
    'core_and_shell': 'على المحارة',
    'fully_finished': 'تشطيب كامل',
    'furnished': 'مفروش',
    'unfurnished': 'غير مفروش',
    'semi_furnished': 'نصف مفروش',
    'residential': 'سكني',
    'commercial': 'تجاري',
    'agricultural': 'زراعي',
    'industrial': 'صناعي',
    'administrative': 'إداري',
    'medical': 'طبي',
    'north': 'بحري',
    'south': 'قبلي',
    'east': 'شرقي',
    'west': 'غربي',
    'corner': 'ناصية',
    'garden': 'حديقة',
    'pool': 'حمام سباحة',
    'street': 'شارع رئيسي',
    'sea': 'بحر',
    'nile': 'نيل',
  };

  static bool isDisplayableKey(String rawKey) {
    final key = rawKey.trim().toLowerCase();
    if (blockedKeys.contains(key)) return false;
    return allowedSpecKeys.contains(key);
  }

  /// Translates known enum/raw values into clean Arabic or English labels.
  /// Never returns raw internal `SCREAMING_SNAKE_CASE` tokens for Arabic UI.
  static String formatValue(dynamic rawValue, {required bool isArabic}) {
    if (rawValue == null) return '';
    if (rawValue is bool) {
      return rawValue
          ? (isArabic ? 'متوفر' : 'Yes')
          : (isArabic ? 'غير متوفر' : 'No');
    }
    if (rawValue is num) {
      return rawValue.toString();
    }

    final text = rawValue.toString().trim();
    if (text.isEmpty) return '';

    final normalized = text.toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
    if (isArabic && _enumLabelsAr.containsKey(normalized)) {
      return _enumLabelsAr[normalized]!;
    }

    // Prevent leaking raw uppercase enum identifiers like "SUPER_LUX" or "USED"
    final looksLikeRawEnum =
        text.contains('_') && text == text.toUpperCase();
    if (looksLikeRawEnum) {
      return isArabic ? 'غير محدد' : text.replaceAll('_', ' ').toLowerCase();
    }

    return text;
  }

  /// Filters raw listing attributes down to strictly displayable key-value pairs.
  static Map<String, dynamic> sanitizeForDisplay(Map<String, dynamic> raw) {
    final sanitized = <String, dynamic>{};
    for (final entry in raw.entries) {
      if (!isDisplayableKey(entry.key)) continue;
      final value = entry.value;
      if (value == null) continue;
      if (value is Map || value is List) continue;
      final str = value.toString().trim();
      if (str.isEmpty) continue;
      if (str.toLowerCase() == 'real-estate' || str.toLowerCase() == 'real_estate') {
        continue;
      }
      sanitized[entry.key] = value;
    }
    return sanitized;
  }
}
