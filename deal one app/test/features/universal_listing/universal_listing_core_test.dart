import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/universal_listing/application/providers/universal_listing_providers.dart';
import 'package:market_space/features/universal_listing/data/dto/universal_listing_details_dto.dart';
import 'package:market_space/features/universal_listing/domain/entities/ule_attribute_data_type.dart';
import 'package:market_space/features/universal_listing/domain/entities/universal_listing_details.dart';
import 'package:market_space/features/universal_listing/domain/repositories/universal_listing_repository.dart';
import 'package:market_space/features/universal_listing/presentation/screens/universal_listing_details_page.dart';
import 'package:market_space/features/universal_listing/presentation/widgets/ule_core_sections.dart';
import 'package:market_space/features/universal_listing/presentation/widgets/ule_dynamic_attribute_renderer.dart';

Map<String, dynamic> _backendDetailsFixture() => {
      'id': '11111111-1111-1111-1111-111111111111',
      'sectionSlug': 'cars',
      'section': {
        'slug': 'cars',
        'nameAr': 'السيارات',
        'nameEn': 'Cars',
        'themeVariant': 'cars_dark',
        'defaultComponents': ['listing_header', 'pricing_block', 'dynamic_attributes'],
        'supportsQuantity': false,
        'supportsDelivery': false,
        'supportsLocationMap': true,
      },
      'template': {
        'templateId': null,
        'versionId': null,
        'versionNumber': 0,
        'layoutSchema': {
          'sections': [
            {'componentKey': 'listing_header', 'sortOrder': 0, 'visible': true},
            {'componentKey': 'pricing_block', 'sortOrder': 1, 'visible': true},
            {'componentKey': 'dynamic_attributes', 'sortOrder': 2, 'visible': true},
            {'componentKey': 'seller_card', 'sortOrder': 3, 'visible': true},
          ],
        },
      },
      'basicInfo': {
        'title': 'تويوتا كورولا 2024',
        'description': 'حالة ممتازة فابريكا بالكامل',
        'listingKind': 'sale',
        'viewsCount': 120,
        'isPinned': false,
      },
      'category': {
        'id': 'cat-cars',
        'slug': 'cars',
        'nameAr': 'السيارات',
        'nameEn': 'Cars',
      },
      'pricing': {
        'amount': 1250000,
        'currency': 'EGP',
        'negotiable': true,
        'installmentAvailable': true,
      },
      'availability': {
        'status': 'available',
        'availableQuantity': null,
      },
      'location': {
        'country': 'Egypt',
        'governorateName': 'القاهرة',
        'cityName': 'مدينة نصر',
      },
      'media': [],
      'dynamicAttributes': {
        'groups': [],
        'ungrouped': [
          {
            'key': 'mileage',
            'labelAr': 'المسافة المقطوعة',
            'labelEn': 'Mileage',
            'dataType': 'NUMBER',
            'unit': 'كم',
            'value': 25000,
          },
        ],
      },
      'seller': {
        'accountId': 'acc-1',
        'displayName': 'معرض النخبة للسيارات',
        'accountType': 'business',
        'avatarUrl': null,
        'isVerified': true,
      },
      'delivery': {'supported': false},
      'reviews': {'averageRating': 4.7, 'totalCount': 15, 'recent': []},
      'relatedListings': [],
      'actions': [
        {
          'actionType': 'INSPECTION_BOOKING',
          'allowed': true,
          'enabled': true,
          'reasonCode': null,
          'labelAr': 'حجز فحص ومعاينة',
          'labelEn': 'Book Inspection',
          'requiresAuth': true,
          'workflowCode': 'BOOKING',
          'priority': 10,
        },
        {
          'actionType': 'DIRECT_PURCHASE',
          'allowed': false,
          'enabled': true,
          'reasonCode': 'AUTH_REQUIRED',
          'labelAr': 'شراء مباشر',
          'labelEn': 'Buy Now',
          'requiresAuth': true,
          'workflowCode': 'ORDER',
          'priority': 20,
        },
      ],
      'viewerState': {
        'isAuthenticated': true,
        'isOwner': false,
        'isFavorite': false,
      },
    };

void main() {
  group('UniversalListingDetailsParser — API Contract', () {
    test('parses exact Phase 2 Backend JSON payload accurately', () {
      final details = UniversalListingDetailsParser.parseDetails(
        _backendDetailsFixture(),
      );

      expect(details.id, '11111111-1111-1111-1111-111111111111');
      expect(details.sectionSlug, 'cars');
      expect(details.basicInfo.title, 'تويوتا كورولا 2024');
      expect(details.pricing.amount, 1250000);
      expect(details.pricing.negotiable, true);
      expect(details.seller.isVerified, true);
      expect(details.actions.length, 2);
      expect(details.actions.first.actionType, UleActionType.inspectionBooking);
      expect(details.actions.first.allowed, true);
      expect(details.actions.last.allowed, false);
    });
  });

  group('UleAttributeValueFormatter — All 15 Types & Safety', () {
    test('formats all 15 UleAttributeDataType values and strips HTML/scripts', () {
      final cases = <UleDynamicAttributeItem, String>{
        const UleDynamicAttributeItem(key: 't', labelAr: 't', labelEn: 't', dataType: UleAttributeDataType.text, value: '<script>alert(1)</script>Toyota'): 'alert(1)Toyota',
        const UleDynamicAttributeItem(key: 'lt', labelAr: 'lt', labelEn: 'lt', dataType: UleAttributeDataType.longText, value: '<b>Clean</b>'): 'Clean',
        const UleDynamicAttributeItem(key: 'n', labelAr: 'n', labelEn: 'n', dataType: UleAttributeDataType.number, unit: 'km', value: 12000): '12000 km',
        const UleDynamicAttributeItem(key: 'd', labelAr: 'd', labelEn: 'd', dataType: UleAttributeDataType.decimal, unit: 'L', value: 2.5): '2.50 L',
        const UleDynamicAttributeItem(key: 'b', labelAr: 'b', labelEn: 'b', dataType: UleAttributeDataType.boolean, value: true): 'نعم',
        const UleDynamicAttributeItem(key: 'ss', labelAr: 'ss', labelEn: 'ss', dataType: UleAttributeDataType.singleSelect, value: 'automatic'): 'automatic',
        const UleDynamicAttributeItem(key: 'ms', labelAr: 'ms', labelEn: 'ms', dataType: UleAttributeDataType.multiSelect, value: ['ABS', 'Sunroof']): 'ABS • Sunroof',
        const UleDynamicAttributeItem(key: 'dt', labelAr: 'dt', labelEn: 'dt', dataType: UleAttributeDataType.date, value: '2027-01-15T00:00:00Z'): '2027-01-15',
        const UleDynamicAttributeItem(key: 'dr', labelAr: 'dr', labelEn: 'dr', dataType: UleAttributeDataType.dateRange, value: {'start': '2027-01-01', 'end': '2027-02-01'}): '2027-01-01 → 2027-02-01',
        const UleDynamicAttributeItem(key: 'm', labelAr: 'm', labelEn: 'm', dataType: UleAttributeDataType.measurement, value: {'value': 185, 'unit': 'sqm'}): '185 sqm',
        const UleDynamicAttributeItem(key: 'dim', labelAr: 'dim', labelEn: 'dim', dataType: UleAttributeDataType.dimensions, value: {'width': 120, 'height': 80, 'depth': 60, 'unit': 'cm'}): '120 × 80 × 60 cm',
        const UleDynamicAttributeItem(key: 'loc', labelAr: 'loc', labelEn: 'loc', dataType: UleAttributeDataType.location, value: {'lat': 30.0444, 'lng': 31.2357, 'address': 'القاهرة'}): 'القاهرة',
        const UleDynamicAttributeItem(key: 'f', labelAr: 'f', labelEn: 'f', dataType: UleAttributeDataType.file, value: {'url': 'https://cdn.dealone.app/doc.pdf'}): 'ملف مرفق',
        const UleDynamicAttributeItem(key: 'img', labelAr: 'img', labelEn: 'img', dataType: UleAttributeDataType.image, value: 'https://cdn.dealone.app/img.png'): 'عرض الصورة المرفقة',
        const UleDynamicAttributeItem(key: 'u', labelAr: 'u', labelEn: 'u', dataType: UleAttributeDataType.url, value: 'https://example.com/specs'): 'example.com',
      };

      for (final entry in cases.entries) {
        expect(
          UleAttributeValueFormatter.format(entry.key, isArabic: true),
          entry.value,
        );
      }

      // Invalid URL / empty values return null safely
      expect(
        UleAttributeValueFormatter.format(
          const UleDynamicAttributeItem(
            key: 'bad_url',
            labelAr: 'رابط',
            labelEn: 'URL',
            dataType: UleAttributeDataType.url,
            value: 'javascript:alert(1)',
          ),
        ),
        isNull,
      );
    });
  });

  group('UniversalListingDetailsPage — RTL, States & Actions', () {
    testWidgets('renders RTL details and only Backend-allowed actions', (tester) async {
      final parsed = UniversalListingDetailsParser.parseDetails(
        _backendDetailsFixture(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            uleListingDetailsProvider('11111111-1111-1111-1111-111111111111')
                .overrideWith((ref) async => parsed),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: UniversalListingDetailsPage(
                listingId: '11111111-1111-1111-1111-111111111111',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('تويوتا كورولا 2024'), findsWidgets);
      expect(find.text('1250000 EGP'), findsOneWidget);
      expect(find.text('حجز فحص ومعاينة'), findsOneWidget);
      // Disallowed action MUST NOT appear as a button
      expect(find.text('شراء مباشر'), findsNothing);
    });

    testWidgets('renders 404 NotFound state cleanly without retry button', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            uleListingDetailsProvider('missing-id').overrideWith(
              (ref) async => throw const UleException(
                kind: UleErrorKind.notFound,
                message: 'العنصر غير موجود أو غير متاح حالياً.',
                statusCode: 404,
              ),
            ),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: UniversalListingDetailsPage(listingId: 'missing-id'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('العنصر غير موجود أو غير متاح حالياً.'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsNothing);
    });

    testWidgets('UleStickyActionBar renders empty when no actions are allowed', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            bottomNavigationBar: UleStickyActionBar(actions: []),
          ),
        ),
      );
      expect(find.byType(FilledButton), findsNothing);
    });
  });
}
