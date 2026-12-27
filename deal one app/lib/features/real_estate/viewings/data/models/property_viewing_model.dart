import 'package:market_space/features/real_estate/viewings/domain/entities/property_viewing.dart';

class PropertyViewingModel {
  final String id;
  final String propertyId;
  final String propertyTitle;
  final String? thumbnailUrl;
  final String locationText;
  final double? latitude;
  final double? longitude;
  final double price;
  final String currency;
  final String sellerId;
  final String sellerName;
  final bool isSellerVerified;
  final ViewingType viewingType;
  final DateTime scheduledAt;
  final ViewingStatus status;
  final String? notes;
  final int? userRating;

  const PropertyViewingModel({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    this.thumbnailUrl,
    required this.locationText,
    this.latitude,
    this.longitude,
    required this.price,
    required this.currency,
    required this.sellerId,
    required this.sellerName,
    required this.isSellerVerified,
    required this.viewingType,
    required this.scheduledAt,
    required this.status,
    this.notes,
    this.userRating,
  });

  factory PropertyViewingModel.fromJson(Map<String, dynamic> json) {
    final listing = json['listing'] is Map
        ? Map<String, dynamic>.from(json['listing'] as Map)
        : (json['property'] is Map
              ? Map<String, dynamic>.from(json['property'] as Map)
              : const <String, dynamic>{});

    final provider = json['provider'] is Map
        ? Map<String, dynamic>.from(json['provider'] as Map)
        : (json['seller'] is Map
              ? Map<String, dynamic>.from(json['seller'] as Map)
              : const <String, dynamic>{});

    final mediaList = listing['media'] is List ? listing['media'] as List : null;
    String? thumbnail =
        json['thumbnailUrl']?.toString() ??
        listing['thumbnailUrl']?.toString() ??
        listing['coverImageUrl']?.toString();
    if ((thumbnail == null || thumbnail.isEmpty) &&
        mediaList != null &&
        mediaList.isNotEmpty &&
        mediaList.first is Map) {
      final firstMedia = Map<String, dynamic>.from(mediaList.first as Map);
      thumbnail =
          firstMedia['publicUrl']?.toString() ?? firstMedia['url']?.toString();
    }

    final area = listing['area'] is Map
        ? Map<String, dynamic>.from(listing['area'] as Map)
        : const <String, dynamic>{};
    final city = area['city'] is Map
        ? Map<String, dynamic>.from(area['city'] as Map)
        : const <String, dynamic>{};

    final locationParts = [
      if ((area['nameAr'] ?? '').toString().trim().isNotEmpty)
        area['nameAr'].toString().trim(),
      if ((city['nameAr'] ?? '').toString().trim().isNotEmpty)
        city['nameAr'].toString().trim(),
    ];
    final locationText =
        (json['locationText'] ??
                listing['locationText'] ??
                listing['address'] ??
                (locationParts.isNotEmpty
                    ? locationParts.join('، ')
                    : 'القاهرة الجديدة'))
            .toString()
            .trim();

    final scheduledRaw =
        json['scheduledAt'] ??
        json['bookingDate'] ??
        json['appointmentAt'] ??
        json['createdAt'];
    final scheduledAt =
        DateTime.tryParse(scheduledRaw?.toString() ?? '')?.toLocal() ??
        DateTime.now().add(const Duration(days: 1));

    return PropertyViewingModel(
      id: (json['id'] ?? '').toString(),
      propertyId:
          (json['listingId'] ?? json['propertyId'] ?? listing['id'] ?? '')
              .toString(),
      propertyTitle:
          (json['propertyTitle'] ?? listing['title'] ?? 'معاينة عقار')
              .toString()
              .trim(),
      thumbnailUrl: thumbnail,
      locationText: locationText,
      latitude: _parseDoubleNullable(json['latitude'] ?? listing['latitude']),
      longitude: _parseDoubleNullable(
        json['longitude'] ?? listing['longitude'],
      ),
      price: _parseDouble(json['price'] ?? listing['price']),
      currency: (json['currency'] ?? listing['currency'] ?? 'EGP').toString(),
      sellerId:
          (json['providerId'] ??
                  json['sellerId'] ??
                  provider['id'] ??
                  listing['sellerId'] ??
                  '')
              .toString(),
      sellerName:
          (json['sellerName'] ??
                  provider['fullName'] ??
                  provider['name'] ??
                  'شريك عقاري معتمد')
              .toString()
              .trim(),
      isSellerVerified: provider['isVerified'] != false,
      viewingType: ViewingType.fromBackend(
        (json['viewingType'] ?? json['bookingType'] ?? json['mode'])
            ?.toString(),
      ),
      scheduledAt: scheduledAt,
      status: ViewingStatus.fromBackend(json['status']?.toString()),
      notes: json['notes']?.toString() ?? json['note']?.toString(),
      userRating: (json['userRating'] as num?)?.toInt(),
    );
  }

  PropertyViewing toEntity() {
    return PropertyViewing(
      id: id,
      propertyId: propertyId,
      propertyTitle: propertyTitle,
      thumbnailUrl: thumbnailUrl,
      locationText: locationText,
      latitude: latitude,
      longitude: longitude,
      price: price,
      currency: currency,
      sellerId: sellerId,
      sellerName: sellerName,
      isSellerVerified: isSellerVerified,
      viewingType: viewingType,
      scheduledAt: scheduledAt,
      status: status,
      notes: notes,
      userRating: userRating,
    );
  }

  static double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double? _parseDoubleNullable(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}

class ViewingCountsModel {
  static ViewingStatusCounts fromJson(Map<String, dynamic>? json) {
    if (json == null) return const ViewingStatusCounts();
    return ViewingStatusCounts(
      upcoming: (json['upcoming'] ?? json['confirmed'] ?? 0) is num
          ? ((json['upcoming'] ?? json['confirmed'] ?? 0) as num).toInt()
          : 0,
      pending: (json['pending'] ?? 0) is num
          ? (json['pending'] as num).toInt()
          : 0,
      completed: (json['completed'] ?? 0) is num
          ? (json['completed'] as num).toInt()
          : 0,
      cancelled: (json['cancelled'] ?? 0) is num
          ? (json['cancelled'] as num).toInt()
          : 0,
    );
  }
}
