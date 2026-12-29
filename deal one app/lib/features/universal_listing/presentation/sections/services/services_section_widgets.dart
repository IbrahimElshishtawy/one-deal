import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/universal_listing/domain/entities/universal_listing_details.dart';
import 'package:market_space/features/universal_listing/presentation/sections/ule_section_helpers.dart';

class ServicesPackagesScopeSection extends StatelessWidget {
  final UniversalListingDetails details;

  const ServicesPackagesScopeSection({super.key, required this.details});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final lookup = UleSectionAttributeLookup.from(details);

    final duration = lookup.formatted(['duration', 'service_duration'], isArabic: isArabic);
    final coverage = lookup.formatted(['coverage', 'service_coverage', 'coverage_areas'], isArabic: isArabic);
    final materials = lookup.formatted(['materials', 'required_materials'], isArabic: isArabic);
    final terms = lookup.formatted(['execution_terms', 'service_terms'], isArabic: isArabic);
    final packages = lookup.stringList(['packages', 'service_packages']);

    final isQuoteBased = details.pricing.amount <= 0;

    final specs = <({String label, String value, IconData icon})>[
      (
        label: isArabic ? 'نمط التسعير' : 'Pricing Model',
        value: isQuoteBased
            ? (isArabic ? 'حسب عرض السعر' : 'Quote Based')
            : (isArabic ? 'سعر ثابت' : 'Fixed Price'),
        icon: Icons.request_quote_outlined,
      ),
      if (duration != null)
        (label: isArabic ? 'مدة التنفيذ' : 'Duration', value: duration, icon: Icons.schedule_outlined),
      if (coverage != null)
        (label: isArabic ? 'نطاق التغطية' : 'Coverage', value: coverage, icon: Icons.public_outlined),
      if (materials != null)
        (label: isArabic ? 'الخامات المطلوبة' : 'Materials', value: materials, icon: Icons.inventory_2_outlined),
    ];

    return UleSectionCard(
      title: isArabic ? 'نطاق الخدمة والباقات' : 'Service Scope & Packages',
      icon: Icons.engineering_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UleSpecPillGrid(specs: specs),
          if (packages.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final pkg in packages)
                  Chip(label: Text(pkg), visualDensity: VisualDensity.compact),
              ],
            ),
          ],
          if (terms != null) ...[
            const SizedBox(height: 10),
            Text(
              terms,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
