import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/locations/domain/models/location_model.dart';
import 'package:market_space/features/locations/presentation/widgets/location_picker_widget.dart';
import 'package:market_space/features/seller_settings/application/providers/seller_settings_providers.dart';
import 'package:market_space/features/seller_settings/domain/entities/seller_settings_entities.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Seller Business Profile & Dynamic Category-Specific Settings Page.
/// Strictly separated from User Profile (`User.fullName` / `User.email`).
class BusinessProfilePage extends ConsumerStatefulWidget {
  const BusinessProfilePage({super.key});

  @override
  ConsumerState<BusinessProfilePage> createState() =>
      _BusinessProfilePageState();
}

class _BusinessProfilePageState extends ConsumerState<BusinessProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _districtCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  LocationModel _selectedLocation = const LocationModel();
  final _websiteCtrl = TextEditingController();
  final _logoCtrl = TextEditingController();
  final _coverCtrl = TextEditingController();
  final _workingHoursCtrl = TextEditingController();
  final _facebookCtrl = TextEditingController();
  final _instagramCtrl = TextEditingController();

  String _businessType = 'individual';
  bool _initialized = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _cityCtrl.dispose();
    _districtCtrl.dispose();
    _addressCtrl.dispose();
    _websiteCtrl.dispose();
    _logoCtrl.dispose();
    _coverCtrl.dispose();
    _workingHoursCtrl.dispose();
    _facebookCtrl.dispose();
    _instagramCtrl.dispose();
    super.dispose();
  }

  void _populate(BusinessProfileEntity p) {
    if (_initialized) return;
    _initialized = true;
    _nameCtrl.text = p.businessName;
    _businessType = p.businessType == 'company' ? 'company' : 'individual';
    _descCtrl.text = p.description ?? '';
    _phoneCtrl.text = p.contactPhone ?? '';
    _emailCtrl.text = p.contactEmail ?? '';
    _cityCtrl.text = p.city ?? '';
    _districtCtrl.text = p.district ?? '';
    _addressCtrl.text = p.address ?? '';
    _websiteCtrl.text = p.websiteUrl ?? '';
    _logoCtrl.text = p.logoUrl ?? '';
    _coverCtrl.text = p.coverImageUrl ?? '';
    _workingHoursCtrl.text = p.workingHours['summary']?.toString() ?? '';
    _facebookCtrl.text = p.socialLinks['facebook'] ?? '';
    _instagramCtrl.text = p.socialLinks['instagram'] ?? '';
  }

  Future<void> _saveProfile() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    setState(() => _isSaving = true);
    try {
      final social = <String, String>{};
      if (_facebookCtrl.text.trim().isNotEmpty) {
        social['facebook'] = _facebookCtrl.text.trim();
      }
      if (_instagramCtrl.text.trim().isNotEmpty) {
        social['instagram'] = _instagramCtrl.text.trim();
      }

      final updated = await ref
          .read(sellerSettingsRepositoryProvider)
          .updateBusinessProfile({
            'businessName': _nameCtrl.text.trim(),
            'businessType': _businessType,
            'description': _descCtrl.text.trim(),
            'contactPhone': _phoneCtrl.text.trim(),
            if (_emailCtrl.text.trim().isNotEmpty)
              'contactEmail': _emailCtrl.text.trim(),
            'city': _cityCtrl.text.trim(),
            'district': _districtCtrl.text.trim(),
            'address': _addressCtrl.text.trim(),
            if (_selectedLocation.hasValidCoordinates)
              'latitude': _selectedLocation.latitude,
            if (_selectedLocation.hasValidCoordinates)
              'longitude': _selectedLocation.longitude,
            'websiteUrl': _websiteCtrl.text.trim(),
            'logoUrl': _logoCtrl.text.trim(),
            'coverImageUrl': _coverCtrl.text.trim(),
            'workingHours': {'summary': _workingHoursCtrl.text.trim()},
            'socialLinks': social,
          });

      ref.invalidate(businessProfileProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            updated.requiresReverificationReview
                ? (isArabic
                      ? 'تم حفظ الملف التجاري. تم تسجيل تغيير البيانات الموثّقة للمراجعة.'
                      : 'Business profile saved. Verified identity change logged for review.')
                : (isArabic
                      ? 'تم حفظ الملف التجاري بنجاح'
                      : 'Business profile saved successfully'),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ErrorPresenter.present(err, isArabic: isArabic).message,
          ),
          backgroundColor: DealOneTokens.dangerRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _editCategorySetting(
    BusinessProfileEntity profile,
    String slug,
  ) async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final current = profile.categorySettings[slug] ?? const <String, dynamic>{};
    final fieldDefs = _categoryFieldDefs(slug, isArabic);
    final controllers = {
      for (final f in fieldDefs)
        f.key: TextEditingController(text: current[f.key]?.toString() ?? ''),
    };

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          '${isArabic ? 'إعدادات قسم' : 'Settings:'} ${_categoryLabel(slug, isArabic)}',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: fieldDefs
                .map(
                  (f) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextField(
                      controller: controllers[f.key],
                      decoration: InputDecoration(
                        labelText: f.label,
                        border: const OutlineInputBorder(
                          borderRadius: AppRadii.md,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: DealOneTokens.navy,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isArabic ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );

    if (saved == true && mounted) {
      try {
        final payload = {
          for (final entry in controllers.entries)
            entry.key: entry.value.text.trim(),
        };
        await ref
            .read(sellerSettingsRepositoryProvider)
            .updateCategorySettings(slug, payload);
        ref.invalidate(businessProfileProvider);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'تم حفظ إعدادات القسم بنجاح'
                  : 'Category settings saved',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } catch (err) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ErrorPresenter.present(err, isArabic: isArabic).message,
            ),
            backgroundColor: DealOneTokens.dangerRed,
          ),
        );
      }
    }

    for (final c in controllers.values) {
      c.dispose();
    }
  }

  List<({String key, String label})> _categoryFieldDefs(
    String slug,
    bool isArabic,
  ) {
    switch (slug) {
      case 'real-estate':
        return [
          (
            key: 'agencyName',
            label: isArabic ? 'اسم المكتب العقاري' : 'Agency Name',
          ),
          (
            key: 'propertyTypes',
            label: isArabic ? 'أنواع العقارات' : 'Property Types',
          ),
          (
            key: 'coveredAreas',
            label: isArabic ? 'المناطق المغطاة' : 'Covered Areas',
          ),
          (
            key: 'licenseNumber',
            label: isArabic ? 'رقم الترخيص (اختياري)' : 'License Number',
          ),
        ];
      case 'building-materials':
        return [
          (
            key: 'storeName',
            label: isArabic ? 'اسم المتجر / المورد' : 'Store / Supplier Name',
          ),
          (
            key: 'materialSpecialties',
            label: isArabic ? 'أنواع المواد والتخصصات' : 'Material Specialties',
          ),
          (
            key: 'supplyAreas',
            label: isArabic ? 'مناطق التوريد' : 'Supply Areas',
          ),
          (
            key: 'deliveryInfo',
            label: isArabic ? 'معلومات التوصيل' : 'Delivery Info',
          ),
        ];
      case 'home-services':
        return [
          (
            key: 'serviceSpecialties',
            label: isArabic ? 'التخصصات والخدمات' : 'Service Specialties',
          ),
          (
            key: 'serviceAreas',
            label: isArabic ? 'مناطق تقديم الخدمة' : 'Service Areas',
          ),
          (
            key: 'availabilitySchedule',
            label: isArabic ? 'مواعيد التوافر' : 'Availability',
          ),
          (
            key: 'professionalAccreditation',
            label: isArabic ? 'الاعتماد المهني' : 'Accreditation',
          ),
        ];
      case 'home-appliances':
        return [
          (key: 'storeName', label: isArabic ? 'اسم المتجر' : 'Store Name'),
          (
            key: 'productTypes',
            label: isArabic ? 'أنواع المنتجات' : 'Product Types',
          ),
          (
            key: 'deliveryAreas',
            label: isArabic ? 'مناطق التوصيل' : 'Delivery Areas',
          ),
        ];
      case 'cars':
        return [
          (
            key: 'activityType',
            label: isArabic ? 'نوع النشاط (معرض / صيانة)' : 'Activity Type',
          ),
          (
            key: 'specialties',
            label: isArabic ? 'التخصصات والماركات' : 'Specialties',
          ),
          (
            key: 'serviceAreas',
            label: isArabic ? 'مناطق الخدمة' : 'Service Areas',
          ),
        ];
      case 'fashion':
        return [
          (
            key: 'storeName',
            label: isArabic ? 'اسم المتجر / البراند' : 'Store / Brand Name',
          ),
          (
            key: 'productTypes',
            label: isArabic ? 'أنواع المنتجات' : 'Product Types',
          ),
          (
            key: 'deliveryPolicy',
            label: isArabic ? 'سياسة التوصيل' : 'Delivery Policy',
          ),
        ];
      default:
        return const [];
    }
  }

  String _categoryLabel(String slug, bool isArabic) {
    switch (slug) {
      case 'real-estate':
        return isArabic ? 'العقارات والأراضي' : 'Real Estate & Land';
      case 'building-materials':
        return isArabic
            ? 'مواد البناء والكهرباء'
            : 'Building Materials & Electricity';
      case 'home-services':
        return isArabic ? 'الخدمات والهندسة' : 'Services & Engineering';
      case 'home-appliances':
        return isArabic ? 'الأجهزة والديكور' : 'Appliances & Decor';
      case 'cars':
        return isArabic ? 'السيارات والصيانة' : 'Cars & Maintenance';
      case 'fashion':
        return isArabic ? 'الأزياء والإكسسوارات' : 'Fashion & Accessories';
      default:
        return slug;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final profileAsync = ref.watch(businessProfileProvider);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        elevation: 0,
        title: Text(
          isArabic ? 'الملف التجاري' : 'Business Profile',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: DealOneTokens.textPrimaryOf(context),
          ),
        ),
      ),
      body: profileAsync.when(
        loading: () => const Center(child: AppLoadingIndicator()),
        error: (err, _) => DealOneErrorStateView(
          error: err,
          onRetry: () => ref.invalidate(businessProfileProvider),
        ),
        data: (profile) {
          _populate(profile);
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                // Logo & Cover Preview
                if (_coverCtrl.text.trim().isNotEmpty ||
                    _logoCtrl.text.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: ClipRRect(
                      borderRadius: AppRadii.lg,
                      child: SizedBox(
                        height: 120,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (_coverCtrl.text.trim().isNotEmpty)
                              AppNetworkImage(
                                imageUrl: _coverCtrl.text.trim(),
                                fit: BoxFit.cover,
                              )
                            else
                              Container(
                                color: DealOneTokens.navy.withValues(
                                  alpha: 0.12,
                                ),
                              ),
                            if (_logoCtrl.text.trim().isNotEmpty)
                              Align(
                                alignment: AlignmentDirectional.bottomStart,
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: ClipRRect(
                                    borderRadius: AppRadii.md,
                                    child: SizedBox(
                                      width: 56,
                                      height: 56,
                                      child: AppNetworkImage(
                                        imageUrl: _logoCtrl.text.trim(),
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                TextFormField(
                  key: const Key('business_name_field'),
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    labelText: isArabic
                        ? 'اسم النشاط التجاري'
                        : 'Business Name',
                    border: const OutlineInputBorder(borderRadius: AppRadii.md),
                  ),
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? (isArabic ? 'أدخل اسم النشاط' : 'Enter business name')
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(
                      value: 'individual',
                      label: Text(isArabic ? 'فردي' : 'Individual'),
                      icon: const Icon(Icons.person_outline_rounded, size: 18),
                    ),
                    ButtonSegment(
                      value: 'company',
                      label: Text(isArabic ? 'شركة / نشاط تجاري' : 'Company'),
                      icon: const Icon(Icons.business_outlined, size: 18),
                    ),
                  ],
                  selected: {_businessType},
                  onSelectionChanged: (s) =>
                      setState(() => _businessType = s.first),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: isArabic
                        ? 'وصف النشاط التجاري'
                        : 'Business Description',
                    border: const OutlineInputBorder(borderRadius: AppRadii.md),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: isArabic
                              ? 'هاتف التواصل التجاري'
                              : 'Contact Phone',
                          border: const OutlineInputBorder(
                            borderRadius: AppRadii.md,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: isArabic
                              ? 'بريد النشاط'
                              : 'Business Email',
                          border: const OutlineInputBorder(
                            borderRadius: AppRadii.md,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _cityCtrl,
                        decoration: InputDecoration(
                          labelText: isArabic ? 'المدينة' : 'City',
                          border: const OutlineInputBorder(
                            borderRadius: AppRadii.md,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _districtCtrl,
                        decoration: InputDecoration(
                          labelText: isArabic ? 'المنطقة / الحي' : 'District',
                          border: const OutlineInputBorder(
                            borderRadius: AppRadii.md,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                LocationPickerWidget(
                  title: isArabic ? 'موقع النشاط التجاري' : 'Business Location',
                  value: _selectedLocation,
                  showGovernorateCityDropdowns: false,
                  onChanged: (loc) {
                    setState(() {
                      _selectedLocation = loc;
                      if (loc.city != null && loc.city!.isNotEmpty) {
                        _cityCtrl.text = loc.city!;
                      }
                      if (loc.district != null && loc.district!.isNotEmpty) {
                        _districtCtrl.text = loc.district!;
                      }
                      if (loc.displayAddress.isNotEmpty) {
                        _addressCtrl.text = loc.displayAddress;
                      }
                    });
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _workingHoursCtrl,
                  decoration: InputDecoration(
                    labelText: isArabic
                        ? 'ساعات العمل (مثال: يومياً 9 ص - 10 م)'
                        : 'Working Hours',
                    border: const OutlineInputBorder(borderRadius: AppRadii.md),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _websiteCtrl,
                  decoration: InputDecoration(
                    labelText: isArabic
                        ? 'الموقع الإلكتروني (اختياري)'
                        : 'Website URL',
                    border: const OutlineInputBorder(borderRadius: AppRadii.md),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _facebookCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Facebook',
                          border: OutlineInputBorder(borderRadius: AppRadii.md),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _instagramCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Instagram',
                          border: OutlineInputBorder(borderRadius: AppRadii.md),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('save_business_profile_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: DealOneTokens.navy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadii.md,
                      ),
                    ),
                    onPressed: _isSaving ? null : _saveProfile,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      isArabic ? 'حفظ الملف التجاري' : 'Save Business Profile',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                if (profile.approvedCategories.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    isArabic
                        ? 'إعدادات الأقسام المعتمدة'
                        : 'Approved Category Settings',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: DealOneTokens.textPrimaryOf(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ...profile.approvedCategories.map(
                    (slug) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      color: DealOneTokens.cardSurfaceOf(context),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadii.md,
                        side: BorderSide(
                          color: DealOneTokens.cardBorderOf(context),
                        ),
                      ),
                      child: ListTile(
                        title: Text(
                          _categoryLabel(slug, isArabic),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          isArabic
                              ? 'تخصيص بيانات النشاط لهذا القسم'
                              : 'Configure business details for this category',
                          style: TextStyle(
                            fontSize: 12,
                            color: DealOneTokens.textSecondaryOf(context),
                          ),
                        ),
                        trailing: const Icon(Icons.tune_rounded),
                        onTap: () => _editCategorySetting(profile, slug),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
