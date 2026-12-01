import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/features/locations/domain/entities/location_entity.dart';
import 'package:market_space/features/locations/domain/models/location_model.dart';
import 'package:market_space/features/locations/presentation/pages/map_picker_page.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';

/// Unified location selection widget used across Deal One forms.
/// Supports two clear modes:
/// 1. Manual Address Entry (Governorate -> City -> District/Area + Street + Details)
/// 2. Interactive Map Selection ("حدد الموقع على الخريطة") with Reverse Geocoding
class LocationPickerWidget extends ConsumerStatefulWidget {
  final LocationModel value;
  final ValueChanged<LocationModel> onChanged;
  final String? title;
  final bool showDetailedAddress;
  final bool showStreet;
  final bool showGovernorateCityDropdowns;
  final bool isAddressRequired;

  const LocationPickerWidget({
    super.key,
    required this.value,
    required this.onChanged,
    this.title,
    this.showDetailedAddress = true,
    this.showStreet = true,
    this.showGovernorateCityDropdowns = true,
    this.isAddressRequired = false,
  });

  @override
  ConsumerState<LocationPickerWidget> createState() =>
      _LocationPickerWidgetState();
}

class _LocationPickerWidgetState extends ConsumerState<LocationPickerWidget> {
  late bool _isMapMode;
  late final TextEditingController _districtCtrl;
  late final TextEditingController _streetCtrl;
  late final TextEditingController _detailsCtrl;

  @override
  void initState() {
    super.initState();
    _isMapMode = widget.value.source != LocationInputMode.manual &&
        widget.value.hasValidCoordinates;
    _districtCtrl = TextEditingController(text: widget.value.district ?? '');
    _streetCtrl = TextEditingController(text: widget.value.street ?? '');
    _detailsCtrl = TextEditingController(text: widget.value.fullAddress ?? '');
  }

  @override
  void didUpdateWidget(covariant LocationPickerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value.district != oldWidget.value.district &&
        widget.value.district != _districtCtrl.text) {
      _districtCtrl.text = widget.value.district ?? '';
    }
    if (widget.value.street != oldWidget.value.street &&
        widget.value.street != _streetCtrl.text) {
      _streetCtrl.text = widget.value.street ?? '';
    }
    if (widget.value.fullAddress != oldWidget.value.fullAddress &&
        widget.value.fullAddress != _detailsCtrl.text) {
      _detailsCtrl.text = widget.value.fullAddress ?? '';
    }
  }

  @override
  void dispose() {
    _districtCtrl.dispose();
    _streetCtrl.dispose();
    _detailsCtrl.dispose();
    super.dispose();
  }

  Future<void> _openMapPicker(List<GovernorateEntity> governorates) async {
    final picked = await MapPickerPage.open(
      context,
      initialLocation: widget.value.hasValidCoordinates ? widget.value : null,
      title: widget.title,
    );
    if (picked == null || !mounted) return;

    // Best-effort match to backend Governorate/City IDs while preserving exact
    // map coordinates and reverse-geocoded names.
    int? matchedGovId = widget.value.governorateId;
    int? matchedCityId = widget.value.cityId;
    final govText = (picked.governorate ?? '').toLowerCase();
    final cityText = (picked.city ?? '').toLowerCase();

    for (final g in governorates) {
      if (govText.isNotEmpty &&
          (govText.contains(g.nameAr.toLowerCase()) ||
              govText.contains(g.nameEn.toLowerCase()))) {
        matchedGovId = g.id;
        for (final c in g.cities) {
          if (cityText.isNotEmpty &&
              (cityText.contains(c.nameAr.toLowerCase()) ||
                  cityText.contains(c.nameEn.toLowerCase()))) {
            matchedCityId = c.id;
            break;
          }
        }
        matchedCityId ??= g.cities.isNotEmpty ? g.cities.first.id : null;
        break;
      }
    }

    final merged = picked.copyWith(
      governorateId: matchedGovId,
      cityId: matchedCityId,
    );

    _districtCtrl.text = merged.district ?? '';
    _streetCtrl.text = merged.street ?? '';
    _detailsCtrl.text = merged.fullAddress ?? merged.displayAddress;

    setState(() => _isMapMode = true);
    widget.onChanged(merged);
  }

  void _clearLocation() {
    _districtCtrl.clear();
    _streetCtrl.clear();
    _detailsCtrl.clear();
    widget.onChanged(const LocationModel());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final isAr = lang == 'ar';
    final govAsync = ref.watch(governoratesProvider);
    final governorates = govAsync.valueOrNull ?? const <GovernorateEntity>[];

    final selectedGov = governorates
        .where((g) => g.id == widget.value.governorateId)
        .firstOrNull;
    final cities = selectedGov?.cities ?? const <CityEntity>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.title != null) ...[
          Text(
            widget.title!,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
        ],

        // Mode Switcher: Manual vs Map
        Row(
          children: [
            Expanded(
              child: ChoiceChip(
                selected: !_isMapMode,
                label: SizedBox(
                  width: double.infinity,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.edit_location_alt_outlined, size: 17),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          isAr ? 'كتابة العنوان' : 'Enter Address',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                onSelected: (_) => setState(() => _isMapMode = false),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ChoiceChip(
                selected: _isMapMode,
                label: SizedBox(
                  width: double.infinity,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.map_outlined, size: 17),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          isAr ? 'تحديد من الخريطة' : 'Pick on Map',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                onSelected: (_) => _openMapPicker(governorates),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Prominent Map Picker Button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _openMapPicker(governorates),
            icon: const Icon(Icons.add_location_alt_rounded),
            label: Text(
              isAr ? 'حدد الموقع على الخريطة' : 'Select Location on Map',
            ),
          ),
        ),

        // Selected Location Summary Card
        if (!widget.value.isEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.08),
              borderRadius: AppRadii.md,
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      widget.value.hasValidCoordinates
                          ? Icons.location_on_rounded
                          : Icons.place_outlined,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        widget.value.displayAddress,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: isAr ? 'تعديل على الخريطة' : 'Edit on map',
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      onPressed: () => _openMapPicker(governorates),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: isAr ? 'مسح الموقع' : 'Clear location',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: _clearLocation,
                    ),
                  ],
                ),
                if (widget.value.hasValidCoordinates) ...[
                  const SizedBox(height: 4),
                  Text(
                    'GPS: ${widget.value.latitude!.toStringAsFixed(5)}, ${widget.value.longitude!.toStringAsFixed(5)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.textMutedOf(context),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],

        // Manual Entry Fields
        if (!_isMapMode) ...[
          const SizedBox(height: 12),
          if (widget.showGovernorateCityDropdowns && governorates.isNotEmpty) ...[
            DropdownButtonFormField<int>(
              initialValue: selectedGov?.id,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: isAr ? 'المحافظة' : 'Governorate',
                border: const OutlineInputBorder(borderRadius: AppRadii.md),
              ),
              items: governorates
                  .map(
                    (g) => DropdownMenuItem<int>(
                      value: g.id,
                      child: Text(g.localizedName(lang)),
                    ),
                  )
                  .toList(),
              onChanged: (govId) {
                final gov = governorates
                    .where((g) => g.id == govId)
                    .firstOrNull;
                widget.onChanged(
                  widget.value.copyWith(
                    governorateId: govId,
                    governorate: gov?.localizedName(lang),
                    clearCity: true,
                    clearArea: true,
                    source: LocationInputMode.manual,
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: cities.any((c) => c.id == widget.value.cityId)
                  ? widget.value.cityId
                  : null,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: isAr ? 'المدينة / المركز' : 'City / Center',
                border: const OutlineInputBorder(borderRadius: AppRadii.md),
              ),
              items: cities
                  .map(
                    (c) => DropdownMenuItem<int>(
                      value: c.id,
                      child: Text(c.localizedName(lang)),
                    ),
                  )
                  .toList(),
              onChanged: (cityId) {
                final city = cities.where((c) => c.id == cityId).firstOrNull;
                widget.onChanged(
                  widget.value.copyWith(
                    cityId: cityId,
                    city: city?.localizedName(lang),
                    clearArea: true,
                    source: LocationInputMode.manual,
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
          ],

          TextFormField(
            controller: _districtCtrl,
            decoration: InputDecoration(
              labelText: isAr ? 'المنطقة / الحي' : 'District / Neighborhood',
              border: const OutlineInputBorder(borderRadius: AppRadii.md),
            ),
            onChanged: (val) => widget.onChanged(
              widget.value.copyWith(
                district: val.trim(),
                source: LocationInputMode.manual,
              ),
            ),
          ),

          if (widget.showStreet) ...[
            const SizedBox(height: 10),
            TextFormField(
              controller: _streetCtrl,
              decoration: InputDecoration(
                labelText: isAr ? 'الشارع' : 'Street',
                border: const OutlineInputBorder(borderRadius: AppRadii.md),
              ),
              onChanged: (val) => widget.onChanged(
                widget.value.copyWith(
                  street: val.trim(),
                  source: LocationInputMode.manual,
                ),
              ),
            ),
          ],

          if (widget.showDetailedAddress) ...[
            const SizedBox(height: 10),
            TextFormField(
              controller: _detailsCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: isAr
                    ? 'العنوان التفصيلي'
                    : 'Detailed Address',
                border: const OutlineInputBorder(borderRadius: AppRadii.md),
              ),
              validator: widget.isAddressRequired
                  ? (val) {
                      if ((val == null || val.trim().isEmpty) &&
                          widget.value.displayAddress.isEmpty) {
                        return isAr
                            ? 'يرجى إدخال العنوان أو تحديد الموقع على الخريطة'
                            : 'Please enter an address or pick a location on the map';
                      }
                      return null;
                    }
                  : null,
              onChanged: (val) => widget.onChanged(
                widget.value.copyWith(
                  fullAddress: val.trim(),
                  source: LocationInputMode.manual,
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}
