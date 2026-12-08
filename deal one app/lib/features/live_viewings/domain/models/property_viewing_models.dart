enum PropertyViewingType {
  physical('PHYSICAL'),
  liveVideo('LIVE_VIDEO'),
  virtualTour('VIRTUAL_TOUR');

  const PropertyViewingType(this.apiValue);
  final String apiValue;

  static PropertyViewingType fromApi(String? value) {
    switch ((value ?? '').toUpperCase()) {
      case 'LIVE_VIDEO':
        return PropertyViewingType.liveVideo;
      case 'VIRTUAL_TOUR':
        return PropertyViewingType.virtualTour;
      case 'PHYSICAL':
      default:
        return PropertyViewingType.physical;
    }
  }

  String label({required bool isArabic}) {
    switch (this) {
      case PropertyViewingType.physical:
        return isArabic ? 'معاينة فعلية' : 'Physical Viewing';
      case PropertyViewingType.liveVideo:
        return isArabic ? 'معاينة فيديو مباشرة' : 'Live Video Viewing';
      case PropertyViewingType.virtualTour:
        return isArabic ? 'جولة افتراضية' : 'Virtual Tour';
    }
  }
}

enum PropertyViewingStatus {
  scheduled('SCHEDULED'),
  live('LIVE'),
  completed('COMPLETED'),
  cancelled('CANCELLED'),
  suspended('SUSPENDED');

  const PropertyViewingStatus(this.apiValue);
  final String apiValue;

  static PropertyViewingStatus fromApi(String? value) {
    switch ((value ?? '').toUpperCase()) {
      case 'LIVE':
        return PropertyViewingStatus.live;
      case 'COMPLETED':
        return PropertyViewingStatus.completed;
      case 'CANCELLED':
        return PropertyViewingStatus.cancelled;
      case 'SUSPENDED':
        return PropertyViewingStatus.suspended;
      case 'SCHEDULED':
      default:
        return PropertyViewingStatus.scheduled;
    }
  }

  String label({required bool isArabic}) {
    switch (this) {
      case PropertyViewingStatus.scheduled:
        return isArabic ? 'قادمة' : 'Scheduled';
      case PropertyViewingStatus.live:
        return isArabic ? 'مباشر الآن' : 'Live Now';
      case PropertyViewingStatus.completed:
        return isArabic ? 'منتهية' : 'Completed';
      case PropertyViewingStatus.cancelled:
        return isArabic ? 'ملغاة' : 'Cancelled';
      case PropertyViewingStatus.suspended:
        return isArabic ? 'موقوفة' : 'Suspended';
    }
  }
}

enum ViewingTimeframeTab {
  all('all'),
  upcoming('upcoming'),
  today('today'),
  completed('completed'),
  cancelled('cancelled');

  const ViewingTimeframeTab(this.apiValue);
  final String apiValue;

  String label({required bool isArabic}) {
    switch (this) {
      case ViewingTimeframeTab.all:
        return isArabic ? 'الكل' : 'All';
      case ViewingTimeframeTab.upcoming:
        return isArabic ? 'قادمة' : 'Upcoming';
      case ViewingTimeframeTab.today:
        return isArabic ? 'اليوم' : 'Today';
      case ViewingTimeframeTab.completed:
        return isArabic ? 'منتهية' : 'Completed';
      case ViewingTimeframeTab.cancelled:
        return isArabic ? 'ملغاة' : 'Cancelled';
    }
  }
}

enum ViewingBookingStatus {
  confirmed('CONFIRMED'),
  cancelled('CANCELLED'),
  attended('ATTENDED'),
  noShow('NO_SHOW');

  const ViewingBookingStatus(this.apiValue);
  final String apiValue;

  static ViewingBookingStatus fromApi(String? value) {
    switch ((value ?? '').toUpperCase()) {
      case 'CANCELLED':
        return ViewingBookingStatus.cancelled;
      case 'ATTENDED':
        return ViewingBookingStatus.attended;
      case 'NO_SHOW':
        return ViewingBookingStatus.noShow;
      case 'CONFIRMED':
      default:
        return ViewingBookingStatus.confirmed;
    }
  }

  String label({required bool isArabic}) {
    switch (this) {
      case ViewingBookingStatus.confirmed:
        return isArabic ? 'مؤكد' : 'Confirmed';
      case ViewingBookingStatus.cancelled:
        return isArabic ? 'ملغي' : 'Cancelled';
      case ViewingBookingStatus.attended:
        return isArabic ? 'تم الحضور' : 'Attended';
      case ViewingBookingStatus.noShow:
        return isArabic ? 'لم يحضر' : 'No Show';
    }
  }
}

class ViewingPropertyMedia {
  final String id;
  final String mediaType;
  final String publicUrl;
  final String? thumbnailUrl;
  final bool isPrimary;

  const ViewingPropertyMedia({
    required this.id,
    required this.mediaType,
    required this.publicUrl,
    this.thumbnailUrl,
    this.isPrimary = false,
  });

  factory ViewingPropertyMedia.fromJson(Map<String, dynamic> json) {
    return ViewingPropertyMedia(
      id: (json['id'] ?? '').toString(),
      mediaType: (json['mediaType'] ?? 'image').toString(),
      publicUrl: (json['publicUrl'] ?? '').toString(),
      thumbnailUrl: json['thumbnailUrl']?.toString(),
      isPrimary: json['isPrimary'] == true,
    );
  }
}

class ViewingPropertySummary {
  final String id;
  final String title;
  final double price;
  final String currency;
  final String listingKind;
  final String? primaryImageUrl;
  final List<ViewingPropertyMedia> images;
  final String location;
  final String? governorateName;
  final String? cityName;
  final String? districtName;
  final double? latitude;
  final double? longitude;
  final String? categorySlug;
  final String? categoryNameAr;
  final String? categoryNameEn;
  final String publicationStatus;
  final String availabilityStatus;
  final bool isAvailable;

  const ViewingPropertySummary({
    required this.id,
    required this.title,
    required this.price,
    required this.currency,
    required this.listingKind,
    this.primaryImageUrl,
    this.images = const [],
    required this.location,
    this.governorateName,
    this.cityName,
    this.districtName,
    this.latitude,
    this.longitude,
    this.categorySlug,
    this.categoryNameAr,
    this.categoryNameEn,
    this.publicationStatus = 'published',
    this.availabilityStatus = 'available',
    this.isAvailable = true,
  });

  factory ViewingPropertySummary.fromJson(Map<String, dynamic> json) {
    final rawImages = json['images'] as List<dynamic>? ?? const [];
    return ViewingPropertySummary(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      currency: (json['currency'] ?? 'EGP').toString(),
      listingKind: (json['listingKind'] ?? 'sale').toString(),
      primaryImageUrl: json['primaryImageUrl']?.toString(),
      images: rawImages
          .whereType<Map<String, dynamic>>()
          .map(ViewingPropertyMedia.fromJson)
          .toList(),
      location: (json['location'] ?? '').toString(),
      governorateName: json['governorateName']?.toString(),
      cityName: json['cityName']?.toString(),
      districtName: json['districtName']?.toString(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      categorySlug: json['categorySlug']?.toString(),
      categoryNameAr: json['categoryNameAr']?.toString(),
      categoryNameEn: json['categoryNameEn']?.toString(),
      publicationStatus: (json['publicationStatus'] ?? 'published').toString(),
      availabilityStatus:
          (json['availabilityStatus'] ?? 'available').toString(),
      isAvailable: json['isAvailable'] != false,
    );
  }
}

class ViewingSellerSummary {
  final String id;
  final String accountId;
  final String name;
  final String? avatarUrl;
  final String sellerType;
  final bool isVerified;
  final String verificationTier;

  const ViewingSellerSummary({
    required this.id,
    required this.accountId,
    required this.name,
    this.avatarUrl,
    this.sellerType = 'INDIVIDUAL',
    this.isVerified = false,
    this.verificationTier = 'NONE',
  });

  factory ViewingSellerSummary.fromJson(Map<String, dynamic> json) {
    return ViewingSellerSummary(
      id: (json['id'] ?? '').toString(),
      accountId: (json['accountId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      avatarUrl: json['avatarUrl']?.toString(),
      sellerType: (json['sellerType'] ?? 'INDIVIDUAL').toString(),
      isVerified: json['isVerified'] == true,
      verificationTier: (json['verificationTier'] ?? 'NONE').toString(),
    );
  }
}

class MyViewingBookingSummary {
  final String id;
  final ViewingBookingStatus status;
  final DateTime bookedAt;
  final String? notes;

  const MyViewingBookingSummary({
    required this.id,
    required this.status,
    required this.bookedAt,
    this.notes,
  });

  bool get isConfirmed => status == ViewingBookingStatus.confirmed;

  factory MyViewingBookingSummary.fromJson(Map<String, dynamic> json) {
    return MyViewingBookingSummary(
      id: (json['id'] ?? '').toString(),
      status: ViewingBookingStatus.fromApi(json['status']?.toString()),
      bookedAt: DateTime.tryParse((json['bookedAt'] ?? '').toString()) ??
          DateTime.now(),
      notes: json['notes']?.toString(),
    );
  }
}

class PropertyViewingEntity {
  final String id;
  final String propertyId;
  final String sellerId;
  final String sellerAccountId;
  final String title;
  final String? description;
  final PropertyViewingType viewingType;
  final String scheduledDate;
  final String startTime;
  final String endTime;
  final DateTime startsAt;
  final DateTime endsAt;
  final String location;
  final String? meetingUrl;
  final String? meetingInstructions;
  final int capacity;
  final int availableSlots;
  final int bookedCount;
  final PropertyViewingStatus status;
  final String? cancellationReason;
  final DateTime? cancelledAt;
  final String? suspensionReason;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isOwner;
  final MyViewingBookingSummary? myBooking;
  final ViewingPropertySummary property;
  final ViewingSellerSummary seller;

  const PropertyViewingEntity({
    required this.id,
    required this.propertyId,
    required this.sellerId,
    required this.sellerAccountId,
    required this.title,
    this.description,
    required this.viewingType,
    required this.scheduledDate,
    required this.startTime,
    required this.endTime,
    required this.startsAt,
    required this.endsAt,
    required this.location,
    this.meetingUrl,
    this.meetingInstructions,
    required this.capacity,
    required this.availableSlots,
    required this.bookedCount,
    required this.status,
    this.cancellationReason,
    this.cancelledAt,
    this.suspensionReason,
    required this.createdAt,
    required this.updatedAt,
    this.isOwner = false,
    this.myBooking,
    required this.property,
    required this.seller,
  });

  bool get isFull => availableSlots <= 0;
  bool get isBookedByMe => myBooking?.isConfirmed == true;
  bool get isBookable =>
      (status == PropertyViewingStatus.scheduled ||
          status == PropertyViewingStatus.live) &&
      endsAt.isAfter(DateTime.now()) &&
      property.isAvailable &&
      !isOwner;

  PropertyViewingEntity copyWith({
    int? availableSlots,
    int? bookedCount,
    PropertyViewingStatus? status,
    MyViewingBookingSummary? myBooking,
    bool clearMyBooking = false,
  }) {
    return PropertyViewingEntity(
      id: id,
      propertyId: propertyId,
      sellerId: sellerId,
      sellerAccountId: sellerAccountId,
      title: title,
      description: description,
      viewingType: viewingType,
      scheduledDate: scheduledDate,
      startTime: startTime,
      endTime: endTime,
      startsAt: startsAt,
      endsAt: endsAt,
      location: location,
      meetingUrl: meetingUrl,
      meetingInstructions: meetingInstructions,
      capacity: capacity,
      availableSlots: availableSlots ?? this.availableSlots,
      bookedCount: bookedCount ?? this.bookedCount,
      status: status ?? this.status,
      cancellationReason: cancellationReason,
      cancelledAt: cancelledAt,
      suspensionReason: suspensionReason,
      createdAt: createdAt,
      updatedAt: updatedAt,
      isOwner: isOwner,
      myBooking: clearMyBooking ? null : (myBooking ?? this.myBooking),
      property: property,
      seller: seller,
    );
  }

  factory PropertyViewingEntity.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return PropertyViewingEntity(
      id: (json['id'] ?? '').toString(),
      propertyId: (json['propertyId'] ?? '').toString(),
      sellerId: (json['sellerId'] ?? '').toString(),
      sellerAccountId: (json['sellerAccountId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: json['description']?.toString(),
      viewingType: PropertyViewingType.fromApi(json['viewingType']?.toString()),
      scheduledDate: (json['scheduledDate'] ?? '').toString(),
      startTime: (json['startTime'] ?? '').toString(),
      endTime: (json['endTime'] ?? '').toString(),
      startsAt: DateTime.tryParse((json['startsAt'] ?? '').toString()) ?? now,
      endsAt: DateTime.tryParse((json['endsAt'] ?? '').toString()) ?? now,
      location: (json['location'] ?? '').toString(),
      meetingUrl: json['meetingUrl']?.toString(),
      meetingInstructions: json['meetingInstructions']?.toString(),
      capacity: (json['capacity'] as num?)?.toInt() ?? 1,
      availableSlots: (json['availableSlots'] as num?)?.toInt() ?? 0,
      bookedCount: (json['bookedCount'] as num?)?.toInt() ?? 0,
      status: PropertyViewingStatus.fromApi(json['status']?.toString()),
      cancellationReason: json['cancellationReason']?.toString(),
      cancelledAt: json['cancelledAt'] != null
          ? DateTime.tryParse(json['cancelledAt'].toString())
          : null,
      suspensionReason: json['suspensionReason']?.toString(),
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? now,
      updatedAt:
          DateTime.tryParse((json['updatedAt'] ?? '').toString()) ?? now,
      isOwner: json['isOwner'] == true,
      myBooking: json['myBooking'] is Map<String, dynamic>
          ? MyViewingBookingSummary.fromJson(
              json['myBooking'] as Map<String, dynamic>,
            )
          : null,
      property: ViewingPropertySummary.fromJson(
        (json['property'] as Map<String, dynamic>?) ?? const {},
      ),
      seller: ViewingSellerSummary.fromJson(
        (json['seller'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}

class ViewingBookingAttendee {
  final String id;
  final String viewingId;
  final String userId;
  final ViewingBookingStatus status;
  final String? notes;
  final String? cancellationReason;
  final DateTime bookedAt;
  final DateTime? cancelledAt;
  final String buyerName;
  final String? buyerAvatarUrl;
  final String? buyerPhone;

  const ViewingBookingAttendee({
    required this.id,
    required this.viewingId,
    required this.userId,
    required this.status,
    this.notes,
    this.cancellationReason,
    required this.bookedAt,
    this.cancelledAt,
    required this.buyerName,
    this.buyerAvatarUrl,
    this.buyerPhone,
  });

  factory ViewingBookingAttendee.fromJson(Map<String, dynamic> json) {
    final buyer = (json['buyer'] as Map<String, dynamic>?) ?? const {};
    return ViewingBookingAttendee(
      id: (json['id'] ?? '').toString(),
      viewingId: (json['viewingId'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      status: ViewingBookingStatus.fromApi(json['status']?.toString()),
      notes: json['notes']?.toString(),
      cancellationReason: json['cancellationReason']?.toString(),
      bookedAt: DateTime.tryParse((json['bookedAt'] ?? '').toString()) ??
          DateTime.now(),
      cancelledAt: json['cancelledAt'] != null
          ? DateTime.tryParse(json['cancelledAt'].toString())
          : null,
      buyerName: (buyer['fullName'] ?? '').toString(),
      buyerAvatarUrl: buyer['avatarUrl']?.toString(),
      buyerPhone: buyer['phone']?.toString(),
    );
  }
}

class ViewingBookingsListResponse {
  final String viewingId;
  final String propertyId;
  final String title;
  final int capacity;
  final int availableSlots;
  final PropertyViewingStatus status;
  final List<ViewingBookingAttendee> items;

  const ViewingBookingsListResponse({
    required this.viewingId,
    required this.propertyId,
    required this.title,
    required this.capacity,
    required this.availableSlots,
    required this.status,
    required this.items,
  });

  factory ViewingBookingsListResponse.fromJson(Map<String, dynamic> json) {
    final raw = json['items'] as List<dynamic>? ?? const [];
    return ViewingBookingsListResponse(
      viewingId: (json['viewingId'] ?? '').toString(),
      propertyId: (json['propertyId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      capacity: (json['capacity'] as num?)?.toInt() ?? 0,
      availableSlots: (json['availableSlots'] as num?)?.toInt() ?? 0,
      status: PropertyViewingStatus.fromApi(json['status']?.toString()),
      items: raw
          .whereType<Map<String, dynamic>>()
          .map(ViewingBookingAttendee.fromJson)
          .toList(),
    );
  }
}

class MyBookedViewingItem {
  final String id;
  final ViewingBookingStatus status;
  final String? notes;
  final String? cancellationReason;
  final DateTime bookedAt;
  final DateTime? cancelledAt;
  final PropertyViewingEntity viewing;

  const MyBookedViewingItem({
    required this.id,
    required this.status,
    this.notes,
    this.cancellationReason,
    required this.bookedAt,
    this.cancelledAt,
    required this.viewing,
  });

  factory MyBookedViewingItem.fromJson(Map<String, dynamic> json) {
    return MyBookedViewingItem(
      id: (json['id'] ?? '').toString(),
      status: ViewingBookingStatus.fromApi(json['status']?.toString()),
      notes: json['notes']?.toString(),
      cancellationReason: json['cancellationReason']?.toString(),
      bookedAt: DateTime.tryParse((json['bookedAt'] ?? '').toString()) ??
          DateTime.now(),
      cancelledAt: json['cancelledAt'] != null
          ? DateTime.tryParse(json['cancelledAt'].toString())
          : null,
      viewing: PropertyViewingEntity.fromJson(
        (json['viewing'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}

class ViewingsPagination {
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  const ViewingsPagination({
    this.total = 0,
    this.page = 1,
    this.limit = 20,
    this.totalPages = 1,
  });

  bool get hasMore => page < totalPages;

  factory ViewingsPagination.fromJson(Map<String, dynamic> json) {
    return ViewingsPagination(
      total: (json['total'] as num?)?.toInt() ?? 0,
      page: (json['page'] as num?)?.toInt() ?? 1,
      limit: (json['limit'] as num?)?.toInt() ?? 20,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
    );
  }
}

class PaginatedViewingsResponse {
  final List<PropertyViewingEntity> items;
  final ViewingsPagination pagination;

  const PaginatedViewingsResponse({
    required this.items,
    required this.pagination,
  });

  factory PaginatedViewingsResponse.fromJson(Map<String, dynamic> json) {
    final raw = json['items'] as List<dynamic>? ?? const [];
    return PaginatedViewingsResponse(
      items: raw
          .whereType<Map<String, dynamic>>()
          .map(PropertyViewingEntity.fromJson)
          .toList(),
      pagination: ViewingsPagination.fromJson(
        (json['pagination'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}

class SellerViewingsSummary {
  final int totalViewings;
  final int upcomingCount;
  final int todayCount;
  final int totalConfirmedBookings;

  const SellerViewingsSummary({
    this.totalViewings = 0,
    this.upcomingCount = 0,
    this.todayCount = 0,
    this.totalConfirmedBookings = 0,
  });

  factory SellerViewingsSummary.fromJson(Map<String, dynamic> json) {
    return SellerViewingsSummary(
      totalViewings: (json['totalViewings'] as num?)?.toInt() ?? 0,
      upcomingCount: (json['upcomingCount'] as num?)?.toInt() ?? 0,
      todayCount: (json['todayCount'] as num?)?.toInt() ?? 0,
      totalConfirmedBookings:
          (json['totalConfirmedBookings'] as num?)?.toInt() ?? 0,
    );
  }
}

class SellerViewingsResponse {
  final List<PropertyViewingEntity> items;
  final ViewingsPagination pagination;
  final SellerViewingsSummary summary;

  const SellerViewingsResponse({
    required this.items,
    required this.pagination,
    required this.summary,
  });

  factory SellerViewingsResponse.fromJson(Map<String, dynamic> json) {
    final raw = json['items'] as List<dynamic>? ?? const [];
    return SellerViewingsResponse(
      items: raw
          .whereType<Map<String, dynamic>>()
          .map(PropertyViewingEntity.fromJson)
          .toList(),
      pagination: ViewingsPagination.fromJson(
        (json['pagination'] as Map<String, dynamic>?) ?? const {},
      ),
      summary: SellerViewingsSummary.fromJson(
        (json['summary'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}

class ViewingFilterState {
  final String searchQuery;
  final ViewingTimeframeTab timeframe;
  final PropertyViewingType? viewingType;
  final String? area;
  final String? propertyType;
  final double? minPrice;
  final double? maxPrice;
  final String? dateFrom;
  final String? dateTo;
  final String? propertyId;
  final String sort;

  const ViewingFilterState({
    this.searchQuery = '',
    this.timeframe = ViewingTimeframeTab.upcoming,
    this.viewingType,
    this.area,
    this.propertyType,
    this.minPrice,
    this.maxPrice,
    this.dateFrom,
    this.dateTo,
    this.propertyId,
    this.sort = 'soonest',
  });

  bool get hasActiveFilters =>
      viewingType != null ||
      (area != null && area!.trim().isNotEmpty) ||
      (propertyType != null && propertyType!.trim().isNotEmpty) ||
      minPrice != null ||
      maxPrice != null ||
      (dateFrom != null && dateFrom!.isNotEmpty) ||
      (dateTo != null && dateTo!.isNotEmpty);

  Map<String, dynamic> toQueryParameters({int page = 1, int limit = 20}) {
    final params = <String, dynamic>{
      'page': page,
      'limit': limit,
      'timeframe': timeframe.apiValue,
      'sort': sort,
    };
    if (searchQuery.trim().isNotEmpty) params['q'] = searchQuery.trim();
    if (viewingType != null) params['viewingType'] = viewingType!.apiValue;
    if (area != null && area!.trim().isNotEmpty) params['area'] = area!.trim();
    if (propertyType != null && propertyType!.trim().isNotEmpty) {
      params['propertyType'] = propertyType!.trim();
    }
    if (minPrice != null) params['minPrice'] = minPrice;
    if (maxPrice != null) params['maxPrice'] = maxPrice;
    if (dateFrom != null && dateFrom!.isNotEmpty) params['dateFrom'] = dateFrom;
    if (dateTo != null && dateTo!.isNotEmpty) params['dateTo'] = dateTo;
    if (propertyId != null && propertyId!.isNotEmpty) {
      params['propertyId'] = propertyId;
    }
    return params;
  }

  ViewingFilterState copyWith({
    String? searchQuery,
    ViewingTimeframeTab? timeframe,
    PropertyViewingType? viewingType,
    bool clearViewingType = false,
    String? area,
    bool clearArea = false,
    String? propertyType,
    bool clearPropertyType = false,
    double? minPrice,
    bool clearMinPrice = false,
    double? maxPrice,
    bool clearMaxPrice = false,
    String? dateFrom,
    bool clearDateFrom = false,
    String? dateTo,
    bool clearDateTo = false,
    String? propertyId,
    String? sort,
  }) {
    return ViewingFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      timeframe: timeframe ?? this.timeframe,
      viewingType: clearViewingType ? null : (viewingType ?? this.viewingType),
      area: clearArea ? null : (area ?? this.area),
      propertyType:
          clearPropertyType ? null : (propertyType ?? this.propertyType),
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      dateFrom: clearDateFrom ? null : (dateFrom ?? this.dateFrom),
      dateTo: clearDateTo ? null : (dateTo ?? this.dateTo),
      propertyId: propertyId ?? this.propertyId,
      sort: sort ?? this.sort,
    );
  }
}

class CreateViewingRequest {
  final String propertyId;
  final String title;
  final String? description;
  final PropertyViewingType viewingType;
  final String scheduledDate;
  final String startTime;
  final String endTime;
  final String? location;
  final String? meetingUrl;
  final String? meetingInstructions;
  final int capacity;

  const CreateViewingRequest({
    required this.propertyId,
    required this.title,
    this.description,
    required this.viewingType,
    required this.scheduledDate,
    required this.startTime,
    required this.endTime,
    this.location,
    this.meetingUrl,
    this.meetingInstructions,
    required this.capacity,
  });

  Map<String, dynamic> toJson() {
    return {
      'propertyId': propertyId,
      'title': title.trim(),
      if (description != null && description!.trim().isNotEmpty)
        'description': description!.trim(),
      'viewingType': viewingType.apiValue,
      'scheduledDate': scheduledDate,
      'startTime': startTime,
      'endTime': endTime,
      if (location != null && location!.trim().isNotEmpty)
        'location': location!.trim(),
      if (meetingUrl != null && meetingUrl!.trim().isNotEmpty)
        'meetingUrl': meetingUrl!.trim(),
      if (meetingInstructions != null && meetingInstructions!.trim().isNotEmpty)
        'meetingInstructions': meetingInstructions!.trim(),
      'capacity': capacity,
    };
  }
}

class UpdateViewingRequest {
  final String? title;
  final String? description;
  final PropertyViewingType? viewingType;
  final String? scheduledDate;
  final String? startTime;
  final String? endTime;
  final String? location;
  final String? meetingUrl;
  final String? meetingInstructions;
  final int? capacity;
  final PropertyViewingStatus? status;
  final String? cancellationReason;

  const UpdateViewingRequest({
    this.title,
    this.description,
    this.viewingType,
    this.scheduledDate,
    this.startTime,
    this.endTime,
    this.location,
    this.meetingUrl,
    this.meetingInstructions,
    this.capacity,
    this.status,
    this.cancellationReason,
  });

  Map<String, dynamic> toJson() {
    return {
      if (title != null) 'title': title!.trim(),
      if (description != null) 'description': description!.trim(),
      if (viewingType != null) 'viewingType': viewingType!.apiValue,
      if (scheduledDate != null) 'scheduledDate': scheduledDate,
      if (startTime != null) 'startTime': startTime,
      if (endTime != null) 'endTime': endTime,
      if (location != null) 'location': location!.trim(),
      if (meetingUrl != null && meetingUrl!.trim().isNotEmpty)
        'meetingUrl': meetingUrl!.trim(),
      if (meetingInstructions != null)
        'meetingInstructions': meetingInstructions!.trim(),
      if (capacity != null) 'capacity': capacity,
      if (status != null) 'status': status!.apiValue,
      if (cancellationReason != null && cancellationReason!.trim().isNotEmpty)
        'cancellationReason': cancellationReason!.trim(),
    };
  }
}
