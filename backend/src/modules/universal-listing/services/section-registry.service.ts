import { Injectable } from '@nestjs/common';
import {
  ULE_ALLOWED_COMPONENTS,
  ULE_SECTION_SLUGS,
  UleAllowedComponent,
  UleSectionSlug,
} from '../constants/ule-sections.constant';

export interface UleSectionDescriptor {
  slug: UleSectionSlug;
  nameAr: string;
  nameEn: string;
  themeVariant: string;
  defaultComponents: UleAllowedComponent[];
  allowedAttributePrefixes: string[];
  supportsQuantity: boolean;
  supportsDelivery: boolean;
  supportsLocationMap: boolean;
}

const SECTION_REGISTRY: Record<UleSectionSlug, UleSectionDescriptor> = {
  'real-estate': {
    slug: 'real-estate',
    nameAr: 'العقارات',
    nameEn: 'Real Estate',
    themeVariant: 'real_estate_dark',
    defaultComponents: [
      'listing_header',
      'media_gallery',
      'basic_info',
      'pricing_block',
      'real_estate_specs',
      'dynamic_attributes',
      'real_estate_map_amenities',
      'real_estate_viewings',
      'seller_card',
      'reviews_summary',
      'related_listings',
      'sticky_action_bar',
    ],
    allowedAttributePrefixes: ['re_', 'property_', 'area', 'bedrooms', 'bathrooms', 'finishing', 'floor', 'amenities', 'ownership'],
    supportsQuantity: false,
    supportsDelivery: false,
    supportsLocationMap: true,
  },
  'home-appliances': {
    slug: 'home-appliances',
    nameAr: 'الأجهزة المنزلية والديكور',
    nameEn: 'Home Appliances & Decor',
    themeVariant: 'appliances_dark',
    defaultComponents: [
      'listing_header',
      'media_gallery',
      'basic_info',
      'pricing_block',
      'availability_block',
      'appliances_tech_specs',
      'dynamic_attributes',
      'appliances_warranty_installment',
      'delivery_fulfillment',
      'seller_card',
      'reviews_summary',
      'related_listings',
      'sticky_action_bar',
    ],
    allowedAttributePrefixes: ['appliance_', 'brand', 'model', 'sku', 'dimensions', 'energy_rating', 'warranty', 'condition', 'color', 'installation'],
    supportsQuantity: true,
    supportsDelivery: true,
    supportsLocationMap: false,
  },
  services: {
    slug: 'services',
    nameAr: 'الخدمات',
    nameEn: 'Services',
    themeVariant: 'services_dark',
    defaultComponents: [
      'listing_header',
      'media_gallery',
      'basic_info',
      'pricing_block',
      'services_packages_scope',
      'dynamic_attributes',
      'services_booking_calendar',
      'seller_card',
      'reviews_summary',
      'related_listings',
      'sticky_action_bar',
    ],
    allowedAttributePrefixes: ['service_', 'duration', 'coverage', 'packages', 'materials', 'execution_terms'],
    supportsQuantity: false,
    supportsDelivery: false,
    supportsLocationMap: true,
  },
  'building-materials': {
    slug: 'building-materials',
    nameAr: 'مواد البناء',
    nameEn: 'Building Materials',
    themeVariant: 'building_materials_dark',
    defaultComponents: [
      'listing_header',
      'media_gallery',
      'basic_info',
      'pricing_block',
      'availability_block',
      'building_materials_bulk_pricing',
      'dynamic_attributes',
      'delivery_fulfillment',
      'seller_card',
      'reviews_summary',
      'related_listings',
      'sticky_action_bar',
    ],
    allowedAttributePrefixes: ['material_', 'manufacturer', 'origin', 'unit', 'min_order', 'wholesale', 'measurements'],
    supportsQuantity: true,
    supportsDelivery: true,
    supportsLocationMap: false,
  },
  cars: {
    slug: 'cars',
    nameAr: 'السيارات',
    nameEn: 'Cars',
    themeVariant: 'cars_dark',
    defaultComponents: [
      'listing_header',
      'media_gallery',
      'basic_info',
      'pricing_block',
      'cars_vehicle_specs',
      'dynamic_attributes',
      'cars_inspection_financing',
      'seller_card',
      'reviews_summary',
      'related_listings',
      'sticky_action_bar',
    ],
    allowedAttributePrefixes: ['car_', 'brand', 'model', 'year', 'mileage', 'engine', 'transmission', 'fuel_type', 'condition', 'inspection', 'ownership'],
    supportsQuantity: false,
    supportsDelivery: false,
    supportsLocationMap: true,
  },
  fashion: {
    slug: 'fashion',
    nameAr: 'الأزياء',
    nameEn: 'Fashion',
    themeVariant: 'fashion_dark',
    defaultComponents: [
      'listing_header',
      'media_gallery',
      'basic_info',
      'pricing_block',
      'availability_block',
      'fashion_size_variants',
      'dynamic_attributes',
      'delivery_fulfillment',
      'fashion_return_policy',
      'seller_card',
      'reviews_summary',
      'related_listings',
      'sticky_action_bar',
    ],
    allowedAttributePrefixes: ['fashion_', 'brand', 'material', 'size', 'color', 'size_guide', 'return_policy'],
    supportsQuantity: true,
    supportsDelivery: true,
    supportsLocationMap: false,
  },
};

@Injectable()
export class UleSectionRegistryService {
  getAllSections(): UleSectionDescriptor[] {
    return ULE_SECTION_SLUGS.map((slug) => SECTION_REGISTRY[slug]);
  }

  getSection(sectionSlug: string): UleSectionDescriptor {
    const normalized = this.resolveSectionSlug(sectionSlug);
    return SECTION_REGISTRY[normalized];
  }

  resolveSectionSlug(
    categorySlug?: string | null,
    parentCategorySlug?: string | null,
  ): UleSectionSlug {
    const candidates = [categorySlug, parentCategorySlug]
      .filter((s): s is string => typeof s === 'string' && s.trim().length > 0)
      .map((s) => s.toLowerCase().trim());

    for (const slug of candidates) {
      if ((ULE_SECTION_SLUGS as readonly string[]).includes(slug)) {
        return slug as UleSectionSlug;
      }
      if (
        slug.includes('real-estate') ||
        slug.includes('property') ||
        slug.includes('properties') ||
        slug.includes('apartment') ||
        slug.includes('villa')
      ) {
        return 'real-estate';
      }
      if (
        slug.includes('appliance') ||
        slug.includes('decor') ||
        slug.includes('furniture') ||
        slug.includes('electronics')
      ) {
        return 'home-appliances';
      }
      if (
        slug.includes('service') ||
        slug.includes('engineering') ||
        slug.includes('maintenance') ||
        slug.includes('consulting')
      ) {
        return 'services';
      }
      if (
        slug.includes('building') ||
        slug.includes('material') ||
        slug.includes('construction') ||
        slug.includes('cement') ||
        slug.includes('steel')
      ) {
        return 'building-materials';
      }
      if (
        slug.includes('car') ||
        slug.includes('auto') ||
        slug.includes('vehicle') ||
        slug.includes('motor')
      ) {
        return 'cars';
      }
      if (
        slug.includes('fashion') ||
        slug.includes('clothing') ||
        slug.includes('apparel') ||
        slug.includes('shoes') ||
        slug.includes('accessories')
      ) {
        return 'fashion';
      }
    }

    return 'home-appliances';
  }

  isWhitelistedComponent(componentKey: string): boolean {
    return (ULE_ALLOWED_COMPONENTS as readonly string[]).includes(componentKey);
  }
}
