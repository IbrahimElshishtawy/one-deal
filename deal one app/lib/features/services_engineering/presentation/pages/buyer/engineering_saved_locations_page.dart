import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Saved Engineering Locations management screen (Phase 2).
///
/// Backed by `/api/v1/engineering-services/locations` with Google Maps
/// coordinate picking, location types, default selection, and ownership-safe CRUD.
class EngineeringSavedLocationsPage extends ConsumerStatefulWidget {
  final ValueChanged<EngineeringSavedLocationEntity>? onSelectLocation;

  const EngineeringSavedLocationsPage({
    super.key,
    this.onSelectLocation,
  });

  @override
  ConsumerState<EngineeringSavedLocationsPage> createState() =>
      _EngineeringSavedLocationsPageState();
}

class _EngineeringSavedLocationsPageState
    extends ConsumerState<EngineeringSavedLocationsPage> {
  Future<void> _openLocationEditor({
    EngineeringSavedLocationEntity? existing,
  }) async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final labelCtrl = TextEditingController(text: existing?.label ?? '');
    final addressCtrl = TextEditingController(text: existing?.address ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    var selectedType =
        existing?.locationType ?? EngineeringLocationType.projectSite;
    var isDefault = existing?.isDefault ?? false;
    var pickedLatLng = LatLng(
      existing?.latitude ?? 30.0444,
      existing?.longitude ?? 31.2357,
    );
    var isSaving = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ServicesDarkTokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.viewInsetsOf(ctx).bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      existing == null
                          ? (isArabic
                              ? 'إضافة موقع هندسي جديد'
                              : 'Add Engineering Location')
                          : (isArabic ? 'تعديل الموقع' : 'Edit Location'),
                      style: const TextStyle(
                        color: ServicesDarkTokens.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('eng_location_label_field'),
                      controller: labelCtrl,
                      decoration: InputDecoration(
                        labelText: isArabic ? 'اسم الموقع' : 'Location Name',
                        hintText: isArabic
                            ? 'مثال: فيلا التجمع الخامس'
                            : 'e.g. New Cairo Villa Site',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<EngineeringLocationType>(
                      key: const Key('eng_location_type_dropdown'),
                      initialValue: selectedType,
                      dropdownColor: ServicesDarkTokens.surfaceElevated,
                      decoration: InputDecoration(
                        labelText: isArabic ? 'نوع الموقع' : 'Location Type',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: EngineeringLocationType.values
                          .map(
                            (t) => DropdownMenuItem(
                              value: t,
                              child: Text(t.localizedLabel(isArabic)),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setSheetState(() => selectedType = val);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      key: const Key('eng_location_address_field'),
                      controller: addressCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: isArabic ? 'العنوان التفصيلي' : 'Address',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Interactive Google Maps Pin Picker
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        height: 170,
                        child: GoogleMap(
                          initialCameraPosition: CameraPosition(
                            target: pickedLatLng,
                            zoom: 13,
                          ),
                          markers: {
                            Marker(
                              markerId: const MarkerId('selected_eng_site'),
                              position: pickedLatLng,
                            ),
                          },
                          myLocationButtonEnabled: false,
                          zoomControlsEnabled: false,
                          onTap: (pos) =>
                              setSheetState(() => pickedLatLng = pos),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isArabic
                          ? 'الإحداثيات: ${pickedLatLng.latitude.toStringAsFixed(5)}, ${pickedLatLng.longitude.toStringAsFixed(5)}'
                          : 'Coordinates: ${pickedLatLng.latitude.toStringAsFixed(5)}, ${pickedLatLng.longitude.toStringAsFixed(5)}',
                      style: const TextStyle(
                        color: ServicesDarkTokens.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      key: const Key('eng_location_notes_field'),
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: isArabic
                            ? 'ملاحظات إضافية (اختياري)'
                            : 'Notes (Optional)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: isDefault,
                      activeThumbColor: ServicesDarkTokens.amber,
                      title: Text(
                        isArabic
                            ? 'تعيين كموقع افتراضي'
                            : 'Set as default location',
                        style: const TextStyle(
                          color: ServicesDarkTokens.textPrimary,
                          fontSize: 13.5,
                        ),
                      ),
                      onChanged: (v) => setSheetState(() => isDefault = v),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const Key('eng_location_save_btn'),
                        onPressed: isSaving
                            ? null
                            : () async {
                                if (labelCtrl.text.trim().isEmpty ||
                                    addressCtrl.text.trim().isEmpty) {
                                  return;
                                }
                                setSheetState(() => isSaving = true);
                                try {
                                  final repo = ref.read(
                                    engineeringBuyerRepositoryProvider,
                                  );
                                  final input = EngineeringLocationInput(
                                    label: labelCtrl.text,
                                    locationType: selectedType,
                                    address: addressCtrl.text,
                                    latitude: pickedLatLng.latitude,
                                    longitude: pickedLatLng.longitude,
                                    notes: notesCtrl.text,
                                    isDefault: isDefault,
                                  );
                                  if (existing == null) {
                                    await repo.createSavedLocation(input);
                                  } else {
                                    await repo.updateSavedLocation(
                                      existing.id,
                                      input,
                                    );
                                  }
                                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                                } catch (_) {
                                  setSheetState(() => isSaving = false);
                                }
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: ServicesDarkTokens.amber,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: Text(
                          isSaving
                              ? (isArabic ? 'جاري الحفظ...' : 'Saving...')
                              : (isArabic ? 'حفظ الموقع' : 'Save Location'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (saved == true) {
      ref.invalidate(engineeringSavedLocationsProvider);
    }
  }

  Future<void> _setDefault(EngineeringSavedLocationEntity loc) async {
    await ref.read(engineeringBuyerRepositoryProvider).setDefaultLocation(loc.id);
    ref.invalidate(engineeringSavedLocationsProvider);
  }

  Future<void> _confirmDelete(
    EngineeringSavedLocationEntity loc,
    bool isArabic,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ServicesDarkTokens.surface,
        title: Text(
          isArabic ? 'حذف الموقع؟' : 'Delete Location?',
          style: const TextStyle(color: ServicesDarkTokens.textPrimary),
        ),
        content: Text(
          isArabic
              ? 'هل أنت متأكد من حذف "${loc.label}"؟'
              : 'Are you sure you want to delete "${loc.label}"?',
          style: const TextStyle(color: ServicesDarkTokens.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
            child: Text(isArabic ? 'حذف' : 'Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(engineeringBuyerRepositoryProvider)
          .deleteSavedLocation(loc.id);
      ref.invalidate(engineeringSavedLocationsProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final locationsAsync = ref.watch(engineeringSavedLocationsProvider);

    return Scaffold(
      key: const Key('engineering_saved_locations_page'),
      backgroundColor: ServicesDarkTokens.canvas,
      drawer: const ServicesDrawer(),
      appBar: AppBar(
        backgroundColor: ServicesDarkTokens.surface,
        foregroundColor: ServicesDarkTokens.textPrimary,
        elevation: 0,
        title: Text(
          isArabic ? 'عناويني ومواقعي' : 'My Engineering Locations',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('eng_add_location_fab'),
        backgroundColor: ServicesDarkTokens.amber,
        foregroundColor: Colors.black,
        onPressed: () => _openLocationEditor(),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: Text(
          isArabic ? 'إضافة موقع' : 'Add Location',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: locationsAsync.when(
          loading: () => ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: 3,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, _) => Container(
              height: 108,
              decoration: BoxDecoration(
                color: ServicesDarkTokens.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ServicesDarkTokens.border),
              ),
            ),
          ),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 42,
                    color: Color(0xFFEF4444),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isArabic
                        ? 'تعذر تحميل المواقع المحفوظة'
                        : 'Failed to load saved locations',
                    style: const TextStyle(
                      color: ServicesDarkTokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    key: const Key('eng_locations_retry_btn'),
                    onPressed: () =>
                        ref.invalidate(engineeringSavedLocationsProvider),
                    child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (locations) {
            if (locations.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_off_outlined,
                        size: 48,
                        color: ServicesDarkTokens.textSecondary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isArabic
                            ? 'لا توجد مواقع هندسية محفوظة بعد'
                            : 'No saved engineering locations yet',
                        style: const TextStyle(
                          color: ServicesDarkTokens.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isArabic
                            ? 'أضف موقع منزلك أو مشروعك لتسهيل طلب الخدمات والمعاينات الهندسية.'
                            : 'Add your home or project site to streamline service requests and inspections.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: ServicesDarkTokens.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return RefreshIndicator(
              color: ServicesDarkTokens.amber,
              onRefresh: () async =>
                  ref.invalidate(engineeringSavedLocationsProvider),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount: locations.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final loc = locations[index];
                  return InkWell(
                    key: Key('eng_location_card_${loc.id}'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: widget.onSelectLocation != null
                        ? () => widget.onSelectLocation!(loc)
                        : null,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: ServicesDarkTokens.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: loc.isDefault
                              ? ServicesDarkTokens.amber
                              : ServicesDarkTokens.border,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_rounded,
                                color: ServicesDarkTokens.amber,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  loc.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: ServicesDarkTokens.textPrimary,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (loc.isDefault)
                                Container(
                                  key: Key('eng_location_default_badge_${loc.id}'),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ServicesDarkTokens.amber
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    isArabic ? 'افتراضي' : 'Default',
                                    style: const TextStyle(
                                      color: ServicesDarkTokens.amber,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            loc.locationType.localizedLabel(isArabic),
                            style: const TextStyle(
                              color: ServicesDarkTokens.amber,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            loc.address,
                            style: const TextStyle(
                              color: ServicesDarkTokens.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                          if (loc.notes != null && loc.notes!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              loc.notes!,
                              style: const TextStyle(
                                color: ServicesDarkTokens.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              if (!loc.isDefault)
                                OutlinedButton.icon(
                                  key: Key('eng_location_set_default_${loc.id}'),
                                  onPressed: () => _setDefault(loc),
                                  icon: const Icon(Icons.check_circle_outline,
                                      size: 16),
                                  label: Text(
                                    isArabic ? 'تعيين كافتراضي' : 'Set Default',
                                  ),
                                ),
                              OutlinedButton.icon(
                                key: Key('eng_location_edit_${loc.id}'),
                                onPressed: () =>
                                    _openLocationEditor(existing: loc),
                                icon: const Icon(Icons.edit_outlined, size: 16),
                                label: Text(isArabic ? 'تعديل' : 'Edit'),
                              ),
                              TextButton.icon(
                                key: Key('eng_location_delete_${loc.id}'),
                                onPressed: () => _confirmDelete(loc, isArabic),
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFFEF4444),
                                ),
                                icon: const Icon(Icons.delete_outline, size: 16),
                                label: Text(isArabic ? 'حذف' : 'Delete'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
