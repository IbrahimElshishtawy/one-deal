import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/universal_listing/domain/entities/universal_listing_details.dart';
import 'package:market_space/features/universal_listing/presentation/sections/ule_section_helpers.dart';

class FashionSizeVariantsSection extends StatefulWidget {
  final UniversalListingDetails details;

  const FashionSizeVariantsSection({super.key, required this.details});

  @override
  State<FashionSizeVariantsSection> createState() =>
      _FashionSizeVariantsSectionState();
}

class _FashionSizeVariantsSectionState extends State<FashionSizeVariantsSection> {
  String? _selectedSize;
  String? _selectedColor;

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final lookup = UleSectionAttributeLookup.from(widget.details);

    final brand = lookup.formatted(['brand', 'fashion_brand'], isArabic: isArabic);
    final material = lookup.formatted(['material', 'fabric'], isArabic: isArabic);
    final condition = lookup.formatted(['condition', 'fashion_condition'], isArabic: isArabic);
    final sizeGuide = lookup.formatted(['size_guide'], isArabic: isArabic);

    final sizes = lookup.stringList(['sizes', 'available_sizes', 'size']);
    final singleSize = sizes.isEmpty ? lookup.formatted(['size'], isArabic: isArabic) : null;
    final colors = lookup.stringList(['colors', 'available_colors', 'color']);
    final singleColor = colors.isEmpty ? lookup.formatted(['color'], isArabic: isArabic) : null;

    final specs = <({String label, String value, IconData icon})>[
      if (brand != null) (label: isArabic ? 'العلامة التجارية' : 'Brand', value: brand, icon: Icons.checkroom_outlined),
      if (material != null) (label: isArabic ? 'الخامة' : 'Material', value: material, icon: Icons.texture_outlined),
      if (condition != null) (label: isArabic ? 'الحالة' : 'Condition', value: condition, icon: Icons.info_outline),
      if (singleSize != null) (label: isArabic ? 'المقاس' : 'Size', value: singleSize, icon: Icons.straighten_outlined),
      if (singleColor != null) (label: isArabic ? 'اللون' : 'Color', value: singleColor, icon: Icons.palette_outlined),
    ];

    if (specs.isEmpty && sizes.isEmpty && colors.isEmpty && sizeGuide == null) {
      return const SizedBox.shrink();
    }

    return UleSectionCard(
      title: isArabic ? 'المقاسات والألوان والخامة' : 'Sizes, Colors & Material',
      icon: Icons.checkroom_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (specs.isNotEmpty) UleSpecPillGrid(specs: specs),
          if (sizes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              isArabic ? 'المقاسات المتاحة' : 'Available Sizes',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final s in sizes)
                  ChoiceChip(
                    label: Text(s),
                    selected: _selectedSize == s,
                    onSelected: (_) => setState(() => _selectedSize = s),
                  ),
              ],
            ),
          ],
          if (colors.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              isArabic ? 'الألوان المتاحة' : 'Available Colors',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final c in colors)
                  ChoiceChip(
                    label: Text(c),
                    selected: _selectedColor == c,
                    onSelected: (_) => setState(() => _selectedColor = c),
                  ),
              ],
            ),
          ],
          if (sizeGuide != null) ...[
            const SizedBox(height: 10),
            Text(
              isArabic ? 'دليل المقاسات: $sizeGuide' : 'Size Guide: $sizeGuide',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class FashionReturnPolicySection extends StatelessWidget {
  final UniversalListingDetails details;

  const FashionReturnPolicySection({super.key, required this.details});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final lookup = UleSectionAttributeLookup.from(details);
    final policy = details.delivery.returnPolicy ??
        lookup.formatted(['return_policy', 'exchange_policy'], isArabic: isArabic);

    if (policy == null || policy.trim().isEmpty) return const SizedBox.shrink();

    return UleSectionCard(
      title: isArabic ? 'سياسة الاستبدال والاسترجاع' : 'Return & Exchange Policy',
      icon: Icons.assignment_return_outlined,
      child: Text(policy, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}
