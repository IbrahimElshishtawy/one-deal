import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/universal_listing/domain/entities/universal_listing_details.dart';
import 'package:market_space/features/universal_listing/presentation/sections/building_materials/building_materials_section_widgets.dart';
import 'package:market_space/features/universal_listing/presentation/sections/cars/cars_section_widgets.dart';
import 'package:market_space/features/universal_listing/presentation/sections/fashion/fashion_section_widgets.dart';
import 'package:market_space/features/universal_listing/presentation/sections/home_appliances/home_appliances_section_widgets.dart';
import 'package:market_space/features/universal_listing/presentation/sections/real_estate/real_estate_section_widgets.dart';
import 'package:market_space/features/universal_listing/presentation/sections/services/services_section_widgets.dart';

/// Strict Section Experience Registry.
/// Enforces section isolation: a section's specialized widgets ONLY render
/// when `details.sectionSlug` matches that section.
class UleSectionExperienceRegistry {
  const UleSectionExperienceRegistry._();

  static Widget? buildSectionSlot(
    String componentKey,
    UniversalListingDetails details,
  ) {
    switch (details.sectionSlug) {
      case 'real-estate':
        return switch (componentKey) {
          'real_estate_specs' => RealEstateSpecsSection(details: details),
          'real_estate_map_amenities' =>
            RealEstateMapAmenitiesSection(details: details),
          _ => null,
        };

      case 'home-appliances':
        return switch (componentKey) {
          'appliances_tech_specs' => AppliancesTechSpecsSection(details: details),
          'appliances_warranty_installment' =>
            AppliancesWarrantyInstallmentSection(details: details),
          _ => null,
        };

      case 'services':
        return switch (componentKey) {
          'services_packages_scope' =>
            ServicesPackagesScopeSection(details: details),
          _ => null,
        };

      case 'building-materials':
        return switch (componentKey) {
          'building_materials_bulk_pricing' =>
            BuildingMaterialsBulkPricingSection(details: details),
          _ => null,
        };

      case 'cars':
        return switch (componentKey) {
          'cars_vehicle_specs' => CarsVehicleSpecsSection(details: details),
          'cars_inspection_financing' =>
            CarsInspectionFinancingSection(details: details),
          _ => null,
        };

      case 'fashion':
        return switch (componentKey) {
          'fashion_size_variants' => FashionSizeVariantsSection(details: details),
          'fashion_return_policy' => FashionReturnPolicySection(details: details),
          _ => null,
        };

      default:
        return null;
    }
  }
}
