import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/appliances_decor/listing_engine/domain/models/appliances_listing_engine_models.dart';

void main() {
  group('AppliancesListingValidator & Modular Wizard Engine', () {
    const sampleSubcategory = AppliancesSubcategory(
      id: 'cat-1',
      slug: 'electronics-appliances',
      nameAr: 'الأجهزة الكهربائية',
    );

    const requiredBrandField = AppliancesAttributeField(
      fieldKey: 'brand',
      labelAr: 'الماركة',
      fieldType: 'select',
      isRequired: true,
      options: ['Sharp', 'Samsung'],
    );

    test('rejects Step 1 when subcategory is missing', () {
      final err = AppliancesListingValidator.validateStep(
        stepId: 'type_category',
        draft: const AppliancesListingDraft(),
        dynamicFields: const [],
        confirmedImageCount: 0,
        hasPendingUploads: false,
      );
      expect(err, isNotNull);
    });

    test('requires at least 1 confirmed image in Step 2', () {
      final errEmpty = AppliancesListingValidator.validateStep(
        stepId: 'media',
        draft: const AppliancesListingDraft(subcategory: sampleSubcategory),
        dynamicFields: const [],
        confirmedImageCount: 0,
        hasPendingUploads: false,
      );
      expect(errEmpty, isNotNull);

      final ok = AppliancesListingValidator.validateStep(
        stepId: 'media',
        draft: const AppliancesListingDraft(subcategory: sampleSubcategory),
        dynamicFields: const [],
        confirmedImageCount: 2,
        hasPendingUploads: false,
      );
      expect(ok, isNull);
    });

    test('enforces required dynamic category attributes in Step 3', () {
      const baseDraft = AppliancesListingDraft(
        subcategory: sampleSubcategory,
        title: 'ثلاجة شارب إنفرتر 450 لتر ديجيتال',
        description: 'ثلاجة شارب إنفرتر جديدة بالكرتونة موفرة للطاقة سعة 450 لتر.',
      );

      final errMissing = AppliancesListingValidator.validateStep(
        stepId: 'details_specs',
        draft: baseDraft,
        dynamicFields: const [requiredBrandField],
        confirmedImageCount: 1,
        hasPendingUploads: false,
      );
      expect(errMissing, contains('الماركة'));

      final ok = AppliancesListingValidator.validateStep(
        stepId: 'details_specs',
        draft: baseDraft.copyWith(dynamicAttributes: {'brand': 'Sharp'}),
        dynamicFields: const [requiredBrandField],
        confirmedImageCount: 1,
        hasPendingUploads: false,
      );
      expect(ok, isNull);
    });

    test('validates pricing, originalPrice > price, and variant stock in Step 4', () {
      final errDiscount = AppliancesListingValidator.validateStep(
        stepId: 'pricing_stock_delivery',
        draft: const AppliancesListingDraft(
          price: 10000,
          originalPrice: 9000,
          availableQuantity: 2,
        ),
        dynamicFields: const [],
        confirmedImageCount: 1,
        hasPendingUploads: false,
      );
      expect(errDiscount, isNotNull);

      final ok = AppliancesListingValidator.validateStep(
        stepId: 'pricing_stock_delivery',
        draft: const AppliancesListingDraft(
          price: 10000,
          originalPrice: 12000,
          availableQuantity: 2,
          variants: [AppliancesVariantDraft(color: 'فضي', stock: 2)],
        ),
        dynamicFields: const [],
        confirmedImageCount: 1,
        hasPendingUploads: false,
      );
      expect(ok, isNull);
    });

    test('supports extensible conditional wizard steps without hardcoding 5 steps', () {
      final customSteps = [
        ...AppliancesListingValidator.defaultSteps,
        AppliancesWizardStepDefinition(
          id: 'bundle_config',
          title: 'إعداد الباقة',
          subtitle: 'اختياري للباقات فقط',
          isVisible: (d) => d.productType == 'bundle',
        ),
      ];

      final forNew = AppliancesListingValidator.resolveVisibleSteps(
        const AppliancesListingDraft(productType: 'new'),
        steps: customSteps,
      );
      expect(forNew.length, 5);

      final forBundle = AppliancesListingValidator.resolveVisibleSteps(
        const AppliancesListingDraft(productType: 'bundle'),
        steps: customSteps,
      );
      expect(forBundle.length, 6);
    });
  });
}
