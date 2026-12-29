import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/universal_listing/domain/entities/universal_listing_details.dart';
import 'package:market_space/features/universal_listing/presentation/sections/ule_section_helpers.dart';

class AppliancesTechSpecsSection extends StatelessWidget {
  final UniversalListingDetails details;

  const AppliancesTechSpecsSection({super.key, required this.details});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final lookup = UleSectionAttributeLookup.from(details);

    final brand = lookup.formatted(['brand', 'appliance_brand'], isArabic: isArabic);
    final model = lookup.formatted(['model', 'appliance_model'], isArabic: isArabic);
    final sku = lookup.formatted(['sku', 'appliance_sku'], isArabic: isArabic);
    final condition = lookup.formatted(['condition', 'product_condition'], isArabic: isArabic);
    final dimensions = lookup.formatted(['dimensions'], isArabic: isArabic);
    final energy = lookup.formatted(['energy_rating', 'energy_class'], isArabic: isArabic);
    final color = lookup.formatted(['color', 'colors'], isArabic: isArabic);

    final specs = <({String label, String value, IconData icon})>[
      if (brand != null) (label: isArabic ? 'الماركة' : 'Brand', value: brand, icon: Icons.branding_watermark_outlined),
      if (model != null) (label: isArabic ? 'الموديل' : 'Model', value: model, icon: Icons.devices_other_outlined),
      if (sku != null) (label: 'SKU', value: sku, icon: Icons.qr_code_2_outlined),
      if (condition != null) (label: isArabic ? 'الحالة' : 'Condition', value: condition, icon: Icons.info_outline),
      if (dimensions != null) (label: isArabic ? 'الأبعاد' : 'Dimensions', value: dimensions, icon: Icons.straighten_outlined),
      if (energy != null) (label: isArabic ? 'كفاءة الطاقة' : 'Energy Rating', value: energy, icon: Icons.bolt_outlined),
      if (color != null) (label: isArabic ? 'اللون' : 'Color', value: color, icon: Icons.palette_outlined),
    ];

    if (specs.isEmpty) return const SizedBox.shrink();

    return UleSectionCard(
      title: isArabic ? 'المواصفات الفنية للجهاز' : 'Technical Specifications',
      icon: Icons.kitchen_outlined,
      child: UleSpecPillGrid(specs: specs),
    );
  }
}

class AppliancesWarrantyInstallmentSection extends StatelessWidget {
  final UniversalListingDetails details;

  const AppliancesWarrantyInstallmentSection({super.key, required this.details});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final lookup = UleSectionAttributeLookup.from(details);
    final warranty = lookup.formatted(['warranty', 'warranty_months', 'appliance_warranty'], isArabic: isArabic);

    if (warranty == null && !details.pricing.installmentAvailable) {
      return const SizedBox.shrink();
    }

    return UleSectionCard(
      title: isArabic ? 'الضمان والتقسيط' : 'Warranty & Installments',
      icon: Icons.verified_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (warranty != null)
            Row(
              children: [
                const Icon(Icons.shield_outlined, size: 18),
                const SizedBox(width: 8),
                Text(isArabic ? 'الضمان: $warranty' : 'Warranty: $warranty'),
              ],
            ),
          if (details.pricing.installmentAvailable) ...[
            if (warranty != null) const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.credit_card_outlined, size: 18),
                const SizedBox(width: 8),
                Text(
                  isArabic
                      ? 'متاح الشراء بالتقسيط وفق سياسة البائع'
                      : 'Installment plans available',
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
