import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';

void main() {
  group('Phase 2 — Appliances & Decor Dynamic Buyer Homepage Config', () {
    test('fallback config defines ordered vertical commerce sections', () {
      final types = ElectronicsDecorRemoteConfig.fallback.homeSections
          .map((s) => s.type)
          .toList();

      expect(
        types,
        [
          'banners',
          'shop_by_room',
          'shop_the_look',
          'smart_bundles',
          'verified_pre_owned',
          'brands_and_stores',
          'latest_products',
        ],
      );
    });

    test('fromJson filters disabled sections and sorts by sortOrder', () {
      final config = ElectronicsDecorRemoteConfig.fromJson({
        'homeSections': [
          {
            'id': 'latest',
            'type': 'latest_products',
            'titleAr': 'أحدث المنتجات',
            'titleEn': 'Latest Products',
            'enabled': true,
            'sortOrder': 5,
            'maxItems': 20,
          },
          {
            'id': 'disabled_bundles',
            'type': 'smart_bundles',
            'titleAr': 'باقات',
            'titleEn': 'Bundles',
            'enabled': false,
            'sortOrder': 2,
            'maxItems': 6,
          },
          {
            'id': 'rooms',
            'type': 'shop_by_room',
            'titleAr': 'تصفح حسب الغرفة',
            'titleEn': 'Shop by Room',
            'enabled': true,
            'sortOrder': 1,
            'maxItems': 7,
          },
          {
            'id': 'look',
            'type': 'shop_the_look',
            'titleAr': 'تسوق من التصميم',
            'titleEn': 'Shop The Look',
            'enabled': true,
            'sortOrder': 3,
            'maxItems': 6,
          },
        ],
      });

      expect(
        config.homeSections.map((s) => s.type).toList(),
        ['shop_by_room', 'shop_the_look', 'latest_products'],
      );
      expect(config.homeSections.first.maxItems, 7);
    });
  });
}
