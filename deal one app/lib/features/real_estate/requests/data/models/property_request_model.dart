import 'package:market_space/features/real_estate/requests/domain/entities/property_request.dart';

class PropertyRequestModel {
  static PropertyRequest fromPurchaseRequestJson(Map<String, dynamic> json) {
    final listing = json['listing'] is Map
        ? Map<String, dynamic>.from(json['listing'] as Map)
        : const <String, dynamic>{};
    final seller = json['seller'] is Map
        ? Map<String, dynamic>.from(json['seller'] as Map)
        : const <String, dynamic>{};

    final mediaList = listing['media'] is List ? listing['media'] as List : null;
    String? thumbnail =
        json['thumbnailUrl']?.toString() ?? listing['thumbnailUrl']?.toString();
    if ((thumbnail == null || thumbnail.isEmpty) &&
        mediaList != null &&
        mediaList.isNotEmpty &&
        mediaList.first is Map) {
      final first = Map<String, dynamic>.from(mediaList.first as Map);
      thumbnail = first['publicUrl']?.toString() ?? first['url']?.toString();
    }

    final paymentType = (json['paymentType'] ?? json['requestType'] ?? '')
        .toString()
        .toLowerCase();
    final isInstallment =
        paymentType.contains('installment') ||
        json['installmentYears'] != null ||
        json['downPaymentPercent'] != null;

    final downPayment = _parseDouble(json['downPaymentPercent']);
    final years = (json['installmentYears'] as num?)?.toInt();
    final planParts = <String>[];
    if (downPayment != null) planParts.add('مقدم ${downPayment.round()}%');
    if (years != null) planParts.add('تقسيط على $years سنوات');
    final subtitleSummary =
        (json['planSummary']?.toString().trim().isNotEmpty == true)
        ? json['planSummary'].toString().trim()
        : (planParts.isNotEmpty
              ? planParts.join(' • ')
              : (json['notes']?.toString().trim() ?? 'طلب شراء عقاري'));

    final createdAt =
        DateTime.tryParse(json['createdAt']?.toString() ?? '')?.toLocal() ??
        DateTime.now();

    final listingTitle = (listing['title'] ?? json['title'] ?? 'عقار')
        .toString()
        .trim();
    final prefix = isInstallment ? 'طلب تقسيط • ' : 'عرض شراء • ';

    return PropertyRequest(
      id: (json['id'] ?? '').toString(),
      type: isInstallment
          ? PropertyRequestType.installmentQuote
          : PropertyRequestType.purchaseOffer,
      status: PropertyRequestStatus.fromBackend(
        json['status']?.toString(),
        isCustomSearch: false,
      ),
      title: listingTitle.startsWith('طلب') || listingTitle.startsWith('عرض')
          ? listingTitle
          : '$prefix$listingTitle',
      subtitleSummary: subtitleSummary,
      createdAtLabel: _relativeTimeAr(createdAt),
      createdAt: createdAt,
      listingId: (json['listingId'] ?? listing['id'])?.toString(),
      thumbnailUrl: thumbnail,
      price: _parseDouble(json['offeredPrice'] ?? json['price'] ?? listing['price']),
      currency: (json['currency'] ?? listing['currency'] ?? 'EGP').toString(),
      agencyId: (seller['id'] ?? json['sellerId'])?.toString(),
      agencyName:
          (seller['fullName'] ?? seller['name'] ?? json['agencyName'] ?? 'شريك معتمد')
              .toString()
              .trim(),
      isAgencyVerified: seller['isVerified'] != false,
      downPaymentPercent: downPayment,
      installmentYears: years,
      notes: json['notes']?.toString(),
    );
  }

  static PropertyRequest fromBuyerRequestJson(Map<String, dynamic> json) {
    final createdAt =
        DateTime.tryParse(json['createdAt']?.toString() ?? '')?.toLocal() ??
        DateTime.now();
    final matchedCount =
        (json['matchedOffersCount'] ??
                json['quotesCount'] ??
                json['offersCount'] ??
                0)
            is num
        ? ((json['matchedOffersCount'] ??
                  json['quotesCount'] ??
                  json['offersCount'] ??
                  0)
              as num)
              .toInt()
        : 0;

    final budgetMin = _parseDouble(json['budgetMin'] ?? json['minBudget']);
    final budgetMax = _parseDouble(json['budgetMax'] ?? json['maxBudget']);
    final finishing = (json['finishingLevel'] ?? json['finishing'] ?? '')
        .toString()
        .trim();

    final summaryParts = <String>[];
    if (budgetMin != null && budgetMax != null) {
      summaryParts.add(
        'الميزانية: ${_formatMillions(budgetMin)} – ${_formatMillions(budgetMax)} ج.م',
      );
    } else if (budgetMax != null) {
      summaryParts.add('الميزانية حتى ${_formatMillions(budgetMax)} ج.م');
    }
    if (finishing.isNotEmpty) {
      summaryParts.add('تشطيب $finishing');
    }
    final fallbackDesc = (json['description'] ?? json['notes'] ?? '')
        .toString()
        .trim();

    return PropertyRequest(
      id: (json['id'] ?? '').toString(),
      type: PropertyRequestType.customSearch,
      status: PropertyRequestStatus.fromBackend(
        json['status']?.toString(),
        matchedCount: matchedCount,
        isCustomSearch: true,
      ),
      title: (json['title'] ?? 'طلب بحث عقاري خاص').toString().trim(),
      subtitleSummary: summaryParts.isNotEmpty
          ? summaryParts.join(' • ')
          : (fallbackDesc.isNotEmpty ? fallbackDesc : 'طلب بحث مخصص'),
      createdAtLabel: _relativeTimeAr(createdAt),
      createdAt: createdAt,
      propertyType: json['propertyType']?.toString(),
      targetArea: (json['targetArea'] ?? json['locationText'])?.toString(),
      budgetMin: budgetMin,
      budgetMax: budgetMax,
      bedrooms: (json['bedrooms'] as num?)?.toInt(),
      finishingLevel: finishing.isNotEmpty ? finishing : null,
      paymentPreference: json['paymentPreference']?.toString(),
      notes: fallbackDesc.isNotEmpty ? fallbackDesc : null,
      matchedOffersCount: matchedCount,
    );
  }

  static MatchedOffer matchedOfferFromJson(Map<String, dynamic> json) {
    final listing = json['listing'] is Map
        ? Map<String, dynamic>.from(json['listing'] as Map)
        : const <String, dynamic>{};
    final seller = json['seller'] is Map
        ? Map<String, dynamic>.from(json['seller'] as Map)
        : const <String, dynamic>{};

    return MatchedOffer(
      id: (json['id'] ?? '').toString(),
      listingId: (json['listingId'] ?? listing['id'] ?? '').toString(),
      title: (json['title'] ?? listing['title'] ?? 'عرض عقاري مطابق')
          .toString()
          .trim(),
      locationText:
          (json['locationText'] ?? listing['locationText'] ?? 'القاهرة الجديدة')
              .toString()
              .trim(),
      price: _parseDouble(json['price'] ?? listing['price']) ?? 0,
      currency: (json['currency'] ?? listing['currency'] ?? 'EGP').toString(),
      thumbnailUrl:
          json['thumbnailUrl']?.toString() ?? listing['thumbnailUrl']?.toString(),
      agencyName:
          (json['agencyName'] ?? seller['fullName'] ?? 'مطور معتمد').toString(),
      isVerified: seller['isVerified'] != false,
      planSummary: json['planSummary']?.toString(),
    );
  }

  static double? _parseDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  static String _formatMillions(double value) {
    if (value >= 1000000) {
      final m = value / 1000000;
      return '${m.toStringAsFixed(m.truncateToDouble() == m ? 0 : 1)} مليون';
    }
    return value.round().toString();
  }

  static String _relativeTimeAr(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours == 1) return 'منذ ساعة';
    if (diff.inHours == 2) return 'منذ ساعتين';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعات';
    if (diff.inDays == 1) return 'أمس';
    if (diff.inDays < 30) return 'منذ ${diff.inDays} أيام';
    return 'منذ ${(diff.inDays / 30).floor()} شهر';
  }
}
