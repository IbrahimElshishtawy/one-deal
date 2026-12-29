import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/universal_listing/domain/entities/universal_listing_details.dart';
import 'package:market_space/features/universal_listing/presentation/sections/ule_section_helpers.dart';

class BuildingMaterialsBulkPricingSection extends StatelessWidget {
  final UniversalListingDetails details;

  const BuildingMaterialsBulkPricingSection({super.key, required this.details});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final lookup = UleSectionAttributeLookup.from(details);

    final materialType = lookup.formatted(['material_type', 'type'], isArabic: isArabic);
    final manufacturer = lookup.formatted(['manufacturer', 'brand'], isArabic: isArabic);
    final origin = lookup.formatted(['origin', 'country_of_origin'], isArabic: isArabic);
    final unit = lookup.formatted(['unit', 'measurement_unit'], isArabic: isArabic);
    final minOrder = lookup.formatted(['min_order', 'minimum_order'], isArabic: isArabic);
    final wholesale = lookup.formatted(['wholesale', 'wholesale_price'], isArabic: isArabic);
    final measurements = lookup.formatted(['measurements', 'dimensions'], isArabic: isArabic);

    final specs = <({String label, String value, IconData icon})>[
      if (materialType != null) (label: isArabic ? 'نوع المادة' : 'Material', value: materialType, icon: Icons.construction_outlined),
      if (manufacturer != null) (label: isArabic ? 'الشركة المصنعة' : 'Manufacturer', value: manufacturer, icon: Icons.factory_outlined),
      if (origin != null) (label: isArabic ? 'بلد المنشأ' : 'Origin', value: origin, icon: Icons.flag_outlined),
      if (unit != null) (label: isArabic ? 'وحدة القياس' : 'Unit', value: unit, icon: Icons.scale_outlined),
      if (minOrder != null) (label: isArabic ? 'الحد الأدنى للطلب' : 'Min Order', value: minOrder, icon: Icons.shopping_basket_outlined),
      if (wholesale != null) (label: isArabic ? 'سعر الجملة' : 'Wholesale', value: wholesale, icon: Icons.price_change_outlined),
      if (measurements != null) (label: isArabic ? 'المقاسات' : 'Measurements', value: measurements, icon: Icons.straighten_outlined),
    ];

    if (specs.isEmpty) return const SizedBox.shrink();

    return UleSectionCard(
      title: isArabic ? 'مواصفات مواد البناء والكميات' : 'Material Specs & Bulk Pricing',
      icon: Icons.foundation_outlined,
      child: UleSpecPillGrid(specs: specs),
    );
  }
}
