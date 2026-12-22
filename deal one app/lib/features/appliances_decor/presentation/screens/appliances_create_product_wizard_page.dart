import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/appliances_decor/listing_engine/application/providers/appliances_listing_engine_provider.dart';
import 'package:market_space/features/appliances_decor/listing_engine/domain/models/appliances_listing_engine_models.dart';
import 'package:market_space/features/media/presentation/providers/media_upload_provider.dart';
import 'package:market_space/features/media/presentation/widgets/media_picker_upload_section.dart';

/// Thin Presentation shell for the modular Appliances & Decor Listing Engine.
/// All business rules, validation, and API calls live in Domain/Data/Application.
class AppliancesCreateProductWizardPage extends ConsumerWidget {
  final String? initialListingKind;

  const AppliancesCreateProductWizardPage({
    super.key,
    this.initialListingKind,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engineState = ref.watch(appliancesListingEngineProvider);
    final controller = ref.read(appliancesListingEngineProvider.notifier);
    final mediaState = ref.watch(mediaUploadProvider);

    final steps = engineState.visibleSteps;
    final currentStep = engineState.currentStep;
    final remaining = steps.length - 1 - engineState.stepIndex;

    void handleNext() {
      final err = controller.tryGoNext(
        confirmedImageCount: mediaState.confirmedImageStorageKeys.length,
        hasPendingUploads: mediaState.items.isNotEmpty && !mediaState.allDone,
      );
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err)),
        );
      }
    }

    Future<void> handleSubmit({required bool saveAsDraft}) async {
      if (!saveAsDraft && mediaState.confirmedImageStorageKeys.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('يرجى رفع صورة واحدة على الأقل قبل النشر'),
          ),
        );
        return;
      }
      try {
        await controller.submit(
          mediaKeys: mediaState.confirmedImageStorageKeys,
          videoStreamUid: mediaState.confirmedVideoStreamUid,
          saveAsDraft: saveAsDraft,
        );
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              saveAsDraft
                  ? 'تم حفظ المنتج كمسودة بنجاح'
                  : 'تم إرسال المنتج للمراجعة بنجاح',
            ),
          ),
        );
        context.go(
          RouteNames.sellerCenterTabFor(sectionSlug: 'home-appliances', tab: 1),
        );
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر حفظ المنتج: $e')),
        );
      }
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: DealOneTokens.pageBgOf(context),
        appBar: AppBar(
          title: const Text('إضافة منتج — الأجهزة والديكور'),
          elevation: 0,
        ),
        body: SafeArea(
          child: Column(
            children: [
              LinearProgressIndicator(
                value: (engineState.stepIndex + 1) / steps.length,
                minHeight: 3,
                color: const Color(0xFFF59E0B),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'الخطوة ${engineState.stepIndex + 1} من ${steps.length}',
                          style: const TextStyle(
                            color: Color(0xFFF59E0B),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          remaining == 0
                              ? 'الخطوة الأخيرة'
                              : 'متبقي $remaining خطوات',
                          style: TextStyle(
                            color: DealOneTokens.textSecondaryOf(context),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      currentStep.title,
                      style: TextStyle(
                        color: DealOneTokens.textPrimaryOf(context),
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      currentStep.subtitle,
                      style: TextStyle(
                        color: DealOneTokens.textSecondaryOf(context),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  child: switch (currentStep.id) {
                    'type_category' => _Step1TypeCategory(
                      state: engineState,
                      controller: controller,
                    ),
                    'media' => const _Step2Media(),
                    'details_specs' => _Step3DetailsSpecs(
                      state: engineState,
                      controller: controller,
                    ),
                    'pricing_stock_delivery' => _Step4PricingStockDelivery(
                      state: engineState,
                      controller: controller,
                    ),
                    _ => _Step5Review(
                      draft: engineState.draft,
                      imageCount: mediaState.confirmedImageStorageKeys.length,
                    ),
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                decoration: BoxDecoration(
                  color: DealOneTokens.cardSurfaceOf(context),
                  border: Border(
                    top: BorderSide(color: DealOneTokens.cardBorderOf(context)),
                  ),
                ),
                child: Row(
                  children: [
                    if (engineState.stepIndex > 0)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: engineState.isSubmitting
                              ? null
                              : controller.goPrevious,
                          child: const Text('السابق'),
                        ),
                      ),
                    if (engineState.stepIndex > 0) const SizedBox(width: 10),
                    if (engineState.stepIndex < steps.length - 1)
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: handleNext,
                          child: const Text('التالي'),
                        ),
                      )
                    else ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: engineState.isSubmitting
                              ? null
                              : () => handleSubmit(saveAsDraft: true),
                          child: const Text('حفظ كمسودة'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: engineState.isSubmitting
                              ? null
                              : () => handleSubmit(saveAsDraft: false),
                          child: engineState.isSubmitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('إرسال للمراجعة'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Step1TypeCategory extends StatelessWidget {
  final AppliancesListingEngineState state;
  final AppliancesListingEngineController controller;

  const _Step1TypeCategory({required this.state, required this.controller});

  @override
  Widget build(BuildContext context) {
    final conditions = [
      ('new', 'منتج جديد', Icons.new_releases_outlined),
      ('used', 'مستعمل', Icons.recycling_rounded),
      ('refurbished', 'مجدد', Icons.build_circle_outlined),
      ('open_box', 'مفتوح العلبة', Icons.inventory_2_outlined),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'حالة المنتج',
          style: TextStyle(
            color: DealOneTokens.textPrimaryOf(context),
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: conditions.map((c) {
            final (val, label, icon) = c;
            return ChoiceChip(
              avatar: Icon(icon, size: 16),
              label: Text(label),
              selected: state.draft.productType == val,
              onSelected: (_) => controller.updateDraft(
                (d) => d.copyWith(productType: val),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        Text(
          'التصنيف الفرعي *',
          style: TextStyle(
            color: DealOneTokens.textPrimaryOf(context),
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        if (state.isLoadingSubcategories)
          const Center(child: CircularProgressIndicator())
        else if (state.subcategoriesError != null)
          Column(
            children: [
              Text(
                state.subcategoriesError!,
                style: const TextStyle(color: Colors.redAccent),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: controller.loadSubcategories,
                child: const Text('إعادة المحاولة'),
              ),
            ],
          )
        else
          ...state.subcategories.map((cat) {
            final selected = state.draft.subcategory?.id == cat.id;
            return GestureDetector(
              onTap: () => controller.selectSubcategory(cat),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: DealOneTokens.cardSurfaceOf(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected
                        ? const Color(0xFFF59E0B)
                        : DealOneTokens.cardBorderOf(context),
                    width: selected ? 1.8 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cat.nameAr,
                            style: TextStyle(
                              color: DealOneTokens.textPrimaryOf(context),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (cat.descriptionAr != null &&
                              cat.descriptionAr!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              cat.descriptionAr!,
                              style: TextStyle(
                                color: DealOneTokens.textSecondaryOf(context),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (selected)
                      const Icon(Icons.check_circle, color: Color(0xFFF59E0B)),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _Step2Media extends StatelessWidget {
  const _Step2Media();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: DealOneTokens.cardSurfaceOf(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: DealOneTokens.cardBorderOf(context)),
          ),
          child: Text(
            'نصيحة: الصورة الأولى هي الغلاف الرئيسي للمنتج. التقط صوراً واضحة من الأمام والجوانب وملصق الموديل.',
            style: TextStyle(
              color: DealOneTokens.textSecondaryOf(context),
              fontSize: 12,
            ),
          ),
        ),
        const MediaPickerUploadSection(),
      ],
    );
  }
}

class _Step3DetailsSpecs extends StatelessWidget {
  final AppliancesListingEngineState state;
  final AppliancesListingEngineController controller;

  const _Step3DetailsSpecs({required this.state, required this.controller});

  @override
  Widget build(BuildContext context) {
    final d = state.draft;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _textField(
          context,
          label: 'اسم المنتج *',
          helper: '10 أحرف على الأقل',
          initial: d.title,
          onChanged: (v) => controller.updateDraft((x) => x.copyWith(title: v)),
        ),
        Row(
          children: [
            Expanded(
              child: _textField(
                context,
                label: 'الماركة',
                initial: d.brand,
                onChanged: (v) =>
                    controller.updateDraft((x) => x.copyWith(brand: v)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _textField(
                context,
                label: 'الموديل',
                initial: d.model,
                onChanged: (v) =>
                    controller.updateDraft((x) => x.copyWith(model: v)),
              ),
            ),
          ],
        ),
        _textField(
          context,
          label: 'اللون',
          initial: d.color,
          onChanged: (v) => controller.updateDraft((x) => x.copyWith(color: v)),
        ),
        _textField(
          context,
          label: 'الوصف التفصيلي *',
          helper: '20 حرفاً على الأقل',
          initial: d.description,
          maxLines: 4,
          onChanged: (v) =>
              controller.updateDraft((x) => x.copyWith(description: v)),
        ),
        if (state.isLoadingFields)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (state.dynamicFields.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'مواصفات ${d.subcategory?.nameAr ?? 'التصنيف'}',
            style: TextStyle(
              color: DealOneTokens.textPrimaryOf(context),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          ...state.dynamicFields.map((f) {
            final label = f.isRequired ? '${f.labelAr} *' : f.labelAr;
            if (f.fieldType == 'boolean') {
              return SwitchListTile(
                title: Text(label),
                value: d.dynamicAttributes[f.fieldKey] == true,
                onChanged: (v) => controller.setDynamicAttribute(f.fieldKey, v),
              );
            }
            if (f.fieldType == 'select' && f.options.isNotEmpty) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: DropdownButtonFormField<String>(
                  initialValue: d.dynamicAttributes[f.fieldKey]?.toString(),
                  decoration: InputDecoration(
                    labelText: label,
                    filled: true,
                    fillColor: DealOneTokens.cardSurfaceOf(context),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: f.options
                      .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                      .toList(),
                  onChanged: (v) =>
                      controller.setDynamicAttribute(f.fieldKey, v),
                ),
              );
            }
            return _textField(
              context,
              label: label,
              initial: d.dynamicAttributes[f.fieldKey]?.toString() ?? '',
              isNumber: f.fieldType == 'number',
              onChanged: (v) => controller.setDynamicAttribute(
                f.fieldKey,
                f.fieldType == 'number' ? num.tryParse(v) ?? v : v,
              ),
            );
          }),
        ],
        if (d.isPreOwned) ...[
          const SizedBox(height: 8),
          Text(
            'تفاصيل الحالة (للمستعمل / المجدد / مفتوح العلبة)',
            style: TextStyle(
              color: DealOneTokens.textPrimaryOf(context),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          _textField(
            context,
            label: 'مدة الاستخدام',
            initial: d.usageDuration,
            onChanged: (v) =>
                controller.updateDraft((x) => x.copyWith(usageDuration: v)),
          ),
          _textField(
            context,
            label: 'الخدوش أو العيوب إن وجدت',
            initial: d.defectsNotes,
            maxLines: 2,
            onChanged: (v) =>
                controller.updateDraft((x) => x.copyWith(defectsNotes: v)),
          ),
        ],
      ],
    );
  }
}

class _Step4PricingStockDelivery extends StatelessWidget {
  final AppliancesListingEngineState state;
  final AppliancesListingEngineController controller;

  const _Step4PricingStockDelivery({
    required this.state,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final d = state.draft;
    return Column(
      children: [
        _card(
          context,
          title: 'أ. السعر',
          child: Column(
            children: [
              _textField(
                context,
                label: 'سعر البيع (ج.م) *',
                initial: d.price?.toStringAsFixed(0) ?? '',
                isNumber: true,
                onChanged: (v) => controller.updateDraft(
                  (x) => x.copyWith(price: double.tryParse(v)),
                ),
              ),
              _textField(
                context,
                label: 'السعر قبل الخصم (اختياري)',
                initial: d.originalPrice?.toStringAsFixed(0) ?? '',
                isNumber: true,
                onChanged: (v) => controller.updateDraft(
                  (x) => x.copyWith(originalPrice: double.tryParse(v)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _card(
          context,
          title: 'ب. المخزون والمتغيرات',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _textField(
                      context,
                      label: 'الكمية *',
                      initial: d.availableQuantity.toString(),
                      isNumber: true,
                      onChanged: (v) => controller.updateDraft(
                        (x) => x.copyWith(
                          availableQuantity: int.tryParse(v) ?? 1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _textField(
                      context,
                      label: 'SKU (اختياري)',
                      initial: d.sku,
                      onChanged: (v) =>
                          controller.updateDraft((x) => x.copyWith(sku: v)),
                    ),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: controller.addVariant,
                  icon: const Icon(Icons.add),
                  label: const Text('إضافة متغير (لون / مقاس)'),
                ),
              ),
              ...d.variants.asMap().entries.map((entry) {
                final idx = entry.key;
                final v = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: v.color,
                          decoration: const InputDecoration(labelText: 'اللون'),
                          onChanged: (val) => controller.updateVariant(
                            idx,
                            v.copyWith(color: val),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextFormField(
                          initialValue: v.size,
                          decoration: const InputDecoration(labelText: 'المقاس'),
                          onChanged: (val) => controller.updateVariant(
                            idx,
                            v.copyWith(size: val),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 64,
                        child: TextFormField(
                          initialValue: v.stock.toString(),
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'العدد'),
                          onChanged: (val) => controller.updateVariant(
                            idx,
                            v.copyWith(stock: int.tryParse(val) ?? 1),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.redAccent,
                        ),
                        onPressed: () => controller.removeVariant(idx),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _card(
          context,
          title: 'ج. الضمان والتوصيل',
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('يوجد ضمان'),
                value: d.hasWarranty,
                onChanged: (v) =>
                    controller.updateDraft((x) => x.copyWith(hasWarranty: v)),
              ),
              if (d.hasWarranty)
                _textField(
                  context,
                  label: 'مدة الضمان',
                  initial: d.warrantyDuration,
                  onChanged: (v) => controller.updateDraft(
                    (x) => x.copyWith(warrantyDuration: v),
                  ),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('التوصيل متاح'),
                value: d.deliveryAvailable,
                onChanged: (v) => controller.updateDraft(
                  (x) => x.copyWith(deliveryAvailable: v),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('يحتاج تركيب'),
                value: d.needsInstallation,
                onChanged: (v) => controller.updateDraft(
                  (x) => x.copyWith(needsInstallation: v),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Step5Review extends StatelessWidget {
  final AppliancesListingDraft draft;
  final int imageCount;

  const _Step5Review({required this.draft, required this.imageCount});

  @override
  Widget build(BuildContext context) {
    return _card(
      context,
      title: 'معاينة الإعلان للمشتري',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            draft.title.isEmpty ? 'اسم المنتج' : draft.title,
            style: TextStyle(
              color: DealOneTokens.textPrimaryOf(context),
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${draft.price?.toStringAsFixed(0) ?? '0'} ج.م',
            style: const TextStyle(
              color: Color(0xFFF59E0B),
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'التصنيف: ${draft.subcategory?.nameAr ?? '-'} • الحالة: ${draft.productType} • الصور: $imageCount',
            style: TextStyle(
              color: DealOneTokens.textSecondaryOf(context),
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'الكمية: ${draft.availableQuantity} • المتغيرات: ${draft.variants.length} • التوصيل: ${draft.deliveryAvailable ? 'متاح' : 'غير متاح'}',
            style: TextStyle(
              color: DealOneTokens.textSecondaryOf(context),
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            draft.description,
            style: TextStyle(color: DealOneTokens.textPrimaryOf(context)),
          ),
        ],
      ),
    );
  }
}

Widget _card(
  BuildContext context, {
  required String title,
  required Widget child,
}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: DealOneTokens.cardSurfaceOf(context),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: DealOneTokens.cardBorderOf(context)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: DealOneTokens.textPrimaryOf(context),
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

Widget _textField(
  BuildContext context, {
  required String label,
  String? helper,
  required String initial,
  bool isNumber = false,
  int maxLines = 1,
  required ValueChanged<String> onChanged,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      initialValue: initial,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        filled: true,
        fillColor: DealOneTokens.cardSurfaceOf(context),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onChanged: onChanged,
    ),
  );
}
