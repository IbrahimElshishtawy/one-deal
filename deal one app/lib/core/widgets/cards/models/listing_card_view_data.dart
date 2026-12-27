import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart' hide TextDirection;

/// Visual variant for the top-start dark-glass status pill on [DealOneListingCard].
enum ListingBadgeVariant {
  /// Green dot & subtle green border (e.g., "جديد" / "New").
  success,

  /// Amber border & warm amber label (e.g., "مستعمل" / "خصم كميات").
  warning,

  /// Blue border & soft blue label (e.g., "موثق" / "Verified").
  info,

  /// Neutral dark-glass pill with subtle grey border.
  neutral,
}

/// Contextual quick-action CTA displayed at the bottom-end of [DealOneListingCard].
enum ListingCardActionType {
  /// Solid amber square with `+` icon (Appliances, Fashion, Retail).
  addToCart,

  /// Solid amber square with `+` icon (Building Materials / B2B RFQ).
  addToRfq,

  /// Soft dark-blue square with chat icon (Real Estate, Services).
  chat,

  /// Soft dark-blue square with phone icon (Cars & Automotive).
  call,
}

/// Lightweight, immutable presentation ViewModel for [DealOneListingCard].
///
/// Follows the Adapter / Dependency Inversion pattern so the shared card widget
/// remains 100% decoupled from feature-specific domain entities.
@immutable
class ListingCardViewData {
  final String id;
  final String sectionType;
  final String title;
  final String imageUrl;
  final String? badgeLabel;
  final ListingBadgeVariant badgeVariant;
  final String providerOrBrandName;
  final bool isVerified;
  final double? rating;
  final String? microSpecs;
  final String formattedPrice;
  final ListingCardActionType actionType;
  final bool isFavorite;

  const ListingCardViewData({
    required this.id,
    required this.sectionType,
    required this.title,
    required this.imageUrl,
    this.badgeLabel,
    this.badgeVariant = ListingBadgeVariant.neutral,
    required this.providerOrBrandName,
    this.isVerified = false,
    this.rating,
    this.microSpecs,
    required this.formattedPrice,
    required this.actionType,
    this.isFavorite = false,
  });

  ListingCardViewData copyWith({
    String? id,
    String? sectionType,
    String? title,
    String? imageUrl,
    String? badgeLabel,
    ListingBadgeVariant? badgeVariant,
    String? providerOrBrandName,
    bool? isVerified,
    double? rating,
    String? microSpecs,
    String? formattedPrice,
    ListingCardActionType? actionType,
    bool? isFavorite,
  }) {
    return ListingCardViewData(
      id: id ?? this.id,
      sectionType: sectionType ?? this.sectionType,
      title: title ?? this.title,
      imageUrl: imageUrl ?? this.imageUrl,
      badgeLabel: badgeLabel ?? this.badgeLabel,
      badgeVariant: badgeVariant ?? this.badgeVariant,
      providerOrBrandName: providerOrBrandName ?? this.providerOrBrandName,
      isVerified: isVerified ?? this.isVerified,
      rating: rating ?? this.rating,
      microSpecs: microSpecs ?? this.microSpecs,
      formattedPrice: formattedPrice ?? this.formattedPrice,
      actionType: actionType ?? this.actionType,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}

/// Shared tabular price formatter for Deal One listing cards.
String formatListingCardPrice(
  double price, {
  String currency = 'EGP',
  String? unitSuffix,
  bool isArabic = true,
}) {
  final formatted = NumberFormat('#,##0', 'en_US').format(price.round());
  final upperCurrency = currency.trim().toUpperCase();
  final currencyLabel = switch (upperCurrency) {
    'EGP' || '' => isArabic ? 'ج.م' : 'EGP',
    'USD' => isArabic ? 'دولار' : 'USD',
    'SAR' => isArabic ? 'ر.س' : 'SAR',
    'AED' => isArabic ? 'د.إ' : 'AED',
    _ => upperCurrency,
  };

  final base = isArabic ? '$formatted $currencyLabel' : '$currencyLabel $formatted';
  final cleanUnit = unitSuffix?.trim();
  if (cleanUnit != null && cleanUnit.isNotEmpty) {
    return '$base / $cleanUnit';
  }
  return base;
}
