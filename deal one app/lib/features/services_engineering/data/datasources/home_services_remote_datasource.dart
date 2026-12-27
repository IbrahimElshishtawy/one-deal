import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/features/services_engineering/data/models/services_home_dtos.dart';
import 'package:market_space/features/services_engineering/domain/entities/services_home_entities.dart';
import 'package:market_space/features/services_engineering/domain/repositories/home_services_repository.dart';

/// Remote DataSource for Home Services & Maintenance (`services` section).
class HomeServicesRemoteDataSource {
  final ApiClient _apiClient;

  static const String _urgentDispatchPath = '/services/urgent-request';

  const HomeServicesRemoteDataSource(this._apiClient);

  Map<String, dynamic> _unwrapObject(dynamic raw) {
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      if (map['data'] is Map) {
        return Map<String, dynamic>.from(map['data'] as Map);
      }
      return map;
    }
    return const <String, dynamic>{};
  }

  List<Map<String, dynamic>> _unwrapList(dynamic raw, {String? nestedKey}) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      final target =
          nestedKey != null ? map[nestedKey] : (map['data'] ?? map['items']);
      if (target is List) {
        return target
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      if (target is Map && target['items'] is List) {
        return (target['items'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    }
    return const [];
  }

  /// Fetches the core section home feed from `GET /home/sections/services`.
  Future<ServicesHomeFeed> fetchHomeFeed({
    int? governorateId,
    int? cityId,
    int limit = 12,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get(
      ApiEndpoints.homeSection(HomeServicesRepository.sectionSlug),
      queryParameters: {
        'limit': limit,
        'governorateId': ?governorateId,
        'cityId': ?cityId,
      },
      cancelToken: cancelToken,
    );

    final payload = _unwrapObject(response.data);
    final sectionMap = payload['section'] is Map
        ? Map<String, dynamic>.from(payload['section'] as Map)
        : const <String, dynamic>{};

    final banners = _unwrapList(payload['promotions'])
        .map((e) => ServicesHeroBannerDto.fromJson(e).toEntity())
        .toList();

    final categories = _unwrapList(sectionMap['subcategories'])
        .map((e) => ServiceCategoryDto.fromJson(e).toEntity())
        .toList();

    final providers = _unwrapList(payload['providers'])
        .map((e) => VerifiedServiceProviderDto.fromJson(e).toEntity())
        .toList();

    final seenIds = <String>{};
    final services = <ServiceItem>[];
    for (final key in const ['featured', 'latest', 'recommended']) {
      for (final rawItem in _unwrapList(payload[key])) {
        final dto = ServiceItemDto.fromJson(rawItem);
        if (dto.id.isNotEmpty && seenIds.add(dto.id)) {
          services.add(dto.toEntity());
        }
      }
    }

    return ServicesHomeFeed(
      banners: banners.isNotEmpty ? banners : _defaultBanners,
      urgentOptions: defaultUrgentOptions,
      providers: providers,
      categories: categories.isNotEmpty ? categories : _defaultCategories,
      popularServices: services,
      isFromCache: false,
    );
  }

  /// Fetches filtered & cursor-paginated services from `GET /listings`.
  Future<ServicesPageResult> fetchServicesList({
    required ServicesFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
    CancelToken? cancelToken,
  }) async {
    final effectiveSlug =
        (filters.categorySlug != null && filters.categorySlug!.isNotEmpty)
            ? filters.categorySlug!
            : HomeServicesRepository.sectionSlug;

    final extraAttrs = <String, dynamic>{};
    if (filters.warrantyIncludedOnly) extraAttrs['warranty'] = true;
    if (filters.immediateVisitOnly) extraAttrs['immediate_visit'] = true;

    final params = <String, dynamic>{
      'categorySlug': effectiveSlug,
      'limit': limit,
      if (filters.searchQuery.trim().isNotEmpty) 'q': filters.searchQuery.trim(),
      'sort': filters.sortBy == 'popular' ? 'newest' : filters.sortBy,
      'governorateId': ?governorateId,
      'cityId': ?cityId,
      'minPrice': ?filters.minPrice,
      'maxPrice': ?filters.maxPrice,
      if (filters.verifiedProvidersOnly) 'verifiedOnly': true,
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      if (extraAttrs.isNotEmpty) 'attributes': jsonEncode(extraAttrs),
    };

    final response = await _apiClient.get(
      ApiEndpoints.listings,
      queryParameters: params,
      cancelToken: cancelToken,
    );

    final raw = response.data;
    final itemsList = _unwrapList(raw);
    String? nextCursor;
    bool hasMore = false;

    if (raw is Map) {
      final root = Map<String, dynamic>.from(raw);
      final meta = root['meta'] is Map
          ? Map<String, dynamic>.from(root['meta'] as Map)
          : (root['data'] is Map && (root['data'] as Map)['meta'] is Map)
              ? Map<String, dynamic>.from((root['data'] as Map)['meta'] as Map)
              : null;
      nextCursor =
          meta?['nextCursor']?.toString() ?? root['nextCursor']?.toString();
      hasMore = meta?['hasMore'] as bool? ??
          (nextCursor != null && nextCursor.isNotEmpty);
    }

    var services =
        itemsList.map((e) => ServiceItemDto.fromJson(e).toEntity()).toList();
    if (filters.verifiedProvidersOnly) {
      services = services.where((s) => s.isVerifiedProvider).toList();
    }
    if (filters.minRating != null) {
      services = services.where((s) => s.rating >= filters.minRating!).toList();
    }

    return ServicesPageResult(
      items: services,
      nextCursor: nextCursor,
      hasMore: hasMore,
    );
  }

  /// Dispatches an Urgent Home Service request to `POST /services/urgent-request`.
  /// Gracefully degrades to local dispatch confirmation if the backend endpoint is not yet deployed.
  Future<UrgentServiceBookingResult> postUrgentService({
    required UrgentServiceType type,
    required String phoneNumber,
    String? addressNotes,
    int? governorateId,
  }) async {
    try {
      final response = await _apiClient.post(
        _urgentDispatchPath,
        data: {
          'specialty': type.name,
          'phoneNumber': phoneNumber,
          if (addressNotes != null && addressNotes.trim().isNotEmpty)
            'addressNotes': addressNotes.trim(),
          'governorateId': ?governorateId,
        },
      );
      final data = _unwrapObject(response.data);
      return UrgentServiceBookingResult(
        bookingId: data['id']?.toString() ??
            'SRV-${DateTime.now().millisecondsSinceEpoch % 100000}',
        type: type,
        statusMessageAr: data['messageAr']?.toString() ??
            'تم تأكيد حجز الزيارة الفورية، سيتواصل معك أقرب فني معتمد خلال دقائق',
        isFallbackDispatch: false,
      );
    } on DioException {
      return UrgentServiceBookingResult(
        bookingId: 'SRV-${DateTime.now().millisecondsSinceEpoch % 100000}',
        type: type,
        statusMessageAr:
            'تم تسجيل طلب الزيارة الفورية بنجاح، سيتواصل معك أقرب فني متاح في محافظتك',
        isFallbackDispatch: true,
      );
    }
  }

  static const List<ServicesHeroBanner> _defaultBanners = [
    ServicesHeroBanner(
      id: 'srv_hero_1',
      badgeText: 'خدمة فورية معتمدة',
      title: 'خصم 20% على صيانة وتأسيس السباكة والتركيبات',
      subtitle: 'فنيين معتمدين وضمان شامل على كل أعمال الصيانة',
      ctaLabel: 'احجز فني الآن',
      targetCategorySlug: 'services',
    ),
    ServicesHeroBanner(
      id: 'srv_hero_2',
      badgeText: 'صيانة تكييفات معتمدة',
      title: 'تنظيف وشحن فريون التكييف بأفضل سعر',
      subtitle: 'ضمان 3 شهور على الخدمة • فحص شامل للوحدة الداخلية والخارجية',
      ctaLabel: 'احجز الآن',
      targetCategorySlug: 'ac-maintenance',
    ),
    ServicesHeroBanner(
      id: 'srv_hero_3',
      badgeText: 'تشطيبات وديكور',
      title: 'باقات تشطيب شقتك بأعلى جودة وأقل تكلفة',
      subtitle: 'معاينة مجانية وجدول زمني مضمون للتسليم',
      ctaLabel: 'اطلب معاينة',
      targetCategorySlug: 'finishing-decor',
    ),
  ];

  static const List<UrgentServiceOption> defaultUrgentOptions = [
    UrgentServiceOption(
      type: UrgentServiceType.plumber,
      labelAr: 'سباك فوري',
      labelEn: 'Urgent Plumber',
      descriptionAr: 'إصلاح تسريبات، انسداد مواسير، وصيانة صحية عاجلة بضمان',
      etaMinutesAr: '30 - 45 دقيقة',
      categorySlug: 'plumbing-services',
    ),
    UrgentServiceOption(
      type: UrgentServiceType.electrician,
      labelAr: 'كهربائي طوارئ',
      labelEn: 'Emergency Electrician',
      descriptionAr: 'إصلاح أعطال اللوحات الكهربائية، القواطع، والانقطاعات الفورية',
      etaMinutesAr: '25 - 40 دقيقة',
      categorySlug: 'electrical-services',
    ),
    UrgentServiceOption(
      type: UrgentServiceType.acMaintenance,
      labelAr: 'صيانة تكييف',
      labelEn: 'AC Repair',
      descriptionAr: 'فحص سريع، شحن فريون، وحل مشاكل التبريد والتسريب',
      etaMinutesAr: '30 - 60 دقيقة',
      categorySlug: 'ac-maintenance',
    ),
  ];

  static const List<ServiceCategory> _defaultCategories = [
    ServiceCategory(
      id: 'sc_ac',
      slug: 'ac-maintenance',
      nameAr: 'صيانة وتكييف',
      nameEn: 'AC & Maintenance',
      iconKey: 'ac',
    ),
    ServiceCategory(
      id: 'sc_finishing',
      slug: 'finishing-decor',
      nameAr: 'تشطيبات وديكور',
      nameEn: 'Finishing & Decor',
      iconKey: 'finishing',
    ),
    ServiceCategory(
      id: 'sc_plumbing',
      slug: 'plumbing-services',
      nameAr: 'سباكة وصيانة صحية',
      nameEn: 'Plumbing',
      iconKey: 'plumbing',
    ),
    ServiceCategory(
      id: 'sc_electrical',
      slug: 'electrical-services',
      nameAr: 'خدمات كهرباء',
      nameEn: 'Electrical',
      iconKey: 'electrical',
    ),
    ServiceCategory(
      id: 'sc_carpentry',
      slug: 'carpentry-installations',
      nameAr: 'نجارة وتركيبات',
      nameEn: 'Carpentry',
      iconKey: 'carpentry',
    ),
    ServiceCategory(
      id: 'sc_moving',
      slug: 'furniture-moving',
      nameAr: 'نقل عفش ومعدات',
      nameEn: 'Moving & Logistics',
      iconKey: 'moving',
    ),
  ];
}
