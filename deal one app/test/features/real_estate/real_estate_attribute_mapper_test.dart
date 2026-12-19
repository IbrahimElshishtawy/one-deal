import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/real_estate/domain/mappers/real_estate_attribute_mapper.dart';

void main() {
  group('RealEstateAttributeMapper', () {
    test('blocks internal metadata keys from display', () {
      final raw = <String, dynamic>{
        'seedMeta': {'batch': 1},
        'section': 'real-estate',
        'condition': 'USED',
        'source': 'seed',
        'rooms': 3,
        'baths': 2,
        'area_sqm': 160,
        'finishing': 'SUPER_LUX',
      };

      final sanitized = RealEstateAttributeMapper.sanitizeForDisplay(raw);

      expect(sanitized.containsKey('seedMeta'), isFalse);
      expect(sanitized.containsKey('section'), isFalse);
      expect(sanitized.containsKey('condition'), isFalse);
      expect(sanitized.containsKey('source'), isFalse);
      expect(sanitized['rooms'], 3);
      expect(sanitized['baths'], 2);
      expect(sanitized['area_sqm'], 160);
      expect(sanitized['finishing'], 'SUPER_LUX');
    });

    test('translates enum values to Arabic and avoids raw SCREAMING_SNAKE_CASE', () {
      expect(
        RealEstateAttributeMapper.formatValue('SUPER_LUX', isArabic: true),
        'سوبر لوكس',
      );
      expect(
        RealEstateAttributeMapper.formatValue('CASH', isArabic: true),
        'كاش',
      );
      expect(
        RealEstateAttributeMapper.formatValue('USED', isArabic: true),
        'مستعمل',
      );
      expect(
        RealEstateAttributeMapper.formatValue('UNKNOWN_RAW_ENUM', isArabic: true),
        'غير محدد',
      );
      expect(
        RealEstateAttributeMapper.formatValue(true, isArabic: true),
        'متوفر',
      );
    });
  });
}
