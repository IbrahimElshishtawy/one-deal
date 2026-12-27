import 'package:intl/intl.dart';
import 'package:market_space/core/widgets/cards/models/listing_card_view_data.dart';
import 'package:market_space/features/seller_profile/domain/entities/seller_profile.dart';

class SellerProfileModel {
  static SellerProfile fromJson(Map<String, dynamic> json) {
    final owner = json['owner'] is Map
        ? Map<String, dynamic>.from(json['owner'] as Map)
        : const <String, dynamic>{};
    final stats = json['stats'] is Map
        ? Map<String, dynamic>.from(json['stats'] as Map)
        : const <String, dynamic>{};

    final rawSections = json['activeSections'] ?? json['sections'];
    final sections = <SellerSectionChip>[SellerSectionChip.all];
    if (rawSections is List) {
      for (final item in rawSections) {
        if (item is Map) {
          final slug = (item['slug'] ?? '').toString().trim();
          final label = (item['labelAr'] ?? item['nameAr'] ?? slug)
              .toString()
              .trim();
          if (slug.isNotEmpty && slug != 'all') {
            sections.add(SellerSectionChip(slug: slug, labelAr: label));
          }
        } else if (item is String && item.trim().isNotEmpty && item != 'all') {
          sections.add(
            SellerSectionChip(
              slug: item.trim(),
              labelAr: _labelForSectionSlug(item.trim()),
            ),
          );
        }
      }
    }
    if (sections.length == 1) {
      sections.addAll(const [
        SellerSectionChip(slug: 'real-estate', labelAr: 'عقارات'),
        SellerSectionChip(slug: 'home-appliances', labelAr: 'أجهزة وديكور'),
        SellerSectionChip(slug: 'cars', labelAr: 'سيارات'),
      ]);
    }

    final createdAt = DateTime.tryParse(json['createdAt']?.toString() ?? '');
    final memberSince = createdAt != null
        ? 'عضو منذ ${createdAt.year}'
        : 'عضو معتمد في Deal One';

    return SellerProfile(
      id: (json['id'] ?? '').toString(),
      ownerUserId: (json['ownerId'] ?? owner['id'])?.toString(),
      name:
          (json['displayName'] ??
                  json['businessName'] ??
                  json['name'] ??
                  owner['fullName'] ??
                  'متجر معتمد')
              .toString()
              .trim(),
      avatarUrl:
          json['logoUrl']?.toString() ??
          json['avatarUrl']?.toString() ??
          owner['avatarUrl']?.toString(),
      coverUrl: json['coverUrl']?.toString() ?? json['bannerUrl']?.toString(),
      isVerified:
          json['isVerified'] == true ||
          json['verificationStatus']?.toString().toUpperCase() == 'APPROVED',
      accountTypeLabel:
          (json['accountTypeLabel'] ??
                  (json['accountType'] == 'COMPANY' ? 'شركة معتمدة' : 'بائع معتمد'))
              .toString(),
      locationText:
          (json['locationText'] ?? json['cityName'] ?? 'القاهرة، مصر')
              .toString()
              .trim(),
      isOnline: json['isOnline'] != false,
      responseTimeText:
          (json['responseTimeText'] ?? 'يرد خلال 15 دقيقة').toString(),
      rating: _parseDouble(json['rating'] ?? stats['rating'], fallback: 4.9),
      reviewsCount: _parseInt(json['reviewsCount'] ?? stats['reviewsCount']),
      activeListingsCount: _parseInt(
        json['activeListingsCount'] ?? stats['activeListingsCount'],
      ),
      followersCount: _parseInt(
        json['followersCount'] ?? stats['followersCount'],
      ),
      isFollowing: json['isFollowing'] == true,
      bio: (json['bio'] ?? json['description'] ?? '').toString().trim(),
      workingHours:
          (json['workingHours'] ?? 'السبت – الخميس • 9:00 ص – 9:00 م')
              .toString(),
      phone: json['phone']?.toString() ?? owner['phone']?.toString(),
      latitude: _parseDoubleNullable(json['latitude']),
      longitude: _parseDoubleNullable(json['longitude']),
      activeSections: sections,
      memberSinceLabel: memberSince,
    );
  }

  static ListingCardViewData listingToCardViewData(Map<String, dynamic> json) {
    final category = json['category'] is Map
        ? Map<String, dynamic>.from(json['category'] as Map)
        : const <String, dynamic>{};
    final media = json['media'] is List ? json['media'] as List : null;
    String imageUrl =
        json['thumbnailUrl']?.toString() ?? json['coverImageUrl']?.toString() ?? '';
    if (imageUrl.isEmpty && media != null && media.isNotEmpty && media.first is Map) {
      final first = Map<String, dynamic>.from(media.first as Map);
      imageUrl = first['publicUrl']?.toString() ?? first['url']?.toString() ?? '';
    }

    final slug =
        (json['categorySlug'] ?? category['slug'] ?? 'real-estate').toString();
    final price = _parseDouble(json['price'], fallback: 0);
    final formattedPrice =
        '${NumberFormat('#,##0', 'en_US').format(price.round())} ج.م';

    final isRetail =
        slug.contains('appliance') ||
        slug.contains('fashion') ||
        slug.contains('material');
    final isCar = slug.contains('car') || slug.contains('auto');

    return ListingCardViewData(
      id: (json['id'] ?? '').toString(),
      sectionType: slug,
      title: (json['title'] ?? 'إعلان').toString().trim(),
      imageUrl: imageUrl,
      badgeLabel: isRetail ? 'جديد' : 'موثق',
      badgeVariant: isRetail
          ? ListingBadgeVariant.success
          : ListingBadgeVariant.info,
      providerOrBrandName:
          (category['nameAr'] ?? _labelForSectionSlug(slug)).toString(),
      isVerified: true,
      rating: _parseDouble(json['rating'], fallback: 4.9),
      microSpecs: (json['microSpecs'] ?? json['locationText'] ?? '').toString(),
      formattedPrice: formattedPrice,
      actionType: isRetail
          ? ListingCardActionType.addToCart
          : (isCar ? ListingCardActionType.call : ListingCardActionType.chat),
      isFavorite: json['isFavorite'] == true,
    );
  }

  static SellerReview reviewFromJson(Map<String, dynamic> json) {
    final reviewer = json['reviewer'] is Map
        ? Map<String, dynamic>.from(json['reviewer'] as Map)
        : const <String, dynamic>{};
    return SellerReview(
      id: (json['id'] ?? '').toString(),
      reviewerName:
          (json['reviewerName'] ?? reviewer['fullName'] ?? 'عميل Deal One')
              .toString(),
      reviewerAvatar:
          json['reviewerAvatar']?.toString() ??
          reviewer['avatarUrl']?.toString(),
      rating: _parseDouble(json['rating'], fallback: 5.0),
      comment: (json['comment'] ?? json['text'] ?? '').toString().trim(),
      createdAtLabel: (json['createdAtLabel'] ?? 'منذ قليل').toString(),
    );
  }

  static String _labelForSectionSlug(String slug) {
    final s = slug.toLowerCase();
    if (s.contains('real-estate') || s.contains('real_estate')) return 'عقارات';
    if (s.contains('appliance')) return 'أجهزة وديكور';
    if (s.contains('car')) return 'سيارات';
    if (s.contains('material')) return 'مواد بناء';
    if (s.contains('fashion')) return 'أزياء';
    if (s.contains('service')) return 'خدمات';
    return slug;
  }

  static double _parseDouble(dynamic v, {double fallback = 0}) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? fallback;
  }

  static double? _parseDoubleNullable(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  static int _parseInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }
}
