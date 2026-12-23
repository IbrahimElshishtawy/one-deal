import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' as intl;
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/appliances_decor/seller_studio/presentation/pages/appliances_edit_product_page.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/application/providers/property_workspace_providers.dart';
import 'package:market_space/features/seller_center/application/providers/seller_center_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_states_widgets.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Normalizes Arabic-Indic digits (`٠-٩`) and strips thousands separators
/// before parsing a numeric price value.
double? parseLocalizedPrice(String raw) {
  const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
  final buf = StringBuffer();
  for (final ch in raw.trim().split('')) {
    final idx = arabicDigits.indexOf(ch);
    if (idx >= 0) {
      buf.write(idx);
    } else if (ch == ',' || ch == '٬' || ch == ' ') {
      continue;
    } else if (ch == '٫') {
      buf.write('.');
    } else {
      buf.write(ch);
    }
  }
  return double.tryParse(buf.toString());
}

String formatPriceWithCommas(num value) {
  final fmt = intl.NumberFormat('#,##0.##', 'en_US');
  return fmt.format(value);
}

/// Screen 3 — Edit Property (`/seller-center/listings/:listingId/edit`).
/// Organized into collapsible sections with dirty-state tracking, price
/// formatting, graceful missing-coordinates handling, and media navigation.
class SellerEditListingPage extends ConsumerStatefulWidget {
  final String listingId;
  final bool submitAfterSave;

  const SellerEditListingPage({
    super.key,
    required this.listingId,
    this.submitAfterSave = false,
  });

  @override
  ConsumerState<SellerEditListingPage> createState() =>
      _SellerEditListingPageState();
}

class _SellerEditListingPageState extends ConsumerState<SellerEditListingPage> {
  static const _bg = Color(0xFF111315);
  static const _surface = Color(0xFF1A1D21);
  static const _border = Color(0xFF2A2F36);
  static const _amber = Color(0xFFF59E0B);
  static const _textPrimary = Color(0xFFF9FAFB);
  static const _textSecondary = Color(0xFF9CA3AF);
  static const _success = Color(0xFF22C55E);
  static const _error = Color(0xFFEF4444);

  static const _amenityOptions = [
    ('elevator', 'مصعد', 'Elevator'),
    ('parking', 'جراج', 'Parking'),
    ('security', 'أمن وحراسة', '24/7 Security'),
    ('garden', 'حديقة', 'Garden'),
    ('pool', 'حمام سباحة', 'Pool'),
    ('ac', 'تكييف مركزي', 'Central AC'),
    ('balcony', 'بلكونة', 'Balcony'),
    ('smart_home', 'منزل ذكي', 'Smart Home'),
  ];

  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _bedroomsCtrl = TextEditingController();
  final _bathroomsCtrl = TextEditingController();
  final _floorCtrl = TextEditingController();
  final _finishingCtrl = TextEditingController();
  final _yearCtrl = TextEditingController();
  final _govCtrl = TextEditingController();
  final _districtCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  bool _initialized = false;
  bool _isSaving = false;
  bool _isDirty = false;

  String _listingKind = 'sale';
  String _propertyType = '';
  bool _negotiable = false;
  bool _isActiveStatus = true;
  bool _initialIsActiveStatus = true;
  final Set<String> _selectedAmenities = {};

  bool _showPhone = true;
  bool _acceptViewings = true;
  bool _enableComments = true;

  double? _latitude;
  double? _longitude;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _priceCtrl.dispose();
    _descCtrl.dispose();
    _areaCtrl.dispose();
    _bedroomsCtrl.dispose();
    _bathroomsCtrl.dispose();
    _floorCtrl.dispose();
    _finishingCtrl.dispose();
    _yearCtrl.dispose();
    _govCtrl.dispose();
    _districtCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  void _markDirty() {
    if (!_isDirty) {
      setState(() => _isDirty = true);
    }
  }

  void _populateOnce(SellerListingDetailEntity detail) {
    if (_initialized) return;
    _initialized = true;
    final ad = detail.listing;
    final attrs = detail.attributes;

    _titleCtrl.text = ad.title;
    _priceCtrl.text = formatPriceWithCommas(ad.price);
    _descCtrl.text = ad.description ?? '';
    _listingKind = ad.listingKind.toLowerCase() == 'rent' ? 'rent' : 'sale';
    _propertyType = attrs['unit_type']?.toString() ?? '';
    _negotiable = attrs['negotiable'] == true;
    _isActiveStatus = ad.publicationStatus == 'published';
    _initialIsActiveStatus = _isActiveStatus;

    _areaCtrl.text = attrs['area']?.toString() ?? '';
    _bedroomsCtrl.text = attrs['bedrooms']?.toString() ?? '';
    _bathroomsCtrl.text = attrs['bathrooms']?.toString() ?? '';
    _floorCtrl.text = attrs['floor']?.toString() ?? '';
    _finishingCtrl.text = attrs['finishing']?.toString() ?? '';
    _yearCtrl.text = attrs['construction_year']?.toString() ?? '';

    final rawAmenities = attrs['amenities'];
    if (rawAmenities is List) {
      _selectedAmenities
        ..clear()
        ..addAll(rawAmenities.map((e) => e.toString()));
    }

    _govCtrl.text = ad.governorateName ?? '';
    _districtCtrl.text = detail.districtName ?? ad.cityName ?? '';
    _addressCtrl.text = detail.fullAddress ?? '';

    _latitude = _toDouble(attrs['latitude']);
    _longitude = _toDouble(attrs['longitude']);

    _showPhone = attrs['show_phone'] != false;
    _acceptViewings = attrs['accept_viewings'] != false;
    _enableComments = attrs['enable_comments'] != false;
  }

  double? _toDouble(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  Future<void> _save(
    SellerListingDetailEntity detail,
    bool isArabic,
  ) async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    final parsedPrice = parseLocalizedPrice(_priceCtrl.text);
    if (parsedPrice == null || parsedPrice <= 0) {
      _showSnack(
        isArabic ? 'يرجى إدخال سعر صحيح' : 'Please enter a valid price',
        isError: true,
      );
      return;
    }

    final nextAttrs = Map<String, dynamic>.from(detail.attributes)
      ..['listing_kind'] = _listingKind
      ..['unit_type'] = _propertyType.trim()
      ..['negotiable'] = _negotiable
      ..['area'] = _areaCtrl.text.trim()
      ..['bedrooms'] = _bedroomsCtrl.text.trim()
      ..['bathrooms'] = _bathroomsCtrl.text.trim()
      ..['floor'] = _floorCtrl.text.trim()
      ..['finishing'] = _finishingCtrl.text.trim()
      ..['construction_year'] = _yearCtrl.text.trim()
      ..['amenities'] = _selectedAmenities.toList()
      ..['show_phone'] = _showPhone
      ..['accept_viewings'] = _acceptViewings
      ..['enable_comments'] = _enableComments;

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(sellerCenterRepositoryProvider);
      await repo.updateListingDetails(
        widget.listingId,
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        price: parsedPrice,
        governorate: _govCtrl.text.trim(),
        district: _districtCtrl.text.trim(),
        fullAddress: _addressCtrl.text.trim(),
        attributes: nextAttrs,
      );

      if (_isActiveStatus != _initialIsActiveStatus) {
        await repo.updateListingPublicationStatus(
          widget.listingId,
          _isActiveStatus ? 'published' : 'hidden',
        );
      }

      if (widget.submitAfterSave) {
        await repo.submitListingForModeration(widget.listingId);
      }

      ref.invalidate(sellerListingDetailProvider(widget.listingId));
      ref.invalidate(propertyWorkspaceProvider(widget.listingId));

      if (!mounted) return;
      setState(() {
        _isDirty = false;
        _isSaving = false;
        _initialIsActiveStatus = _isActiveStatus;
      });
      _showSnack(
        isArabic ? 'تم حفظ التعديلات بنجاح' : 'Changes saved successfully',
      );
      context.pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnack(
        ErrorPresenter.present(e, isArabic: isArabic).message,
        isError: true,
      );
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? _error : _success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    if (widget.listingId.trim().isEmpty) {
      return Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          foregroundColor: _textPrimary,
          title: Text(isArabic ? 'تعديل العقار' : 'Edit Property'),
        ),
        body: ListingErrorWidget(
          message: isArabic ? 'معرف العقار غير صالح' : 'Invalid listing ID',
          onRetry: () => context.pop(),
        ),
      );
    }

    final detailAsync = ref.watch(sellerListingDetailProvider(widget.listingId));

    return detailAsync.when(
      loading: () => Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          foregroundColor: _textPrimary,
          title: Text(isArabic ? 'تعديل العقار' : 'Edit Property'),
        ),
        body: const ListingLoadingWidget(itemCount: 3),
      ),
      error: (err, _) => Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          foregroundColor: _textPrimary,
          title: Text(isArabic ? 'تعديل العقار' : 'Edit Property'),
        ),
        body: ListingErrorWidget(
          message: ErrorPresenter.present(err, isArabic: isArabic).message,
          onRetry: () =>
              ref.invalidate(sellerListingDetailProvider(widget.listingId)),
        ),
      ),
      data: (detail) {
        if (detail.listing.isAppliancesDecor) {
          return AppliancesEditProductPage(
            listingId: widget.listingId,
            submitAfterSave: widget.submitAfterSave,
          );
        }
        _populateOnce(detail);
        final images = detail.media
            .where((m) => m.mediaType == 'image' && m.publicUrl.isNotEmpty)
            .toList();

        return Scaffold(
          backgroundColor: _bg,
          appBar: AppBar(
            backgroundColor: _bg,
            foregroundColor: _textPrimary,
            title: Text(
              isArabic ? 'تعديل العقار' : 'Edit Property',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            actions: [
              if (_isDirty)
                Center(
                  child: Container(
                    margin: const EdgeInsetsDirectional.only(end: 12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _amber.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isArabic ? 'تعديلات غير محفوظة' : 'Unsaved',
                      key: const Key('edit_unsaved_indicator'),
                      style: const TextStyle(
                        color: _amber,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              children: [
                // Section A — Basic Information
                _sectionCard(
                  title: isArabic ? 'المعلومات الأساسية' : 'Basic Information',
                  icon: Icons.info_outline_rounded,
                  initiallyExpanded: true,
                  children: [
                    _field(
                      key: const Key('edit_title_field'),
                      controller: _titleCtrl,
                      label: isArabic ? 'عنوان العقار' : 'Property Title',
                      validator: (v) => (v == null || v.trim().length < 3)
                          ? (isArabic
                                ? 'العنوان يجب أن يكون 3 أحرف على الأقل'
                                : 'Title must be at least 3 characters')
                          : null,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: Text(isArabic ? 'بيع' : 'Sale'),
                            selected: _listingKind == 'sale',
                            onSelected: (_) {
                              setState(() => _listingKind = 'sale');
                              _markDirty();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: Text(isArabic ? 'إيجار' : 'Rent'),
                            selected: _listingKind == 'rent',
                            onSelected: (_) {
                              setState(() => _listingKind = 'rent');
                              _markDirty();
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _field(
                      key: const Key('edit_price_field'),
                      controller: _priceCtrl,
                      label: isArabic
                          ? 'السعر (${detail.listing.currency})'
                          : 'Price (${detail.listing.currency})',
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,]')),
                      ],
                      onEditingComplete: () {
                        final p = parseLocalizedPrice(_priceCtrl.text);
                        if (p != null) {
                          _priceCtrl.text = formatPriceWithCommas(p);
                        }
                      },
                      validator: (v) {
                        final p = parseLocalizedPrice(v ?? '');
                        if (p == null || p <= 0) {
                          return isArabic
                              ? 'أدخل سعراً صحيحاً'
                              : 'Enter a valid price';
                        }
                        return null;
                      },
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: _amber,
                      title: Text(
                        isArabic ? 'السعر قابل للتفاوض' : 'Negotiable Price',
                        style: const TextStyle(
                          color: _textPrimary,
                          fontSize: 13.5,
                        ),
                      ),
                      value: _negotiable,
                      onChanged: (v) {
                        setState(() => _negotiable = v);
                        _markDirty();
                      },
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: _success,
                      title: Text(
                        isArabic
                            ? 'حالة الإعلان: ${_isActiveStatus ? "نشط" : "إيقاف مؤقت"}'
                            : 'Status: ${_isActiveStatus ? "Active" : "Paused"}',
                        style: const TextStyle(
                          color: _textPrimary,
                          fontSize: 13.5,
                        ),
                      ),
                      value: _isActiveStatus,
                      onChanged: (v) {
                        setState(() => _isActiveStatus = v);
                        _markDirty();
                      },
                    ),
                  ],
                ),

                // Section B — Specifications
                _sectionCard(
                  title: isArabic ? 'المواصفات والوصف' : 'Specifications',
                  icon: Icons.straighten_rounded,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _field(
                            controller: _areaCtrl,
                            label: isArabic ? 'المساحة (م²)' : 'Area (m²)',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _field(
                            controller: _floorCtrl,
                            label: isArabic ? 'الدور' : 'Floor',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _field(
                            controller: _bedroomsCtrl,
                            label: isArabic ? 'غرف النوم' : 'Bedrooms',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _field(
                            controller: _bathroomsCtrl,
                            label: isArabic ? 'الحمامات' : 'Bathrooms',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _field(
                            controller: _finishingCtrl,
                            label: isArabic ? 'التشطيب' : 'Finishing',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _field(
                            controller: _yearCtrl,
                            label: isArabic ? 'سنة البناء' : 'Year Built',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isArabic ? 'المميزات والمرافق' : 'Amenities',
                      style: const TextStyle(
                        color: _textSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final (id, arLabel, enLabel) in _amenityOptions)
                          FilterChip(
                            label: Text(isArabic ? arLabel : enLabel),
                            selected: _selectedAmenities.contains(id),
                            selectedColor: _amber.withValues(alpha: 0.25),
                            onSelected: (sel) {
                              setState(() {
                                if (sel) {
                                  _selectedAmenities.add(id);
                                } else {
                                  _selectedAmenities.remove(id);
                                }
                              });
                              _markDirty();
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _field(
                      controller: _descCtrl,
                      label: isArabic ? 'وصف العقار' : 'Description',
                      maxLines: 4,
                      maxLength: 2000,
                    ),
                  ],
                ),

                // Section C — Property Location
                _sectionCard(
                  title: isArabic ? 'موقع العقار' : 'Property Location',
                  icon: Icons.location_on_outlined,
                  children: [
                    _field(
                      controller: _govCtrl,
                      label: isArabic ? 'المحافظة' : 'Governorate',
                    ),
                    const SizedBox(height: 10),
                    _field(
                      controller: _districtCtrl,
                      label: isArabic ? 'المنطقة / الحي' : 'District / Area',
                    ),
                    const SizedBox(height: 10),
                    _field(
                      controller: _addressCtrl,
                      label: isArabic ? 'العنوان التفصيلي' : 'Full Address',
                    ),
                    const SizedBox(height: 12),
                    Container(
                      key: const Key('edit_location_preview'),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _bg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.map_outlined, color: _amber),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              (_latitude != null && _longitude != null)
                                  ? '${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}'
                                  : (isArabic
                                        ? 'لا توجد إحداثيات GPS محفوظة لهذا العقار حالياً'
                                        : 'No GPS coordinates saved for this property'),
                              style: const TextStyle(
                                color: _textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => context.push(RouteNames.realEstateMap),
                      icon: const Icon(Icons.edit_location_alt_outlined,
                          size: 16, color: _amber),
                      label: Text(
                        isArabic
                            ? 'تعديل الموقع على الخريطة'
                            : 'Edit Location on Map',
                        style: const TextStyle(color: _amber),
                      ),
                    ),
                  ],
                ),

                // Section D — Media (delegates to dedicated Media Management route)
                _sectionCard(
                  title: isArabic ? 'الصور والوسائط' : 'Media',
                  icon: Icons.photo_library_outlined,
                  children: [
                    if (images.isNotEmpty)
                      SizedBox(
                        height: 76,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: images.take(4).length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, idx) => ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              width: 76,
                              height: 76,
                              child: AppNetworkImage(
                                imageUrl: images[idx].publicUrl,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      Text(
                        isArabic ? 'لا توجد صور مضافة بعد' : 'No images yet',
                        style: const TextStyle(
                          color: _textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: const Key('edit_manage_media_button'),
                        onPressed: () async {
                          await context.push(
                            RouteNames.sellerListingMediaFor(widget.listingId),
                          );
                          ref.invalidate(
                            sellerListingDetailProvider(widget.listingId),
                          );
                        },
                        icon: const Icon(Icons.collections_outlined,
                            color: _amber, size: 18),
                        label: Text(
                          isArabic
                              ? 'إدارة الصور (${images.length}/15)'
                              : 'Manage Media (${images.length}/15)',
                          style: const TextStyle(
                            color: _amber,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // Section E — Communication and Viewings
                _sectionCard(
                  title: isArabic
                      ? 'التواصل والمعاينات'
                      : 'Communication & Viewings',
                  icon: Icons.tune_rounded,
                  children: [
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: _amber,
                      title: Text(
                        isArabic ? 'إظهار رقم الهاتف' : 'Show Phone Number',
                        style: const TextStyle(
                          color: _textPrimary,
                          fontSize: 13.5,
                        ),
                      ),
                      value: _showPhone,
                      onChanged: (v) {
                        setState(() => _showPhone = v);
                        _markDirty();
                      },
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: _amber,
                      title: Text(
                        isArabic
                            ? 'قبول طلبات المعاينة'
                            : 'Accept Viewing Requests',
                        style: const TextStyle(
                          color: _textPrimary,
                          fontSize: 13.5,
                        ),
                      ),
                      value: _acceptViewings,
                      onChanged: (v) {
                        setState(() => _acceptViewings = v);
                        _markDirty();
                      },
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: _amber,
                      title: Text(
                        isArabic
                            ? 'تفعيل التعليقات العامة'
                            : 'Enable Public Comments',
                        style: const TextStyle(
                          color: _textPrimary,
                          fontSize: 13.5,
                        ),
                      ),
                      value: _enableComments,
                      onChanged: (v) {
                        setState(() => _enableComments = v);
                        _markDirty();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: const BoxDecoration(
                color: _surface,
                border: Border(top: BorderSide(color: _border)),
              ),
              child: SizedBox(
                height: 48,
                child: FilledButton(
                  key: const Key('edit_save_button'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _amber,
                    disabledBackgroundColor: _border,
                    foregroundColor: Colors.black,
                    disabledForegroundColor: _textSecondary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: (!_isDirty || _isSaving)
                      ? null
                      : () => _save(detail, isArabic),
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : Text(
                          isArabic ? 'حفظ التعديلات' : 'Save Changes',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
    bool initiallyExpanded = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: _surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: _border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: initiallyExpanded,
            iconColor: _amber,
            collapsedIconColor: _textSecondary,
            leading: Icon(icon, color: _amber, size: 20),
            title: Text(
              title,
              style: const TextStyle(
                color: _textPrimary,
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            children: children,
          ),
        ),
      ),
    );
  }

  Widget _field({
    Key? key,
    required TextEditingController controller,
    required String label,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    int maxLines = 1,
    int? maxLength,
    String? Function(String?)? validator,
    VoidCallback? onEditingComplete,
  }) {
    return TextFormField(
      key: key,
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      maxLines: maxLines,
      maxLength: maxLength,
      validator: validator,
      onChanged: (_) => _markDirty(),
      onEditingComplete: onEditingComplete,
      style: const TextStyle(color: _textPrimary, fontSize: 13.5),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: _textSecondary, fontSize: 12.5),
        filled: true,
        fillColor: _bg,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _amber),
        ),
      ),
    );
  }
}
