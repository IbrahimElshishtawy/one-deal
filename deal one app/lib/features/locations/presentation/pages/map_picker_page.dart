import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/features/locations/data/services/location_service.dart';
import 'package:market_space/features/locations/domain/models/location_model.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';

class MapPickerPage extends ConsumerStatefulWidget {
  final LocationModel? initialLocation;
  final String? title;

  const MapPickerPage({super.key, this.initialLocation, this.title});

  static Future<LocationModel?> open(
    BuildContext context, {
    LocationModel? initialLocation,
    String? title,
  }) {
    return Navigator.of(context).push<LocationModel>(
      MaterialPageRoute<LocationModel>(
        fullscreenDialog: true,
        builder: (_) =>
            MapPickerPage(initialLocation: initialLocation, title: title),
      ),
    );
  }

  @override
  ConsumerState<MapPickerPage> createState() => _MapPickerPageState();
}

class _MapPickerPageState extends ConsumerState<MapPickerPage> {
  // Initial map viewport centered on Egypt (Cairo) only as a starting camera
  // before the user pans/taps; never auto-saved without user confirmation.
  static const LatLng _defaultEgyptViewport = LatLng(30.0444, 31.2357);

  late final MapController _mapController;
  final TextEditingController _searchController = TextEditingController();

  late LatLng _selectedPoint;
  double _zoom = 14.0;
  LocationModel? _resolvedLocation;
  bool _isReverseGeocoding = false;
  bool _reverseGeocodeFailed = false;
  bool _isLocatingGps = false;
  String? _statusBanner;
  List<LocationModel> _searchResults = const [];
  bool _isSearching = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    final init = widget.initialLocation;
    if (init != null && init.hasValidCoordinates) {
      _selectedPoint = LatLng(init.latitude!, init.longitude!);
      _resolvedLocation = init;
    } else {
      _selectedPoint = _defaultEgyptViewport;
      _zoom = 12.0;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_resolvedLocation == null) {
        _triggerReverseGeocode(_selectedPoint);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  void _onCameraMoved(LatLng center) {
    _selectedPoint = center;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 550), () {
      _triggerReverseGeocode(center);
    });
  }

  Future<void> _triggerReverseGeocode(
    LatLng point, {
    LocationInputMode source = LocationInputMode.map,
  }) async {
    if (!mounted) return;
    setState(() {
      _isReverseGeocoding = true;
      _reverseGeocodeFailed = false;
    });
    final revService = ref.read(reverseGeocodingServiceProvider);
    final result = await revService.reverseGeocode(
      latitude: point.latitude,
      longitude: point.longitude,
      languageCode: _isArabic ? 'ar' : 'en',
    );
    if (!mounted) return;
    setState(() {
      _isReverseGeocoding = false;
      if (result != null) {
        _resolvedLocation = result.copyWith(source: source);
        _reverseGeocodeFailed = false;
      } else {
        _reverseGeocodeFailed = true;
        _resolvedLocation = LocationModel(
          latitude: point.latitude,
          longitude: point.longitude,
          source: source,
        );
      }
    });
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _isLocatingGps = true;
      _statusBanner = null;
    });

    final locationService = ref.read(locationServiceProvider);
    final res = await locationService.getCurrentLocation();
    if (!mounted) return;

    setState(() => _isLocatingGps = false);

    if (res.isSuccess) {
      final point = LatLng(res.latitude!, res.longitude!);
      _selectedPoint = point;
      _zoom = 16.0;
      _mapController.move(point, _zoom);
      await _triggerReverseGeocode(point, source: LocationInputMode.gps);
      return;
    }

    String msg;
    switch (res.status) {
      case CurrentLocationStatus.serviceDisabled:
        msg = _isArabic
            ? 'خدمة GPS غير مفعّلة. يمكنك تحريك الخريطة وتحديد موقعك يدوياً.'
            : 'GPS is disabled. You can still pan the map and pick your location manually.';
      case CurrentLocationStatus.permissionDenied:
      case CurrentLocationStatus.permissionDeniedForever:
        msg = _isArabic
            ? 'تم رفض صلاحية الموقع. يمكنك تحديد الموقع يدوياً من الخريطة.'
            : 'Location permission was denied. You can select a location manually on the map.';
      case CurrentLocationStatus.error:
      case CurrentLocationStatus.success:
        msg = _isArabic
            ? 'تعذر تحديد موقعك الحالي. حرك الخريطة واختر الموقع يدوياً.'
            : 'Could not get current location. Pan the map to pick manually.';
    }
    setState(() => _statusBanner = msg);
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().length < 2) {
      setState(() => _searchResults = const []);
      return;
    }
    setState(() => _isSearching = true);
    final results = await ref
        .read(geocodingServiceProvider)
        .searchAddress(query: query, languageCode: _isArabic ? 'ar' : 'en');
    if (!mounted) return;
    setState(() {
      _isSearching = false;
      _searchResults = results;
    });
  }

  void _confirmSelection() {
    final confirmed =
        (_resolvedLocation ??
                LocationModel(
                  latitude: _selectedPoint.latitude,
                  longitude: _selectedPoint.longitude,
                  source: LocationInputMode.map,
                ))
            .copyWith(
              latitude: _selectedPoint.latitude,
              longitude: _selectedPoint.longitude,
            );
    Navigator.of(context).pop(confirmed);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isAr = _isArabic;
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title ??
              (isAr ? 'حدد الموقع على الخريطة' : 'Select Location on Map'),
        ),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _selectedPoint,
              initialZoom: _zoom,
              minZoom: 5,
              maxZoom: 18,
              onTap: (_, latLng) {
                _selectedPoint = latLng;
                _mapController.move(latLng, _zoom);
                _triggerReverseGeocode(latLng);
              },
              onPositionChanged: (camera, hasGesture) {
                _zoom = camera.zoom;
                if (hasGesture) {
                  _onCameraMoved(camera.center);
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.market_space',
              ),
            ],
          ),

          // Centered Pin Indicator
          IgnorePointer(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 36),
                child: Icon(
                  Icons.location_on_rounded,
                  size: 46,
                  color: colorScheme.primary,
                ),
              ),
            ),
          ),

          // Top Search Bar
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Column(
              children: [
                Material(
                  elevation: 4,
                  borderRadius: AppRadii.md,
                  color: AppColors.surfaceOf(context),
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _performSearch,
                    decoration: InputDecoration(
                      hintText: isAr
                          ? 'ابحث عن منطقة أو شارع...'
                          : 'Search area or street...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _isSearching
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : IconButton(
                              icon: const Icon(Icons.arrow_forward_rounded),
                              onPressed: () =>
                                  _performSearch(_searchController.text),
                            ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
                if (_searchResults.isNotEmpty)
                  Material(
                    elevation: 4,
                    borderRadius: AppRadii.md,
                    color: AppColors.surfaceOf(context),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 200),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _searchResults.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, idx) {
                          final loc = _searchResults[idx];
                          return ListTile(
                            dense: true,
                            leading: const Icon(Icons.place_outlined, size: 18),
                            title: Text(
                              loc.displayAddress,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13),
                            ),
                            onTap: () {
                              final pt = LatLng(loc.latitude!, loc.longitude!);
                              _selectedPoint = pt;
                              _zoom = 16;
                              _mapController.move(pt, _zoom);
                              setState(() {
                                _resolvedLocation = loc;
                                _searchResults = const [];
                                _searchController.clear();
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Zoom & Current Location Controls
          Positioned(
            right: 12,
            bottom: 220,
            child: Column(
              children: [
                FloatingActionButton.small(
                  heroTag: 'map_zoom_in',
                  onPressed: () {
                    _zoom = (_zoom + 1).clamp(5.0, 18.0);
                    _mapController.move(_selectedPoint, _zoom);
                  },
                  child: const Icon(Icons.add),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'map_zoom_out',
                  onPressed: () {
                    _zoom = (_zoom - 1).clamp(5.0, 18.0);
                    _mapController.move(_selectedPoint, _zoom);
                  },
                  child: const Icon(Icons.remove),
                ),
                const SizedBox(height: 12),
                FloatingActionButton.extended(
                  heroTag: 'map_my_location',
                  onPressed: _isLocatingGps ? null : _useCurrentLocation,
                  icon: _isLocatingGps
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location_rounded),
                  label: Text(isAr ? 'استخدم موقعي الحالي' : 'Use My Location'),
                ),
              ],
            ),
          ),

          // Bottom Confirmation Card
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: SafeArea(
              top: false,
              child: Material(
                elevation: 8,
                borderRadius: BorderRadius.circular(18),
                color: AppColors.surfaceOf(context),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_statusBanner != null) ...[
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: colorScheme.error.withValues(alpha: 0.1),
                            borderRadius: AppRadii.sm,
                          ),
                          child: Text(
                            _statusBanner!,
                            style: TextStyle(
                              color: colorScheme.error,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                      Row(
                        children: [
                          Icon(
                            Icons.pin_drop_rounded,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _isReverseGeocoding
                                ? Text(
                                    isAr
                                        ? 'جاري جلب العنوان...'
                                        : 'Resolving address...',
                                    style: theme.textTheme.bodyMedium,
                                  )
                                : Text(
                                    _resolvedLocation
                                                ?.displayAddress
                                                .isNotEmpty ==
                                            true
                                        ? _resolvedLocation!.displayAddress
                                        : '${_selectedPoint.latitude.toStringAsFixed(5)}, ${_selectedPoint.longitude.toStringAsFixed(5)}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                      if (_reverseGeocodeFailed) ...[
                        const SizedBox(height: 4),
                        Text(
                          isAr
                              ? 'تعذر جلب اسم الشارع حالياً، يمكنك تأكيد الإحداثيات المحددة مباشرة.'
                              : 'Address lookup unavailable; you can still confirm these coordinates.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.textMutedOf(context),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: FilledButton.icon(
                          onPressed: _confirmSelection,
                          icon: const Icon(Icons.check_circle_outline_rounded),
                          label: Text(
                            isAr ? 'تأكيد الموقع' : 'Confirm Location',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
