import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_navigation_shell.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/accounts/presentation/providers/seller_category_permissions_provider.dart';
import 'package:market_space/features/categories/domain/entities/category_entity.dart';
import 'package:market_space/features/categories/presentation/providers/categories_providers.dart';
import 'package:market_space/features/listings/data/dto/listing_dto.dart';
import 'package:market_space/features/listings/presentation/providers/listings_providers.dart';
import 'package:market_space/features/listings/presentation/providers/seller_management_providers.dart';
import 'package:market_space/features/locations/domain/models/location_model.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/locations/presentation/widgets/location_picker_widget.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';
import 'package:market_space/features/media/presentation/providers/media_upload_provider.dart';
import 'package:market_space/features/media/presentation/widgets/media_picker_upload_section.dart';

/// Advertisement Creation Flow enforcing:
/// 1. Backend-verified independent seller category authorization (never hardcoded).
/// 2. Select advertisement type -> filter ONLY seller-authorized compatible categories.
/// 3. Select subcategory -> load dynamic form schema (`GET /categories/:slug/fields`).
/// 4. Single-page form with collapsible sections.
/// 5. Preview advertisement.
/// 6. Save as Draft OR Submit for mandatory Administrator Review.
class CreateListingPage extends ConsumerStatefulWidget {
  final String categorySlug;
  final String listingKind;
  final Map<String, dynamic>? initialCopyDraft;

  const CreateListingPage({
    super.key,
    required this.categorySlug,
    this.listingKind = 'sale',
    this.initialCopyDraft,
  });

  @override
  ConsumerState<CreateListingPage> createState() => _CreateListingPageState();
}

class _CreateListingPageState extends ConsumerState<CreateListingPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();

  String? _selectedListingKind;
  String? _selectedSectionSlug;
  String? _selectedSubcategoryId;
  String? _selectedSubcategorySlug;
  String? _selectedSubcategoryLabel;
  int? _selectedCityId;
  String? _selectedCityLabel;
  LocationModel _selectedLocation = const LocationModel();

  final Map<String, dynamic> _dynamicValues = <String, dynamic>{};

  bool _isSubmitting = false;
  bool _isRequestingCategory = false;
  String? _errorMessage;

  static const Map<String, ({String ar, String en, IconData icon})>
  _listingKindMeta = {
    'sale': (ar: 'للبيع', en: 'For Sale', icon: Icons.sell_outlined),
    'rent': (ar: 'للإيجار', en: 'For Rent', icon: Icons.key_outlined),
    'product': (ar: 'منتج', en: 'Product', icon: Icons.inventory_2_outlined),
    'service': (
      ar: 'خدمة',
      en: 'Service',
      icon: Icons.miscellaneous_services_outlined,
    ),
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(mediaUploadProvider.notifier).reset();
      }
    });
    _selectedListingKind = widget.listingKind.trim().isNotEmpty
        ? widget.listingKind.trim().toLowerCase()
        : 'sale';
    final copyDraft = widget.initialCopyDraft;
    if (copyDraft != null) {
      final copiedTitle = copyDraft['title']?.toString().trim() ?? '';
      if (copiedTitle.isNotEmpty) {
        _titleController.text = copiedTitle;
      }
      final copiedDesc = copyDraft['description']?.toString().trim() ?? '';
      if (copiedDesc.isNotEmpty) {
        _descriptionController.text = copiedDesc;
      }
      final rawPrice = copyDraft['price'];
      if (rawPrice is num && rawPrice >= 0) {
        _priceController.text = rawPrice == rawPrice.roundToDouble()
            ? rawPrice.toInt().toString()
            : rawPrice.toString();
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _ensureSelectionsAligned(SellerCategoryPermissionsSummary summary) {
    final availableKinds = summary.availableListingKinds;
    if (availableKinds.isEmpty) return;

    if (_selectedListingKind == null ||
        !availableKinds.contains(_selectedListingKind)) {
      _selectedListingKind = availableKinds.first;
    }

    final compatibleSections = summary.approvedForListingKind(
      _selectedListingKind!,
    );
    if (compatibleSections.isEmpty) return;

    final preferredSlug = MapCategoryRegistry.normalizeSlug(
      widget.categorySlug,
    );
    final currentStillValid =
        _selectedSectionSlug != null &&
        compatibleSections.any((s) => s.categorySlug == _selectedSectionSlug);

    if (!currentStillValid) {
      final preferredMatch = compatibleSections.where(
        (s) => s.categorySlug == preferredSlug,
      );
      _selectedSectionSlug = preferredMatch.isNotEmpty
          ? preferredMatch.first.categorySlug
          : compatibleSections.first.categorySlug;
      _selectedSubcategoryId = null;
      _selectedSubcategorySlug = null;
      _selectedSubcategoryLabel = null;
      _dynamicValues.clear();
    }
  }

  Future<void> _submit({required bool saveAsDraft}) async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    if (!saveAsDraft && !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    if (saveAsDraft && _titleController.text.trim().length < 10) {
      setState(() {
        _errorMessage = isArabic
            ? 'أدخل عنواناً لا يقل عن 10 أحرف لحفظ المسودة'
            : 'Enter a title of at least 10 characters to save a draft';
      });
      return;
    }
    if (saveAsDraft && _descriptionController.text.trim().length < 20) {
      setState(() {
        _errorMessage = isArabic
            ? 'أدخل وصفاً لا يقل عن 20 حرفاً لحفظ المسودة'
            : 'Enter a description of at least 20 characters to save a draft';
      });
      return;
    }
    if (_selectedSubcategoryId == null || _selectedCityId == null) {
      setState(() {
        _errorMessage = isArabic
            ? 'يرجى اختيار القسم الفرعي والمدينة'
            : 'Please select subcategory and city';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final price = double.tryParse(_priceController.text.trim()) ?? 0;
      final sectionSlug =
          _selectedSectionSlug ??
          MapCategoryRegistry.normalizeSlug(widget.categorySlug);

      // Collect confirmed media keys from the upload provider
      final mediaState = ref.read(mediaUploadProvider);
      final mediaKeys = mediaState.confirmedImageStorageKeys;
      final videoStreamUid = mediaState.confirmedVideoStreamUid;

      await ref
          .read(listingsRepositoryProvider)
          .createListing(
            CreateListingDto(
              categoryId: _selectedSubcategoryId!,
              cityId: _selectedCityId!,
              title: _titleController.text.trim(),
              description: _descriptionController.text.trim(),
              price: price,
              listingKind: _selectedListingKind ?? 'sale',
              saveAsDraft: saveAsDraft,
              mediaKeys: mediaKeys,
              location: _selectedLocation,
              attributes: {
                ..._dynamicValues,
                'listingKind': _selectedListingKind ?? 'sale',
                'videoStreamUid': ?videoStreamUid,
              },
            ),
          );
      ref.invalidate(sellerListingsControllerProvider(sectionSlug));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saveAsDraft
                ? (isArabic
                      ? 'تم حفظ الإعلان كمسودة بنجاح'
                      : 'Advertisement saved as draft')
                : (isArabic
                      ? 'تم إرسال الإعلان لمراجعة الإدارة قبل النشر'
                      : 'Advertisement submitted for administrator review'),
          ),
        ),
      );
      if (context.canPop()) {
        context.pop(true);
      } else {
        context.go(RouteNames.root);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _showPreviewSheet(
    SellerCategoryPermissionsSummary summary,
    bool isArabic,
  ) async {
    final sectionItem = summary.permissions.firstWhere(
      (p) => p.categorySlug == _selectedSectionSlug,
      orElse: () => summary.permissions.first,
    );
    final kindMeta = _listingKindMeta[_selectedListingKind];
    final kindLabel = kindMeta == null
        ? (_selectedListingKind ?? '')
        : (isArabic ? kindMeta.ar : kindMeta.en);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(Icons.visibility_outlined, color: DealOneTokens.navy),
                    const SizedBox(width: 8),
                    Text(
                      isArabic ? 'معاينة الإعلان قبل الإرسال' : 'Ad Preview',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: AppRadii.md,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        color: Color(0xFF92400E),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isArabic
                              ? 'سيخضع هذا الإعلان لمراجعة وموافقة الإدارة قبل ظهوره للعامة.'
                              : 'This advertisement requires explicit administrator approval before becoming public.',
                          style: const TextStyle(
                            color: Color(0xFF92400E),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(label: Text(kindLabel)),
                    Chip(
                      label: Text(
                        isArabic ? sectionItem.labelAr : sectionItem.labelEn,
                      ),
                    ),
                    if (_selectedSubcategoryLabel != null)
                      Chip(label: Text(_selectedSubcategoryLabel!)),
                    if (_selectedCityLabel != null)
                      Chip(label: Text(_selectedCityLabel!)),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _titleController.text.trim().isEmpty
                      ? (isArabic ? 'بدون عنوان بعد' : 'Untitled')
                      : _titleController.text.trim(),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_priceController.text.trim().isEmpty ? '0' : _priceController.text.trim()} ${isArabic ? 'ج.م' : 'EGP'}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: DealOneTokens.navy,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _descriptionController.text.trim().isEmpty
                      ? (isArabic ? 'بدون وصف بعد' : 'No description yet')
                      : _descriptionController.text.trim(),
                  style: TextStyle(
                    fontSize: 13.5,
                    color: DealOneTokens.textSecondaryOf(ctx),
                  ),
                ),
                if (_dynamicValues.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  const Divider(),
                  ..._dynamicValues.entries.map(
                    (e) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            e.key,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text('${e.value}'),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          _submit(saveAsDraft: true);
                        },
                        child: Text(isArabic ? 'حفظ كمسودة' : 'Save Draft'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          _submit(saveAsDraft: false);
                        },
                        child: Text(
                          isArabic ? 'إرسال للمراجعة' : 'Submit for Review',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openRequestCategorySheet(
    SellerCategoryPermissionsSummary summary,
    bool isArabic,
  ) async {
    final requestable = summary.permissions
        .where(
          (p) =>
              p.status == SellerCategoryPermissionStatus.notRequested ||
              p.status == SellerCategoryPermissionStatus.rejected,
        )
        .toList();

    final selectedSlugs = <String>{};
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isArabic
                      ? 'طلب تفعيل أقسام إضافية'
                      : 'Request Category Approval',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isArabic
                      ? 'اختر الأقسام التي ترغب في الإعلان بها ليقوم فريق الإدارة بمراجعتها واعتمادها بشكل مستقل.'
                      : 'Select the sections you want to advertise in for independent administrator approval.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: DealOneTokens.textSecondaryOf(ctx),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (requestable.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      isArabic
                          ? 'جميع الأقسام إما معتمدة أو قيد المراجعة حالياً.'
                          : 'All sections are already approved or pending review.',
                    ),
                  )
                else
                  ...requestable.map(
                    (perm) => CheckboxListTile(
                      value: selectedSlugs.contains(perm.categorySlug),
                      onChanged: (checked) {
                        setSheetState(() {
                          if (checked == true) {
                            selectedSlugs.add(perm.categorySlug);
                          } else {
                            selectedSlugs.remove(perm.categorySlug);
                          }
                        });
                      },
                      title: Text(isArabic ? perm.labelAr : perm.labelEn),
                      subtitle: Text(perm.status.label(isArabic)),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: selectedSlugs.isEmpty || _isRequestingCategory
                        ? null
                        : () async {
                            setState(() => _isRequestingCategory = true);
                            try {
                              await ref
                                  .read(
                                    sellerCategoryPermissionsRepositoryProvider,
                                  )
                                  .requestCategoryPermissions(
                                    categories: selectedSlugs.toList(),
                                  );
                              ref.invalidate(sellerCategoryPermissionsProvider);
                              if (!ctx.mounted) return;
                              Navigator.of(ctx).pop();
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isArabic
                                        ? 'تم إرسال طلب تفعيل القسم للمراجعة'
                                        : 'Category approval request submitted',
                                  ),
                                ),
                              );
                            } finally {
                              if (mounted) {
                                setState(() => _isRequestingCategory = false);
                              }
                            }
                          },
                    child: Text(
                      isArabic ? 'إرسال طلب التفعيل' : 'Submit Request',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCollapsibleSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
    bool initiallyExpanded = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Material(
        color: AppColors.surfaceOf(context),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.lg,
          side: BorderSide(color: AppColors.borderOf(context)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: initiallyExpanded,
            leading: Icon(icon, color: DealOneTokens.navy),
            title: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: children,
          ),
        ),
      ),
    );
  }

  Widget _buildDynamicField(CategoryField field, bool isArabic) {
    final label = isArabic ? field.labelAr : field.labelEn;
    final requiredLabel = field.isRequired ? '$label *' : label;

    switch (field.fieldType) {
      case CategoryFieldType.boolean:
        final val = _dynamicValues[field.fieldKey] == true;
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(requiredLabel),
          value: val,
          onChanged: (v) => setState(() => _dynamicValues[field.fieldKey] = v),
        );
      case CategoryFieldType.select:
        final current = _dynamicValues[field.fieldKey]?.toString();
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: DropdownButtonFormField<String>(
            initialValue: field.options.contains(current) ? current : null,
            decoration: InputDecoration(labelText: requiredLabel),
            items: field.options
                .map((opt) => DropdownMenuItem(value: opt, child: Text(opt)))
                .toList(),
            validator: (v) => field.isRequired && (v == null || v.isEmpty)
                ? (isArabic ? 'هذا الحقل مطلوب' : 'Required field')
                : null,
            onChanged: (v) =>
                setState(() => _dynamicValues[field.fieldKey] = v),
          ),
        );
      case CategoryFieldType.multiSelect:
        final selected = List<String>.from(
          (_dynamicValues[field.fieldKey] as List?) ?? const [],
        );
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                requiredLabel,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: field.options.map((opt) {
                  final isOn = selected.contains(opt);
                  return FilterChip(
                    label: Text(opt),
                    selected: isOn,
                    onSelected: (v) {
                      setState(() {
                        if (v) {
                          selected.add(opt);
                        } else {
                          selected.remove(opt);
                        }
                        _dynamicValues[field.fieldKey] = selected;
                      });
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        );
      case CategoryFieldType.number:
      case CategoryFieldType.text:
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: TextFormField(
            initialValue: _dynamicValues[field.fieldKey]?.toString() ?? '',
            keyboardType: field.fieldType == CategoryFieldType.number
                ? TextInputType.number
                : TextInputType.text,
            decoration: InputDecoration(labelText: requiredLabel),
            validator: (v) {
              if (field.isRequired && (v == null || v.trim().isEmpty)) {
                return isArabic ? 'هذا الحقل مطلوب' : 'Required field';
              }
              if (field.fieldType == CategoryFieldType.number &&
                  v != null &&
                  v.trim().isNotEmpty &&
                  double.tryParse(v.trim()) == null) {
                return isArabic ? 'أدخل رقماً صحيحاً' : 'Enter a valid number';
              }
              return null;
            },
            onChanged: (v) {
              if (field.fieldType == CategoryFieldType.number) {
                _dynamicValues[field.fieldKey] = num.tryParse(v.trim()) ?? v;
              } else {
                _dynamicValues[field.fieldKey] = v.trim();
              }
            },
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final permissionsAsync = ref.watch(sellerCategoryPermissionsProvider);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      extendBody: true,
      bottomNavigationBar: const DealOneSellerTabBottomBar(activeIndex: 1),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic ? 'إضافة إعلان جديد' : 'Create Advertisement',
              showBackButton: Navigator.of(context).canPop(),
            ),
            Expanded(
              child: permissionsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(
                  child: _GateMessageCard(
                    icon: Icons.cloud_off_rounded,
                    title: isArabic
                        ? 'تعذر التحقق من صلاحيات الأقسام'
                        : 'Could not verify category permissions',
                    subtitle: err.toString(),
                    actionLabel: isArabic ? 'إعادة المحاولة' : 'Retry',
                    onAction: () =>
                        ref.invalidate(sellerCategoryPermissionsProvider),
                  ),
                ),
                data: (summary) {
                  // Rule C: If the seller has no approved categories (or account not approved),
                  // prevent ad creation and show a clear explanation + action.
                  if (!summary.sellerAccountApproved) {
                    return Center(
                      key: const Key('create_listing_account_not_verified'),
                      child: _GateMessageCard(
                        icon: Icons.verified_user_outlined,
                        title: isArabic
                            ? 'توثيق حساب البائع مطلوب'
                            : 'Seller Verification Required',
                        subtitle: isArabic
                            ? 'يجب توثيق حسابك كبائع واعتماد قسم واحد على الأقل من الإدارة قبل إضافة إعلان.'
                            : 'Your seller account must be verified and have at least one approved category before creating ads.',
                        actionLabel: isArabic
                            ? 'التوجه للتوثيق'
                            : 'Verify Account',
                        onAction: () =>
                            context.push(RouteNames.sellerVerification),
                      ),
                    );
                  }

                  if (!summary.hasApprovedCategories) {
                    return SingleChildScrollView(
                      key: const Key('create_listing_no_approved_categories'),
                      padding: EdgeInsets.all(hPad),
                      child: Column(
                        children: [
                          _GateMessageCard(
                            icon: Icons.category_outlined,
                            title: isArabic
                                ? 'لا توجد أقسام معتمدة لحسابك بعد'
                                : 'No Approved Categories Yet',
                            subtitle: isArabic
                                ? 'موافقة حساب البائع لا تفتح جميع الأقسام تلقائياً. اطلب تفعيل القسم الذي تعمل به ليقوم فريق الإدارة بمراجعته.'
                                : 'Seller verification does not automatically unlock all sections. Request approval for the categories you sell in.',
                            actionLabel: isArabic
                                ? 'طلب تفعيل قسم'
                                : 'Request Category Approval',
                            onAction: () =>
                                _openRequestCategorySheet(summary, isArabic),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ...summary.permissions.map(
                            (p) => ListTile(
                              dense: true,
                              title: Text(isArabic ? p.labelAr : p.labelEn),
                              trailing: Chip(
                                label: Text(p.status.label(isArabic)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  _ensureSelectionsAligned(summary);
                  final availableKinds = summary.availableListingKinds;
                  final compatibleSections = summary.approvedForListingKind(
                    _selectedListingKind!,
                  );
                  final activeSectionSlug = _selectedSectionSlug!;
                  final categoryAsync = ref.watch(
                    categoryBySlugProvider(activeSectionSlug),
                  );
                  final fieldsSlug =
                      _selectedSubcategorySlug ?? activeSectionSlug;
                  final fieldsAsync = ref.watch(
                    categoryFieldsProvider(fieldsSlug),
                  );
                  final govAsync = ref.watch(governoratesProvider);

                  return Form(
                    key: _formKey,
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 32),
                      children: [
                        // Mandatory Admin Review Notice Banner
                        Container(
                          margin: const EdgeInsets.only(bottom: AppSpacing.md),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: DealOneTokens.navy.withValues(alpha: 0.08),
                            borderRadius: AppRadii.md,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.shield_outlined,
                                color: DealOneTokens.navy,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  isArabic
                                      ? 'يتم مراجعة كل إعلان جديد واعتماده من الإدارة قبل نشره.'
                                      : 'Every new advertisement is reviewed and approved by an administrator before publication.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: DealOneTokens.textPrimaryOf(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_errorMessage != null) ...[
                          Container(
                            margin: const EdgeInsets.only(
                              bottom: AppSpacing.md,
                            ),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEE2E2),
                              borderRadius: AppRadii.md,
                            ),
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(color: Color(0xFFB91C1C)),
                            ),
                          ),
                        ],

                        // Section 1: Ad Type, Authorized Category & Subcategory
                        _buildCollapsibleSection(
                          title: isArabic
                              ? '1. نوع الإعلان والقسم المصرّح به'
                              : '1. Ad Type & Authorized Category',
                          icon: Icons.category_rounded,
                          children: [
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                isArabic ? 'نوع الإعلان' : 'Advertisement Type',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: availableKinds.map((kind) {
                                final meta = _listingKindMeta[kind];
                                final isSelected = _selectedListingKind == kind;
                                return ChoiceChip(
                                  key: Key('ad_type_chip_$kind'),
                                  label: Text(
                                    meta == null
                                        ? kind
                                        : (isArabic ? meta.ar : meta.en),
                                  ),
                                  selected: isSelected,
                                  onSelected: (_) {
                                    setState(() {
                                      _selectedListingKind = kind;
                                      _ensureSelectionsAligned(summary);
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            DropdownButtonFormField<String>(
                              key: ValueKey<String>(
                                'authorized_section_${_selectedListingKind}_${compatibleSections.length}',
                              ),
                              initialValue: _selectedSectionSlug,
                              decoration: InputDecoration(
                                labelText: isArabic
                                    ? 'القسم المعتمد'
                                    : 'Authorized Category',
                              ),
                              items: compatibleSections
                                  .map(
                                    (s) => DropdownMenuItem(
                                      value: s.categorySlug,
                                      child: Text(
                                        isArabic ? s.labelAr : s.labelEn,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (slug) {
                                if (slug == null) return;
                                setState(() {
                                  _selectedSectionSlug = slug;
                                  _selectedSubcategoryId = null;
                                  _selectedSubcategorySlug = null;
                                  _selectedSubcategoryLabel = null;
                                  _dynamicValues.clear();
                                });
                              },
                            ),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: TextButton.icon(
                                onPressed: () => _openRequestCategorySheet(
                                  summary,
                                  isArabic,
                                ),
                                icon: const Icon(
                                  Icons.add_business_outlined,
                                  size: 16,
                                ),
                                label: Text(
                                  isArabic
                                      ? 'طلب تفعيل قسم آخر'
                                      : 'Request Another Category',
                                ),
                              ),
                            ),
                            categoryAsync.when(
                              loading: () => const LinearProgressIndicator(),
                              error: (_, _) => const SizedBox.shrink(),
                              data: (cat) {
                                final options = cat.subcategories.isNotEmpty
                                    ? cat.subcategories
                                    : [cat];
                                if (_selectedSubcategoryId == null ||
                                    !options.any(
                                      (c) => c.id == _selectedSubcategoryId,
                                    )) {
                                  _selectedSubcategoryId = options.first.id;
                                  _selectedSubcategorySlug = options.first.slug;
                                  _selectedSubcategoryLabel = isArabic
                                      ? options.first.nameAr
                                      : options.first.nameEn;
                                }
                                return DropdownButtonFormField<String>(
                                  key: ValueKey<String>(
                                    'subcategory_$activeSectionSlug',
                                  ),
                                  initialValue: _selectedSubcategoryId,
                                  decoration: InputDecoration(
                                    labelText: isArabic
                                        ? 'القسم الفرعي'
                                        : 'Subcategory',
                                  ),
                                  items: options
                                      .map(
                                        (c) => DropdownMenuItem(
                                          value: c.id,
                                          child: Text(
                                            isArabic ? c.nameAr : c.nameEn,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) {
                                    if (v == null) return;
                                    final chosen = options.firstWhere(
                                      (c) => c.id == v,
                                    );
                                    setState(() {
                                      _selectedSubcategoryId = chosen.id;
                                      _selectedSubcategorySlug = chosen.slug;
                                      _selectedSubcategoryLabel = isArabic
                                          ? chosen.nameAr
                                          : chosen.nameEn;
                                      _dynamicValues.clear();
                                    });
                                  },
                                );
                              },
                            ),
                          ],
                        ),

                        // Section 2: Basic Details & Location
                        _buildCollapsibleSection(
                          title: isArabic
                              ? '2. البيانات الأساسية والموقع'
                              : '2. Basic Details & Location',
                          icon: Icons.description_outlined,
                          children: [
                            TextFormField(
                              controller: _titleController,
                              decoration: InputDecoration(
                                labelText: isArabic
                                    ? 'عنوان الإعلان *'
                                    : 'Advertisement Title *',
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().length < 10)
                                  ? (isArabic
                                        ? 'العنوان يجب ألا يقل عن 10 أحرف'
                                        : 'Title must be at least 10 characters')
                                  : null,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            TextFormField(
                              controller: _descriptionController,
                              maxLines: 4,
                              decoration: InputDecoration(
                                labelText: isArabic
                                    ? 'الوصف التفصيلي *'
                                    : 'Detailed Description *',
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().length < 20)
                                  ? (isArabic
                                        ? 'الوصف يجب ألا يقل عن 20 حرفاً'
                                        : 'Description must be at least 20 characters')
                                  : null,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            TextFormField(
                              controller: _priceController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: isArabic
                                    ? 'السعر (جنيه مصري) *'
                                    : 'Price (EGP) *',
                              ),
                              validator: (v) {
                                final n = double.tryParse((v ?? '').trim());
                                if (n == null || n < 0) {
                                  return isArabic
                                      ? 'أدخل سعراً صحيحاً'
                                      : 'Enter a valid price';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: AppSpacing.md),
                            govAsync.when(
                              loading: () => const LinearProgressIndicator(),
                              error: (_, _) => const SizedBox.shrink(),
                              data: (govs) {
                                final cities = govs
                                    .expand((g) => g.cities)
                                    .toList();
                                if (cities.isEmpty) {
                                  return const SizedBox.shrink();
                                }
                                if (_selectedCityId == null) {
                                  _selectedCityId = cities.first.id;
                                  _selectedCityLabel = isArabic
                                      ? cities.first.nameAr
                                      : cities.first.nameEn;
                                }
                                return LocationPickerWidget(
                                  title: isArabic
                                      ? 'موقع الإعلان *'
                                      : 'Listing Location *',
                                  value:
                                      _selectedLocation.cityId == null &&
                                          _selectedCityId != null
                                      ? _selectedLocation.copyWith(
                                          cityId: _selectedCityId,
                                          city: _selectedCityLabel,
                                        )
                                      : _selectedLocation,
                                  onChanged: (loc) {
                                    setState(() {
                                      _selectedLocation = loc;
                                      if (loc.cityId != null) {
                                        _selectedCityId = loc.cityId;
                                        _selectedCityLabel = loc.city;
                                      }
                                    });
                                  },
                                );
                              },
                            ),
                          ],
                        ),

                        // Section 3: Dynamic Category Schema Fields
                        _buildCollapsibleSection(
                          title: isArabic
                              ? '3. مواصفات القسم'
                              : '3. Category Specifications',
                          icon: Icons.tune_rounded,
                          children: [
                            fieldsAsync.when(
                              loading: () => const LinearProgressIndicator(),
                              error: (_, _) => Text(
                                isArabic ? 'لا توجد مواصفات إضافية لهذا القسم' : 'No additional specifications for this category',
                              ),
                              data: (fields) {
                                if (fields.isEmpty) {
                                  return Text(
                                    isArabic
                                        ? 'لا توجد حقول إضافية مطلوبة لهذا القسم الفرعي.'
                                        : 'No additional fields required for this subcategory.',
                                  );
                                }
                                return Column(
                                  children: fields
                                      .map(
                                        (f) => _buildDynamicField(f, isArabic),
                                      )
                                      .toList(),
                                );
                              },
                            ),
                          ],
                        ),

                        // Section 4: Media (Images & Video)
                        _buildCollapsibleSection(
                          title: isArabic
                              ? '4. الصور والفيديو'
                              : '4. Photos & Video',
                          icon: Icons.perm_media_outlined,
                          children: const [MediaPickerUploadSection()],
                        ),

                        const SizedBox(height: AppSpacing.sm),

                        // Preview Button (Step 6)
                        OutlinedButton.icon(
                          key: const Key('create_listing_preview_btn'),
                          onPressed: _isSubmitting
                              ? null
                              : () => _showPreviewSheet(summary, isArabic),
                          icon: const Icon(Icons.visibility_outlined),
                          label: Text(
                            isArabic ? 'معاينة الإعلان' : 'Preview Ad',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),

                        // Save as Draft & Submit for Review Buttons (Step 7)
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                key: const Key('create_listing_draft_btn'),
                                onPressed: _isSubmitting
                                    ? null
                                    : () => _submit(saveAsDraft: true),
                                child: Text(
                                  isArabic ? 'حفظ كمسودة' : 'Save as Draft',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton(
                                key: const Key('create_listing_submit_btn'),
                                onPressed: _isSubmitting
                                    ? null
                                    : () => _submit(saveAsDraft: false),
                                child: _isSubmitting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        isArabic
                                            ? 'إرسال للمراجعة'
                                            : 'Submit for Review',
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GateMessageCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  const _GateMessageCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 52, color: DealOneTokens.navy),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: DealOneTokens.textSecondaryOf(context),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}
