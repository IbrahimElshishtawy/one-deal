import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/universal_listing/application/providers/universal_listing_providers.dart';
import 'package:market_space/features/universal_listing/presentation/seller/ule_seller_dynamic_attributes_form.dart';
import 'package:market_space/features/universal_listing/presentation/states/ule_state_views.dart';

/// Unified Seller ULE Listing Creation / Draft / Edit / Preview screen.
/// Loads published section config & dynamic attributes from Backend without
/// duplicating Admin template management or creating a parallel listing system.
class UleSellerListingEditorPage extends ConsumerStatefulWidget {
  final String initialSectionSlug;
  final String? existingListingId;
  final void Function(String sectionSlug, Map<String, dynamic> attributes)?
      onSaveDraft;
  final void Function(String sectionSlug, Map<String, dynamic> attributes)?
      onSubmitForReview;

  const UleSellerListingEditorPage({
    super.key,
    this.initialSectionSlug = 'real-estate',
    this.existingListingId,
    this.onSaveDraft,
    this.onSubmitForReview,
  });

  @override
  ConsumerState<UleSellerListingEditorPage> createState() =>
      _UleSellerListingEditorPageState();
}

class _UleSellerListingEditorPageState
    extends ConsumerState<UleSellerListingEditorPage> {
  static const _sections = [
    ('real-estate', 'العقارات'),
    ('home-appliances', 'الأجهزة والديكور'),
    ('services', 'الخدمات'),
    ('building-materials', 'مواد البناء'),
    ('cars', 'السيارات'),
    ('fashion', 'الأزياء'),
  ];

  late String _sectionSlug;
  final Map<String, dynamic> _attrValues = {};
  bool _previewMode = false;

  @override
  void initState() {
    super.initState();
    _sectionSlug = widget.initialSectionSlug;
  }

  @override
  Widget build(BuildContext context) {
    final configAsync = ref.watch(uleSectionConfigProvider(_sectionSlug));
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existingListingId != null
              ? (isArabic ? 'تعديل الإعلان' : 'Edit Listing')
              : (isArabic ? 'إضافة إعلان جديد' : 'Create Listing'),
        ),
        actions: [
          TextButton(
            onPressed: () => setState(() => _previewMode = !_previewMode),
            child: Text(
              _previewMode
                  ? (isArabic ? 'تعديل' : 'Edit')
                  : (isArabic ? 'معاينة' : 'Preview'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              itemCount: _sections.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final (slug, label) = _sections[idx];
                return ChoiceChip(
                  label: Text(label),
                  selected: _sectionSlug == slug,
                  onSelected: (_) {
                    if (_sectionSlug != slug) {
                      setState(() {
                        _sectionSlug = slug;
                        _attrValues.clear();
                      });
                    }
                  },
                );
              },
            ),
          ),
          Expanded(
            child: configAsync.when(
              loading: () => const UleLoadingState(),
              error: (err, _) => UleErrorState(
                error: err,
                onRetry: () => ref.invalidate(uleSectionConfigProvider(_sectionSlug)),
              ),
              data: (config) {
                final rawDefs = config['attributeDefinitions'];
                final defs = rawDefs is List
                    ? rawDefs
                        .whereType<Map>()
                        .map((m) => Map<String, dynamic>.from(m))
                        .toList()
                    : <Map<String, dynamic>>[];

                if (_previewMode) {
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(
                        isArabic ? 'معاينة الخصائص قبل النشر' : 'Listing Preview',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      for (final entry in _attrValues.entries)
                        ListTile(
                          dense: true,
                          title: Text(entry.key),
                          trailing: Text('${entry.value}'),
                        ),
                    ],
                  );
                }

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    UleSellerDynamicAttributesForm(
                      definitions: defs,
                      values: _attrValues,
                      onChanged: (k, v) => setState(() {
                        if (v == null || v.toString().isEmpty) {
                          _attrValues.remove(k);
                        } else {
                          _attrValues[k] = v;
                        }
                      }),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => widget.onSaveDraft
                                ?.call(_sectionSlug, Map.of(_attrValues)),
                            child: Text(isArabic ? 'حفظ كمسودة' : 'Save Draft'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => widget.onSubmitForReview
                                ?.call(_sectionSlug, Map.of(_attrValues)),
                            child: Text(isArabic ? 'إرسال للمراجعة' : 'Submit'),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
