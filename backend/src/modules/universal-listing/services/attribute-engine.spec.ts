import { BadRequestException, ConflictException } from '@nestjs/common';
import { UleAttributeDataType } from '@prisma/client';
import {
  UleAttributeDefinitionLike,
  UleAttributeValidatorService,
} from './attribute-validator.service';
import { UleAttributeEngineService } from './attribute-engine.service';

describe('UleAttributeValidatorService', () => {
  const validator = new UleAttributeValidatorService();

  it('validates all 15 supported attribute data types successfully', () => {
    const definitions: UleAttributeDefinitionLike[] = [
      { key: 'brand', labelAr: 'الماركة', labelEn: 'Brand', dataType: UleAttributeDataType.TEXT, isRequired: true, validationRulesJson: { minLength: 2, maxLength: 50 } },
      { key: 'notes', labelAr: 'ملاحظات', labelEn: 'Notes', dataType: UleAttributeDataType.LONG_TEXT, isRequired: false },
      { key: 'bedrooms', labelAr: 'غرف', labelEn: 'Bedrooms', dataType: UleAttributeDataType.NUMBER, isRequired: true, validationRulesJson: { min: 1, max: 20 } },
      { key: 'engine_cc', labelAr: 'السعة', labelEn: 'Engine', dataType: UleAttributeDataType.DECIMAL, isRequired: false, validationRulesJson: { min: 0.5, max: 8.0 } },
      { key: 'has_warranty', labelAr: 'ضمان', labelEn: 'Warranty', dataType: UleAttributeDataType.BOOLEAN, isRequired: true },
      { key: 'transmission', labelAr: 'ناقل الحركة', labelEn: 'Transmission', dataType: UleAttributeDataType.SINGLE_SELECT, isRequired: true, allowedValuesJson: ['automatic', 'manual'] },
      { key: 'amenities', labelAr: 'مرافق', labelEn: 'Amenities', dataType: UleAttributeDataType.MULTI_SELECT, isRequired: false, allowedValuesJson: ['pool', 'gym', 'parking'] },
      { key: 'delivery_date', labelAr: 'تاريخ التسليم', labelEn: 'Delivery Date', dataType: UleAttributeDataType.DATE, isRequired: false },
      { key: 'availability_window', labelAr: 'فترة الإتاحة', labelEn: 'Window', dataType: UleAttributeDataType.DATE_RANGE, isRequired: false },
      { key: 'area', labelAr: 'المساحة', labelEn: 'Area', dataType: UleAttributeDataType.MEASUREMENT, isRequired: true, validationRulesJson: { min: 10, allowedUnits: ['sqm', 'sqft'] } },
      { key: 'dimensions', labelAr: 'الأبعاد', labelEn: 'Dimensions', dataType: UleAttributeDataType.DIMENSIONS, isRequired: false, validationRulesJson: { allowedUnits: ['cm', 'm'] } },
      { key: 'site_location', labelAr: 'الموقع', labelEn: 'Location', dataType: UleAttributeDataType.LOCATION, isRequired: false },
      { key: 'spec_sheet', labelAr: 'ملف المواصفات', labelEn: 'Spec Sheet', dataType: UleAttributeDataType.FILE, isRequired: false },
      { key: 'floor_plan', labelAr: 'المخطط', labelEn: 'Floor Plan', dataType: UleAttributeDataType.IMAGE, isRequired: false },
      { key: 'manufacturer_url', labelAr: 'الموقع الرسمي', labelEn: 'URL', dataType: UleAttributeDataType.URL, isRequired: false },
    ];

    const result = validator.validateAll(definitions, {
      brand: 'Toyota',
      notes: 'Clean history',
      bedrooms: 3,
      engine_cc: 2.5,
      has_warranty: true,
      transmission: 'automatic',
      amenities: ['pool', 'parking'],
      delivery_date: '2027-01-15',
      availability_window: { start: '2027-01-01', end: '2027-06-01' },
      area: { value: 185, unit: 'sqm' },
      dimensions: { width: 120, height: 80, depth: 60, unit: 'cm' },
      site_location: { lat: 30.0444, lng: 31.2357, address: 'Cairo' },
      spec_sheet: { url: 'https://cdn.dealone.app/specs.pdf' },
      floor_plan: 'https://cdn.dealone.app/plan.png',
      manufacturer_url: 'https://example.com/model',
    });

    expect(result.valid).toBe(true);
    expect(result.errors).toHaveLength(0);
    expect(Object.keys(result.sanitizedValues)).toHaveLength(15);
  });

  it('skips required check when visibility rule hides the attribute', () => {
    const definitions: UleAttributeDefinitionLike[] = [
      {
        key: 'has_warranty',
        labelAr: 'ضمان',
        labelEn: 'Warranty',
        dataType: UleAttributeDataType.BOOLEAN,
        isRequired: true,
      },
      {
        key: 'warranty_months',
        labelAr: 'مدة الضمان',
        labelEn: 'Warranty Months',
        dataType: UleAttributeDataType.NUMBER,
        isRequired: true,
        visibilityRulesJson: {
          match: 'all',
          conditions: [{ field: 'has_warranty', operator: 'eq', value: true }],
        },
      },
    ];

    const hiddenResult = validator.validateAll(definitions, {
      has_warranty: false,
    });
    expect(hiddenResult.valid).toBe(true);
    expect(hiddenResult.visibleKeys).toEqual(['has_warranty']);

    const visibleMissingResult = validator.validateAll(definitions, {
      has_warranty: true,
    });
    expect(visibleMissingResult.valid).toBe(false);
    expect(visibleMissingResult.errors[0].key).toBe('warranty_months');
    expect(visibleMissingResult.errors[0].code).toBe('REQUIRED');
  });

  it('rejects invalid options, units, date ranges, and non-integer NUMBER', () => {
    const definitions: UleAttributeDefinitionLike[] = [
      {
        key: 'bedrooms',
        labelAr: 'غرف',
        labelEn: 'Bedrooms',
        dataType: UleAttributeDataType.NUMBER,
        isRequired: true,
      },
      {
        key: 'transmission',
        labelAr: 'ناقل الحركة',
        labelEn: 'Transmission',
        dataType: UleAttributeDataType.SINGLE_SELECT,
        isRequired: true,
        allowedValuesJson: ['automatic', 'manual'],
      },
      {
        key: 'window',
        labelAr: 'الفترة',
        labelEn: 'Window',
        dataType: UleAttributeDataType.DATE_RANGE,
        isRequired: false,
      },
    ];

    const result = validator.validateAll(definitions, {
      bedrooms: 2.5,
      transmission: 'cvt',
      window: { start: '2027-06-01', end: '2027-01-01' },
    });

    expect(result.valid).toBe(false);
    expect(result.errors.map((e) => e.code)).toEqual([
      'INVALID_INTEGER',
      'INVALID_OPTION',
      'INVALID_DATE_RANGE_ORDER',
    ]);
  });
});

describe('UleAttributeEngineService', () => {
  const makeMocks = () => {
    const prisma: any = {
      uleAttributeDefinition: {
        findUnique: jest.fn(),
        create: jest.fn(),
        findMany: jest.fn(),
        count: jest.fn(),
      },
      uleAttributeGroup: {
        findUnique: jest.fn(),
      },
      uleListingType: {
        findUnique: jest.fn(),
      },
    };
    const redis: any = {
      del: jest.fn().mockResolvedValue(undefined),
      delByPattern: jest.fn().mockResolvedValue(undefined),
    };
    const validator = new UleAttributeValidatorService();
    const service = new UleAttributeEngineService(prisma, redis, validator);
    return { prisma, redis, service };
  };

  it('prevents cross-section group assignment', async () => {
    const { prisma, service } = makeMocks();
    prisma.uleAttributeDefinition.findUnique.mockResolvedValue(null);
    prisma.uleAttributeGroup.findUnique.mockResolvedValue({
      id: 'group-1',
      sectionSlug: 'real-estate',
    });

    await expect(
      service.createAttributeDefinition({
        sectionSlug: 'cars',
        groupId: 'group-1',
        key: 'mileage',
        labelAr: 'المسافة المقطوعة',
        labelEn: 'Mileage',
        dataType: UleAttributeDataType.NUMBER,
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('prevents duplicate attribute key within the same section', async () => {
    const { prisma, service } = makeMocks();
    prisma.uleAttributeDefinition.findUnique.mockResolvedValue({ id: 'attr-1' });

    await expect(
      service.createAttributeDefinition({
        sectionSlug: 'cars',
        key: 'mileage',
        labelAr: 'المسافة المقطوعة',
        labelEn: 'Mileage',
        dataType: UleAttributeDataType.NUMBER,
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('enforces listing ownership on saveListingAttributes (prevents IDOR)', async () => {
    const { prisma, service } = makeMocks();
    prisma.listing = {
      findUnique: jest.fn().mockResolvedValue({
        id: 'listing-1',
        accountId: 'acc-owner',
        attributes: {},
        deletedAt: null,
      }),
    };

    await expect(
      service.saveListingAttributes(
        'listing-1',
        { sectionSlug: 'cars', values: { mileage: 10000 } },
        'acc-attacker',
        false,
      ),
    ).rejects.toThrow(BadRequestException);
  });
});
