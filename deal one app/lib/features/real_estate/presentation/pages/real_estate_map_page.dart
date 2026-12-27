import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/marketplace/section_home_controller.dart';
import 'package:market_space/core/navigation/drawer/config/categories/real_estate_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/conversations/presentation/providers/conversations_providers.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';
import 'package:market_space/features/real_estate/presentation/pages/real_estate_home_page.dart';
import 'package:market_space/features/real_estate/presentation/widgets/map_floating_controls.dart';
import 'package:market_space/features/real_estate/presentation/widgets/map_property_preview_card.dart';

/// Real Estate Map View Screen matching `Map View.png`.
/// Displays real property listings with backend coordinates via `flutter_map`.
class RealEstateMapPage extends ConsumerStatefulWidget {
  final ListingItem? focusedProperty;

  const RealEstateMapPage({super.key, this.focusedProperty});

  @override
  ConsumerState<RealEstateMapPage> createState() => _RealEstateMapPageState();
}

class _RealEstateMapPageState extends ConsumerState<RealEstateMapPage> {
  static const LatLng _defaultEgyptCenter = LatLng(30.7865, 31.0004); // Tanta
  static const String _darkMapStyle =
      '[{"elementType":"geometry","stylers":[{"color":"#1d2c4d"}]},{"elementType":"labels.text.fill","stylers":[{"color":"#8ec3b9"}]},{"elementType":"labels.text.stroke","stylers":[{"color":"#1a3646"}]},{"featureType":"road","elementType":"geometry","stylers":[{"color":"#304a7d"}]},{"featureType":"water","elementType":"geometry","stylers":[{"color":"#0e1626"}]}]';

  GoogleMapController? _mapController;
  PageController? _pageController;
  Timer? _boundsDebounce;
  LatLngBounds? _lastQueriedBounds;

  ListingItem? _selectedProperty;
  String _activeFilter = 'all';
  double _currentZoom = 13.5;
  bool _locationPermissionDenied = false;
  bool _gpsWarningDismissed = false;
  bool _useAlternateTileStyle = false;

  @override
  void initState() {
    super.initState();
    _selectedProperty = widget.focusedProperty;
  }

  @override
  void dispose() {
    _boundsDebounce?.cancel();
    _pageController?.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  LatLng? _coordinatesOf(ListingItem item) {
    if (item.latitude != null && item.longitude != null) {
      return LatLng(item.latitude!, item.longitude!);
    }
    return null;
  }

  void _selectPropertyAt(int index, List<ListingItem> items) {
    if (index < 0 || index >= items.length) return;
    final item = items[index];
    setState(() => _selectedProperty = item);
    final pt = _coordinatesOf(item);
    if (pt != null) {
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(pt, _currentZoom),
      );
    }
  }

  void _onCameraIdle() {
    _boundsDebounce?.cancel();
    _boundsDebounce = Timer(const Duration(milliseconds: 400), () async {
      final controller = _mapController;
      if (controller == null || !mounted) return;
      final bounds = await controller.getVisibleRegion();
      if (_lastQueriedBounds != null &&
          (_lastQueriedBounds!.northeast.latitude - bounds.northeast.latitude)
                  .abs() <
              0.0005 &&
          (_lastQueriedBounds!.southwest.latitude - bounds.southwest.latitude)
                  .abs() <
              0.0005 &&
          (_lastQueriedBounds!.northeast.longitude - bounds.northeast.longitude)
                  .abs() <
              0.0005 &&
          (_lastQueriedBounds!.southwest.longitude - bounds.southwest.longitude)
                  .abs() <
              0.0005) {
        return;
      }
      _lastQueriedBounds = bounds;
    });
  }

  Future<void> _handleLocationPermissionTap() async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (!mounted) return;
      setState(() => _locationPermissionDenied = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'يرجى تفعيل صلاحية الموقع من إعدادات الجهاز لتحديد موقعك الحالي.'
                : 'Enable location permission in device settings to center on your location.',
          ),
        ),
      );
      return;
    }

    final pos = await Geolocator.getCurrentPosition();
    if (!mounted) return;
    setState(() => _locationPermissionDenied = false);
    await _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(pos.latitude, pos.longitude), 14.5),
    );
  }

  Future<void> _startChatWithSeller(ListingItem property) async {
    final session = ref.read(sessionProvider);
    if (!session.isAuthenticated) {
      context.push(RouteNames.login);
      return;
    }
    try {
      final conv = await ref
          .read(conversationsRepositoryProvider)
          .startOrGetConversation(property.id, currentUserId: session.userId);
      if (mounted) {
        context.push('/conversations/${conv.id}', extra: conv);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final homeState = ref.watch(
      sectionHomeControllerProvider(RealEstateHomePage.sectionSlug),
    );

    final allListings = <ListingItem>[
      if (widget.focusedProperty != null) widget.focusedProperty!,
      ...homeState.listings.where((l) => l.id != widget.focusedProperty?.id),
    ];

    final filteredListings = allListings.where((item) {
      if (_activeFilter == 'rent') {
        return item.listingKind.toLowerCase() == 'rent' ||
            item.categorySlug.contains('rent');
      }
      if (_activeFilter == 'sale') {
        return item.listingKind.toLowerCase() != 'rent' &&
            !item.categorySlug.contains('rent');
      }
      return true;
    }).toList();

    final mappedItems = filteredListings
        .where((item) => _coordinatesOf(item) != null)
        .toList();

    final selected =
        _selectedProperty ??
        (filteredListings.isNotEmpty ? filteredListings.first : null);
    final initialCenter =
        (selected != null ? _coordinatesOf(selected) : null) ??
        (mappedItems.isNotEmpty
            ? _coordinatesOf(mappedItems.first)!
            : _defaultEgyptCenter);

    final subtitle = selected != null
        ? selected.localizedLocation(isArabic ? 'ar' : 'en')
        : (isArabic ? 'خريطة العقارات المتاحة' : 'Available Properties Map');

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      extendBody: true,
      drawer: const RealEstateDrawer(),
      bottomNavigationBar: const DealOneSectionBottomNav(
        sectionId: RealEstateHomePage.sectionSlug,
        activeTabId: 'map',
      ),
      body: Stack(
        children: [
          // 1. Interactive FlutterMap Layer
          if (homeState.isInitialLoading && allListings.isEmpty)
            const Center(child: CircularProgressIndicator.adaptive())
          else if (homeState.error != null && allListings.isEmpty)
            DealOneErrorStateView(
              error: homeState.error!,
              onRetry: () => ref
                  .read(
                    sectionHomeControllerProvider(
                      RealEstateHomePage.sectionSlug,
                    ).notifier,
                  )
                  .loadInitial(forceRefresh: true),
            )
          else
            GoogleMap(
              initialCameraPosition: CameraPosition(
                target: initialCenter,
                zoom: _currentZoom,
              ),
              style: Theme.of(context).brightness == Brightness.dark
                  ? _darkMapStyle
                  : null,
              mapType: _useAlternateTileStyle ? MapType.hybrid : MapType.normal,
              myLocationEnabled: !_locationPermissionDenied,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              onMapCreated: (controller) => _mapController = controller,
              onCameraMove: (pos) => _currentZoom = pos.zoom,
              onCameraIdle: _onCameraIdle,
              onTap: (_) {
                if (_selectedProperty != null) {
                  setState(() => _selectedProperty = null);
                }
              },
              circles:
                  (widget.focusedProperty != null &&
                      _coordinatesOf(widget.focusedProperty!) == null)
                  ? {
                      Circle(
                        circleId: const CircleId('approx_area'),
                        center: initialCenter,
                        radius: 500,
                        fillColor: DealOneTokens.navy.withValues(
                          alpha: Theme.of(context).brightness == Brightness.dark
                              ? 0.22
                              : 0.14,
                        ),
                        strokeColor:
                            Theme.of(context).brightness == Brightness.dark
                            ? Colors.amber.shade200
                            : DealOneTokens.navy,
                        strokeWidth: 2,
                      ),
                    }
                  : const <Circle>{},
              markers: mappedItems.asMap().entries.map((entry) {
                final idx = entry.key;
                final item = entry.value;
                final point = _coordinatesOf(item)!;
                final isSelected = selected?.id == item.id;
                return Marker(
                  markerId: MarkerId(item.id),
                  position: point,
                  icon: BitmapDescriptor.defaultMarkerWithHue(
                    isSelected
                        ? BitmapDescriptor.hueAzure
                        : BitmapDescriptor.hueOrange,
                  ),
                  infoWindow: InfoWindow(
                    title: item.title,
                    snippet: formatDealOnePrice(
                      item.price,
                      currency: item.currency,
                      isArabic: isArabic,
                      unitSuffix: item.listingKind == 'rent'
                          ? (isArabic ? 'شهرياً' : 'mo')
                          : null,
                    ),
                  ),
                  onTap: () {
                    setState(() => _selectedProperty = item);
                    _pageController?.animateToPage(
                      idx,
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                    );
                    _mapController?.animateCamera(
                      CameraUpdate.newLatLngZoom(point, _currentZoom),
                    );
                  },
                );
              }).toSet(),
            ),

          // 2. Floating Top Header Card + Filter Chips
          SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(hPad, AppSpacing.sm, hPad, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: DealOneTokens.cardDecoration(
                      context,
                      borderRadius: AppRadii.xl,
                    ),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go(RouteNames.realEstate);
                            }
                          },
                          borderRadius: AppRadii.md,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: DealOneTokens.softTileBgOf(context),
                              borderRadius: AppRadii.md,
                            ),
                            child: Icon(
                              Icons.arrow_back_rounded,
                              size: 20,
                              color: DealOneTokens.textPrimaryOf(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isArabic
                                    ? 'الموقع الجغرافي'
                                    : 'Geographic Location',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: DealOneTokens.textPrimaryOf(context),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_rounded,
                                    size: 14,
                                    color: DealOneTokens.amber,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      subtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: DealOneTokens.textSecondaryOf(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        InkWell(
                          onTap: () => setState(
                            () => _useAlternateTileStyle =
                                !_useAlternateTileStyle,
                          ),
                          borderRadius: AppRadii.md,
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: DealOneTokens.softTileBgOf(context),
                              borderRadius: AppRadii.md,
                            ),
                            child: Icon(
                              Icons.layers_outlined,
                              size: 19,
                              color: DealOneTokens.textPrimaryOf(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  // Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _MapFilterChip(
                          label: isArabic ? 'الكل' : 'All',
                          icon: Icons.apps_rounded,
                          selected: _activeFilter == 'all',
                          onTap: () => setState(() => _activeFilter = 'all'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _MapFilterChip(
                          label: isArabic ? 'للإيجار' : 'For Rent',
                          icon: Icons.key_outlined,
                          selected: _activeFilter == 'rent',
                          onTap: () => setState(() => _activeFilter = 'rent'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _MapFilterChip(
                          label: isArabic ? 'للبيع' : 'For Sale',
                          icon: Icons.home_outlined,
                          selected: _activeFilter == 'sale',
                          onTap: () => setState(() => _activeFilter = 'sale'),
                        ),
                      ],
                    ),
                  ),

                  // Coordinates / Permission Info Banner (Honest backend state)
                  if (mappedItems.isEmpty && !homeState.isInitialLoading) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: DealOneTokens.amberTintOf(context),
                        borderRadius: AppRadii.md,
                        border: Border.all(color: DealOneTokens.amberBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: DealOneTokens.amber,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isArabic
                                  ? 'إحداثيات GPS الدقيقة غير مرفقة في استجابة القائمة الحالية؛ يتم عرض المنطقة الجغرافية للعقار.'
                                  : 'Exact GPS pins are not yet serialized in the listings payload; showing property area context.',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: DealOneTokens.navy,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (_locationPermissionDenied && !_gpsWarningDismissed) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFF451A03)
                            : DealOneTokens.dangerSoftBg,
                        borderRadius: AppRadii.md,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              isArabic
                                  ? 'صلاحية الموقع غير مفعلة — يمكنك تصفح الخريطة يدوياً.'
                                  : 'Location permission denied — you can still pan and explore manually.',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.amber.shade100
                                    : DealOneTokens.dangerRed,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            key: const Key('dismiss_gps_warning_btn'),
                            onTap: () =>
                                setState(() => _gpsWarningDismissed = true),
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: Icon(
                                Icons.close_rounded,
                                size: 16,
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.amber.shade100
                                    : DealOneTokens.dangerRed,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // 3. Floating Map Controls
          PositionedDirectional(
            end: hPad,
            top: MediaQuery.sizeOf(context).height * 0.28,
            child: MapFloatingControls(
              onMyLocationTap: _handleLocationPermissionTap,
              onRecenterTap: () => _mapController?.animateCamera(
                CameraUpdate.newLatLngZoom(initialCenter, 13.5),
              ),
            ),
          ),

          // 4. Animated Bottom Property Preview Sheet (Horizontal PageView)
          if (selected != null && mappedItems.isNotEmpty)
            Positioned(
              left: hPad,
              right: hPad,
              bottom: AppSpacing.md,
              child: SafeArea(
                top: false,
                child: SizedBox(
                  height: 196,
                  child: PageView.builder(
                    controller: _pageController ??= PageController(
                      initialPage: mappedItems
                          .indexWhere((e) => e.id == selected.id)
                          .clamp(0, mappedItems.length - 1),
                    ),
                    itemCount: mappedItems.length,
                    onPageChanged: (idx) => _selectPropertyAt(idx, mappedItems),
                    itemBuilder: (context, idx) {
                      final item = mappedItems[idx];
                      return MapPropertyPreviewCard(
                        key: ValueKey(item.id),
                        property: item,
                        onOpenDetails: () =>
                            context.push('/listings/${item.id}'),
                        onContactSeller: () => _startChatWithSeller(item),
                        onClose: () => setState(() => _selectedProperty = null),
                      );
                    },
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MapFilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _MapFilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? DealOneTokens.navy
          : DealOneTokens.cardSurfaceOf(context),
      borderRadius: AppRadii.full,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.full,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: AppRadii.full,
            border: Border.all(
              color: selected
                  ? DealOneTokens.navy
                  : DealOneTokens.cardBorderOf(context),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? Colors.white
                    : DealOneTokens.textPrimaryOf(context),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? Colors.white
                      : DealOneTokens.textPrimaryOf(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
