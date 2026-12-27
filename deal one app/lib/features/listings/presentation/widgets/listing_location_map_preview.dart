import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';

/// Shared Geographic Location Map Preview card for all Deal One listing details.
///
/// Displays a live OpenStreetMap tile preview centered on the listing's coordinates
/// (with safe fallback), pin marker, localized city/area/governorate, and a
/// "عرض على الخريطة" button to open the full interactive map.
class ListingLocationMapPreview extends StatelessWidget {
  final ListingItem item;
  final VoidCallback onOpenMap;

  const ListingLocationMapPreview({
    super.key,
    required this.item,
    required this.onOpenMap,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hasCoords = item.latitude != null && item.longitude != null;
    final center = hasCoords
        ? LatLng(item.latitude!, item.longitude!)
        : const LatLng(30.0444, 31.2357);

    final locationTitle = item.localizedLocation(isArabic ? 'ar' : 'en');
    final governorate = item.governorateNameAr.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.map_outlined,
              size: 19,
              color: DealOneTokens.textPrimaryOf(context),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                isArabic ? 'الموقع الجغرافي' : 'Geographic Location',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: DealOneTokens.textPrimaryOf(context),
                ),
              ),
            ),
            if (hasCoords)
              Text(
                isArabic ? 'الموقع على الخريطة' : 'On Map',
                style: TextStyle(
                  fontSize: 12,
                  color: DealOneTokens.textSecondaryOf(context),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: DealOneTokens.cardDecoration(context),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              InkWell(
                onTap: onOpenMap,
                child: SizedBox(
                  height: 155,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AbsorbPointer(
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: center,
                            initialZoom: 13.5,
                            interactionOptions: const InteractionOptions(
                              flags: InteractiveFlag.none,
                            ),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate:
                                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.dealone.marketspace',
                            ),
                          ],
                        ),
                      ),
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: DealOneTokens.navy,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2.5,
                                ),
                              ),
                              child: const Icon(
                                Icons.location_on_rounded,
                                size: 22,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: const BoxDecoration(
                                color: DealOneTokens.navy,
                                borderRadius: AppRadii.full,
                              ),
                              child: Text(
                                isArabic ? 'موقع الإعلان' : 'Listing Location',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            locationTitle.isNotEmpty
                                ? locationTitle
                                : (isArabic ? 'مصر' : 'Egypt'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: DealOneTokens.textPrimaryOf(context),
                            ),
                          ),
                          if (governorate.isNotEmpty &&
                              governorate != locationTitle) ...[
                            const SizedBox(height: 2),
                            Text(
                              governorate,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: DealOneTokens.textSecondaryOf(context),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: onOpenMap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DealOneTokens.navy,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.map_outlined, size: 17),
                      label: Text(
                        isArabic ? 'عرض على الخريطة' : 'View on Map',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
