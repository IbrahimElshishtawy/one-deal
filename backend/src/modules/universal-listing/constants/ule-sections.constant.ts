export const ULE_SECTION_SLUGS = [
  'real-estate',
  'home-appliances',
  'services',
  'building-materials',
  'cars',
  'fashion',
] as const;

export type UleSectionSlug = (typeof ULE_SECTION_SLUGS)[number];

export const ULE_SHARED_SECTION_SLUG = 'shared' as const;

export const ULE_ALLOWED_SECTION_SCOPES = [
  ...ULE_SECTION_SLUGS,
  ULE_SHARED_SECTION_SLUG,
] as const;

export const ULE_ALLOWED_COMPONENTS = [
  'listing_header',
  'media_gallery',
  'basic_info',
  'pricing_block',
  'availability_block',
  'dynamic_attributes',
  'seller_card',
  'reviews_summary',
  'delivery_fulfillment',
  'related_listings',
  'sticky_action_bar',
  // Section-specific whitelisted components
  'real_estate_specs',
  'real_estate_map_amenities',
  'real_estate_viewings',
  'appliances_tech_specs',
  'appliances_warranty_installment',
  'services_packages_scope',
  'services_booking_calendar',
  'building_materials_bulk_pricing',
  'cars_vehicle_specs',
  'cars_inspection_financing',
  'fashion_size_variants',
  'fashion_return_policy',
] as const;

export type UleAllowedComponent = (typeof ULE_ALLOWED_COMPONENTS)[number];

export const ULE_CACHE_KEYS = {
  sectionAttributes: (sectionSlug: string) =>
    `ule:attributes:section:${sectionSlug}`,
  sectionConfig: (sectionSlug: string) => `ule:config:section:${sectionSlug}`,
  listingDetails: (listingId: string) => `ule:listing:details:${listingId}`,
  sectionPolicies: (sectionSlug: string) =>
    `ule:policies:section:${sectionSlug}`,
};
