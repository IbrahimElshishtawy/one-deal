import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/universal_listing/application/providers/universal_listing_providers.dart';
import 'package:market_space/features/universal_listing/data/dto/universal_listing_details_dto.dart';
import 'package:market_space/features/universal_listing/domain/entities/universal_listing_details.dart';
import 'package:market_space/features/universal_listing/presentation/screens/universal_listing_details_page.dart';
import 'package:market_space/features/universal_listing/presentation/sections/building_materials/building_materials_section_widgets.dart';
import 'package:market_space/features/universal_listing/presentation/sections/cars/cars_section_widgets.dart';
import 'package:market_space/features/universal_listing/presentation/sections/fashion/fashion_section_widgets.dart';
import 'package:market_space/features/universal_listing/presentation/sections/home_appliances/home_appliances_section_widgets.dart';
import 'package:market_space/features/universal_listing/presentation/sections/real_estate/real_estate_section_widgets.dart';
import 'package:market_space/features/universal_listing/presentation/sections/services/services_section_widgets.dart';
import 'package:market_space/features/universal_listing/presentation/sections/ule_section_experience_registry.dart';

UniversalListingDetails _makeSectionDetails({
  required String sectionSlug,
  required List<String> slots,
  required List<Map<String, dynamic>> attrs,
  double price = 1000,
  String listingKind = 'product',
  bool installment = false,
  String? returnPolicy,
}) {
  return UniversalListingDetailsParser.parseDetails({
    'id': 'id-$sectionSlug',
    'sectionSlug': sectionSlug,
    'section': {
      'slug': sectionSlug,
      'nameAr': sectionSlug,
      'nameEn': sectionSlug,
      'themeVariant': '${sectionSlug}_dark',
      'defaultComponents': slots,
      'supportsQuantity': true,
      'supportsDelivery': returnPolicy != null,
      'supportsLocationMap': true,
    },
    'template': {
      'versionNumber': 1,
      'layoutSchema': {
        'sections': [
          for (int i = 0; i < slots.length; i++)
            {'componentKey': slots[i], 'sortOrder': i, 'visible': true},
        ],
      },
    },
    'basicInfo': {
      'title': 'عنوان $sectionSlug',
      'description': 'وصف تفصيلي',
      'listingKind': listingKind,
      'viewsCount': 10,
      'isPinned': false,
    },
    'category': {'id': 'c1', 'slug': sectionSlug, 'nameAr': sectionSlug, 'nameEn': sectionSlug},
    'pricing': {
      'amount': price,
      'currency': 'EGP',
      'negotiable': true,
      'installmentAvailable': installment,
    },
    'availability': {'status': 'available', 'availableQuantity': 5},
    'location': {'governorateName': 'القاهرة', 'cityName': 'المعادي', 'latitude': 30.0, 'longitude': 31.2},
    'media': [],
    'dynamicAttributes': {'groups': [], 'ungrouped': attrs},
    'seller': {'accountId': 'a1', 'displayName': 'بائع', 'accountType': 'business', 'isVerified': true},
    'delivery': {'supported': returnPolicy != null, 'deliveryAvailable': true, 'returnPolicy': returnPolicy},
    'reviews': {'averageRating': 4.5, 'totalCount': 3, 'recent': []},
    'relatedListings': [],
    'actions': [],
    'viewerState': {'isAuthenticated': true, 'isOwner': false, 'isFavorite': false},
  });
}

Future<void> _pumpSection(WidgetTester tester, UniversalListingDetails details) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        uleListingDetailsProvider(details.id).overrideWith((ref) async => details),
      ],
      child: MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: UniversalListingDetailsPage(listingId: details.id),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('1. Real Estate renders RealEstateSpecsSection and MapAmenities', (tester) async {
    final details = _makeSectionDetails(
      sectionSlug: 'real-estate',
      listingKind: 'sale',
      slots: ['real_estate_specs', 'real_estate_map_amenities'],
      attrs: [
        {'key': 'area', 'labelAr': 'المساحة', 'labelEn': 'Area', 'dataType': 'MEASUREMENT', 'value': {'value': 200, 'unit': 'م²'}},
        {'key': 'bedrooms', 'labelAr': 'الغرف', 'labelEn': 'Bedrooms', 'dataType': 'NUMBER', 'value': 3},
        {'key': 'amenities', 'labelAr': 'المرافق', 'labelEn': 'Amenities', 'dataType': 'MULTI_SELECT', 'value': ['جراج', 'أمن']},
      ],
    );
    await _pumpSection(tester, details);
    expect(find.byType(RealEstateSpecsSection), findsOneWidget);
    expect(find.byType(RealEstateMapAmenitiesSection), findsOneWidget);
    expect(find.text('200 م²'), findsOneWidget);
    expect(find.text('جراج'), findsOneWidget);
  });

  testWidgets('2. Home Appliances renders TechSpecs and WarrantyInstallment', (tester) async {
    final details = _makeSectionDetails(
      sectionSlug: 'home-appliances',
      installment: true,
      slots: ['appliances_tech_specs', 'appliances_warranty_installment'],
      attrs: [
        {'key': 'brand', 'labelAr': 'الماركة', 'labelEn': 'Brand', 'dataType': 'TEXT', 'value': 'LG'},
        {'key': 'warranty', 'labelAr': 'الضمان', 'labelEn': 'Warranty', 'dataType': 'TEXT', 'value': '5 سنوات'},
      ],
    );
    await _pumpSection(tester, details);
    expect(find.byType(AppliancesTechSpecsSection), findsOneWidget);
    expect(find.byType(AppliancesWarrantyInstallmentSection), findsOneWidget);
    expect(find.text('LG'), findsOneWidget);
  });

  testWidgets('3. Services renders ServicesPackagesScopeSection with quote-based detection', (tester) async {
    final details = _makeSectionDetails(
      sectionSlug: 'services',
      price: 0,
      listingKind: 'service',
      slots: ['services_packages_scope'],
      attrs: [
        {'key': 'duration', 'labelAr': 'المدة', 'labelEn': 'Duration', 'dataType': 'TEXT', 'value': '3 أيام'},
      ],
    );
    await _pumpSection(tester, details);
    expect(find.byType(ServicesPackagesScopeSection), findsOneWidget);
    expect(find.text('حسب عرض السعر'), findsOneWidget);
  });

  testWidgets('4. Building Materials renders BulkPricingSection with unit & min order', (tester) async {
    final details = _makeSectionDetails(
      sectionSlug: 'building-materials',
      slots: ['building_materials_bulk_pricing'],
      attrs: [
        {'key': 'unit', 'labelAr': 'الوحدة', 'labelEn': 'Unit', 'dataType': 'TEXT', 'value': 'طن'},
        {'key': 'min_order', 'labelAr': 'الحد الأدنى', 'labelEn': 'Min Order', 'dataType': 'NUMBER', 'value': 10},
      ],
    );
    await _pumpSection(tester, details);
    expect(find.byType(BuildingMaterialsBulkPricingSection), findsOneWidget);
    expect(find.text('طن'), findsOneWidget);
  });

  testWidgets('5. Cars renders VehicleSpecs and InspectionFinancing', (tester) async {
    final details = _makeSectionDetails(
      sectionSlug: 'cars',
      installment: true,
      slots: ['cars_vehicle_specs', 'cars_inspection_financing'],
      attrs: [
        {'key': 'brand', 'labelAr': 'الماركة', 'labelEn': 'Make', 'dataType': 'TEXT', 'value': 'Hyundai'},
        {'key': 'year', 'labelAr': 'السنة', 'labelEn': 'Year', 'dataType': 'NUMBER', 'value': 2024},
        {'key': 'inspection', 'labelAr': 'الفحص', 'labelEn': 'Inspection', 'dataType': 'TEXT', 'value': 'مفحوصة بالكامل'},
      ],
    );
    await _pumpSection(tester, details);
    expect(find.byType(CarsVehicleSpecsSection), findsOneWidget);
    expect(find.byType(CarsInspectionFinancingSection), findsOneWidget);
    expect(find.text('Hyundai'), findsOneWidget);
  });

  testWidgets('6. Fashion renders SizeVariants and ReturnPolicy', (tester) async {
    final details = _makeSectionDetails(
      sectionSlug: 'fashion',
      returnPolicy: 'استرجاع خلال 14 يوماً',
      slots: ['fashion_size_variants', 'fashion_return_policy'],
      attrs: [
        {'key': 'brand', 'labelAr': 'الماركة', 'labelEn': 'Brand', 'dataType': 'TEXT', 'value': 'Zara'},
        {'key': 'sizes', 'labelAr': 'المقاسات', 'labelEn': 'Sizes', 'dataType': 'MULTI_SELECT', 'value': ['M', 'L', 'XL']},
      ],
    );
    await _pumpSection(tester, details);
    expect(find.byType(FashionSizeVariantsSection), findsOneWidget);
    expect(find.byType(FashionReturnPolicySection), findsOneWidget);
    expect(find.text('XL'), findsOneWidget);
    expect(find.text('استرجاع خلال 14 يوماً'), findsOneWidget);
  });

  test('Cross-section isolation: registry blocks mismatched section widgets', () {
    final realEstateDetails = _makeSectionDetails(
      sectionSlug: 'real-estate',
      slots: const [],
      attrs: const [],
    );
    expect(
      UleSectionExperienceRegistry.buildSectionSlot('cars_vehicle_specs', realEstateDetails),
      isNull,
    );
    expect(
      UleSectionExperienceRegistry.buildSectionSlot('fashion_size_variants', realEstateDetails),
      isNull,
    );
  });
}
