import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/universal_listing/domain/entities/universal_listing_details.dart';
import 'package:market_space/features/universal_listing/presentation/sections/ule_section_helpers.dart';

class CarsVehicleSpecsSection extends StatelessWidget {
  final UniversalListingDetails details;

  const CarsVehicleSpecsSection({super.key, required this.details});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final lookup = UleSectionAttributeLookup.from(details);

    final brand = lookup.formatted(['brand', 'make', 'car_brand'], isArabic: isArabic);
    final model = lookup.formatted(['model', 'car_model'], isArabic: isArabic);
    final year = lookup.formatted(['year', 'model_year', 'car_year'], isArabic: isArabic);
    final mileage = lookup.formatted(['mileage', 'car_mileage'], isArabic: isArabic);
    final engine = lookup.formatted(['engine', 'engine_type', 'engine_cc'], isArabic: isArabic);
    final transmission = lookup.formatted(['transmission', 'car_transmission'], isArabic: isArabic);
    final fuel = lookup.formatted(['fuel_type', 'fuel'], isArabic: isArabic);
    final condition = lookup.formatted(['condition', 'car_condition'], isArabic: isArabic);

    final specs = <({String label, String value, IconData icon})>[
      if (brand != null) (label: isArabic ? 'الماركة' : 'Make', value: brand, icon: Icons.directions_car_outlined),
      if (model != null) (label: isArabic ? 'الموديل' : 'Model', value: model, icon: Icons.commute_outlined),
      if (year != null) (label: isArabic ? 'سنة الصنع' : 'Year', value: year, icon: Icons.calendar_today_outlined),
      if (mileage != null) (label: isArabic ? 'المسافة' : 'Mileage', value: mileage, icon: Icons.speed_outlined),
      if (engine != null) (label: isArabic ? 'المحرك' : 'Engine', value: engine, icon: Icons.settings_outlined),
      if (transmission != null) (label: isArabic ? 'ناقل الحركة' : 'Transmission', value: transmission, icon: Icons.tune_outlined),
      if (fuel != null) (label: isArabic ? 'الوقود' : 'Fuel', value: fuel, icon: Icons.local_gas_station_outlined),
      if (condition != null) (label: isArabic ? 'الحالة' : 'Condition', value: condition, icon: Icons.verified_outlined),
    ];

    if (specs.isEmpty) return const SizedBox.shrink();

    return UleSectionCard(
      title: isArabic ? 'مواصفات السيارة' : 'Vehicle Specifications',
      icon: Icons.directions_car_filled_outlined,
      child: UleSpecPillGrid(specs: specs),
    );
  }
}

class CarsInspectionFinancingSection extends StatelessWidget {
  final UniversalListingDetails details;

  const CarsInspectionFinancingSection({super.key, required this.details});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final lookup = UleSectionAttributeLookup.from(details);

    final inspection = lookup.formatted(['inspection', 'inspection_status'], isArabic: isArabic);
    final ownership = lookup.formatted(['ownership', 'ownership_status'], isArabic: isArabic);

    if (inspection == null && ownership == null && !details.pricing.installmentAvailable) {
      return const SizedBox.shrink();
    }

    return UleSectionCard(
      title: isArabic ? 'الفحص والتمويل' : 'Inspection & Financing',
      icon: Icons.fact_check_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (inspection != null)
            Text(isArabic ? 'حالة الفحص: $inspection' : 'Inspection: $inspection'),
          if (ownership != null) ...[
            if (inspection != null) const SizedBox(height: 6),
            Text(isArabic ? 'حالة الملكية: $ownership' : 'Ownership: $ownership'),
          ],
          if (details.pricing.installmentAvailable) ...[
            const SizedBox(height: 6),
            Text(
              isArabic ? 'خيارات التمويل والتقسيط متاحة' : 'Financing options available',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }
}
