import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/universal_listing/domain/entities/universal_listing_details.dart';
import 'package:market_space/features/universal_listing/presentation/sections/ule_section_helpers.dart';

class RealEstateSpecsSection extends StatelessWidget {
  final UniversalListingDetails details;

  const RealEstateSpecsSection({super.key, required this.details});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final lookup = UleSectionAttributeLookup.from(details);

    final area = lookup.formatted(['area', 'property_area', 're_area'], isArabic: isArabic);
    final bedrooms = lookup.formatted(['bedrooms', 're_bedrooms'], isArabic: isArabic);
    final bathrooms = lookup.formatted(['bathrooms', 're_bathrooms'], isArabic: isArabic);
    final finishing = lookup.formatted(['finishing', 're_finishing'], isArabic: isArabic);
    final floor = lookup.formatted(['floor', 're_floor'], isArabic: isArabic);
    final ownership = lookup.formatted(['ownership', 'ownership_type'], isArabic: isArabic);

    final purpose = switch (details.basicInfo.listingKind.toLowerCase()) {
      'rent' => isArabic ? 'للإيجار' : 'For Rent',
      'sale' => isArabic ? 'للبيع' : 'For Sale',
      _ => details.basicInfo.listingKind,
    };

    final specs = <({String label, String value, IconData icon})>[
      (label: isArabic ? 'الغرض' : 'Purpose', value: purpose, icon: Icons.sell_outlined),
      if (area != null)
        (label: isArabic ? 'المساحة' : 'Area', value: area, icon: Icons.square_foot_outlined),
      if (bedrooms != null)
        (label: isArabic ? 'الغرف' : 'Bedrooms', value: bedrooms, icon: Icons.bed_outlined),
      if (bathrooms != null)
        (label: isArabic ? 'الحمامات' : 'Bathrooms', value: bathrooms, icon: Icons.bathtub_outlined),
      if (finishing != null)
        (label: isArabic ? 'التشطيب' : 'Finishing', value: finishing, icon: Icons.format_paint_outlined),
      if (floor != null)
        (label: isArabic ? 'الدور' : 'Floor', value: floor, icon: Icons.stairs_outlined),
      if (ownership != null)
        (label: isArabic ? 'الملكية' : 'Ownership', value: ownership, icon: Icons.verified_user_outlined),
    ];

    return UleSectionCard(
      title: isArabic ? 'مواصفات العقار' : 'Property Specifications',
      icon: Icons.apartment_rounded,
      child: UleSpecPillGrid(specs: specs),
    );
  }
}

class RealEstateMapAmenitiesSection extends StatelessWidget {
  final UniversalListingDetails details;

  const RealEstateMapAmenitiesSection({super.key, required this.details});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final lookup = UleSectionAttributeLookup.from(details);
    final amenities = lookup.stringList(['amenities', 'facilities', 're_amenities']);
    final hasCoords =
        details.location.latitude != null && details.location.longitude != null;

    if (amenities.isEmpty && !hasCoords) return const SizedBox.shrink();

    return UleSectionCard(
      title: isArabic ? 'الموقع والمرافق' : 'Location & Amenities',
      icon: Icons.map_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasCoords) ...[
            Row(
              children: [
                const Icon(Icons.my_location_outlined, size: 16),
                const SizedBox(width: 6),
                Text(
                  '${details.location.formattedLabel} (${details.location.latitude!.toStringAsFixed(3)}, ${details.location.longitude!.toStringAsFixed(3)})',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            if (amenities.isNotEmpty) const SizedBox(height: 10),
          ],
          if (amenities.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final a in amenities)
                  Chip(label: Text(a), visualDensity: VisualDensity.compact),
              ],
            ),
        ],
      ),
    );
  }
}
