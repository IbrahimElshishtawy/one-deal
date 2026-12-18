import 'package:flutter/foundation.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';

/// Immutable scope defining whether Favorites, Orders, or Conversations operate
/// globally across all Deal One sections (`categorySlug == null`) or strictly
/// within a single marketplace category (e.g. `real-estate`, `cars`, `services`).
@immutable
class CategoryScope {
  final String? categorySlug;

  const CategoryScope._(this.categorySlug);

  static const CategoryScope global = CategoryScope._(null);
  static const CategoryScope realEstate = CategoryScope._(
    MapCategoryRegistry.realEstateSlug,
  );
  static const CategoryScope cars = CategoryScope._(
    MapCategoryRegistry.carsSlug,
  );
  static const CategoryScope services = CategoryScope._(
    MapCategoryRegistry.servicesSlug,
  );
  static const CategoryScope buildingMaterials = CategoryScope._(
    MapCategoryRegistry.buildingMaterialsSlug,
  );
  static const CategoryScope homeAppliances = CategoryScope._(
    MapCategoryRegistry.homeAppliancesSlug,
  );
  static const CategoryScope fashion = CategoryScope._(
    MapCategoryRegistry.fashionSlug,
  );

  /// Normalizes any raw category or route slug into a canonical [CategoryScope].
  factory CategoryScope.fromSlug(String? rawSlug) {
    final trimmed = rawSlug?.trim().toLowerCase() ?? '';
    if (trimmed.isEmpty ||
        trimmed == 'all' ||
        trimmed == 'global' ||
        trimmed == 'deal_one' ||
        trimmed == 'main_hub') {
      return CategoryScope.global;
    }
    final normalized = MapCategoryRegistry.normalizeSlug(trimmed);
    return CategoryScope._(normalized);
  }

  bool get isGlobal => categorySlug == null;
  bool get isScoped => categorySlug != null;
  bool get isRealEstate => categorySlug == MapCategoryRegistry.realEstateSlug;

  String localizedTitle(bool isArabic) {
    switch (categorySlug) {
      case MapCategoryRegistry.realEstateSlug:
        return isArabic ? 'العقارات والأراضي' : 'Real Estate';
      case MapCategoryRegistry.carsSlug:
        return isArabic ? 'السيارات والصيانة' : 'Cars & Maintenance';
      case MapCategoryRegistry.servicesSlug:
        return isArabic ? 'الخدمات والهندسة' : 'Services & Engineering';
      case MapCategoryRegistry.buildingMaterialsSlug:
        return isArabic ? 'مواد البناء والكهرباء' : 'Building Materials';
      case MapCategoryRegistry.homeAppliancesSlug:
        return isArabic ? 'الأجهزة والديكور' : 'Appliances & Decor';
      case MapCategoryRegistry.fashionSlug:
        return isArabic ? 'الأزياء والإكسسوارات' : 'Fashion & Accessories';
      default:
        return isArabic ? 'كل الأقسام' : 'All Sections';
    }
  }

  /// Resolves a listing/item's category or subcategory slug to its canonical root
  /// marketplace section slug (e.g. `apartments-for-sale` -> `real-estate`).
  static String? resolveRootSlug(String? rawSlug, {String? parentSlug}) {
    final parent = parentSlug?.trim().toLowerCase() ?? '';
    if (parent.isNotEmpty) {
      return MapCategoryRegistry.normalizeSlug(parent);
    }

    final slug = rawSlug?.trim().toLowerCase() ?? '';
    if (slug.isEmpty) return null;

    if (slug == MapCategoryRegistry.realEstateSlug ||
        slug.contains('real-estate') ||
        slug.contains('real_estate') ||
        slug.contains('apartment') ||
        slug.contains('villa') ||
        slug.contains('land') ||
        slug.contains('commercial-unit') ||
        slug.contains('property') ||
        slug.contains('chalet') ||
        slug.contains('duplex') ||
        slug.contains('office') ||
        slug.contains('shop')) {
      return MapCategoryRegistry.realEstateSlug;
    }

    if (slug == MapCategoryRegistry.carsSlug ||
        slug.contains('car') ||
        slug.contains('vehicle') ||
        slug.contains('auto') ||
        slug.contains('motor') ||
        slug.contains('spare-parts')) {
      return MapCategoryRegistry.carsSlug;
    }

    if (slug == MapCategoryRegistry.buildingMaterialsSlug ||
        slug.contains('building') ||
        slug.contains('construction') ||
        slug.contains('steel') ||
        slug.contains('cement') ||
        slug.contains('electrical') ||
        slug.contains('paint') ||
        slug.contains('plumbing-supplies')) {
      return MapCategoryRegistry.buildingMaterialsSlug;
    }

    if (slug == MapCategoryRegistry.servicesSlug ||
        slug.contains('service') ||
        slug.contains('maintenance') ||
        slug.contains('finishing') ||
        slug.contains('engineering') ||
        slug.contains('moving')) {
      return MapCategoryRegistry.servicesSlug;
    }

    if (slug == MapCategoryRegistry.homeAppliancesSlug ||
        slug.contains('appliance') ||
        slug.contains('furniture') ||
        slug.contains('decor') ||
        slug.contains('lighting')) {
      return MapCategoryRegistry.homeAppliancesSlug;
    }

    if (slug == MapCategoryRegistry.fashionSlug ||
        slug.contains('fashion') ||
        slug.contains('watch') ||
        slug.contains('cloth') ||
        slug.contains('accessor')) {
      return MapCategoryRegistry.fashionSlug;
    }

    return MapCategoryRegistry.normalizeSlug(slug);
  }

  /// Returns true if an item with [rawSlug] (and optional [parentSlug]) belongs
  /// to this [CategoryScope]. Global scope matches all items.
  bool matchesCategorySlug(String? rawSlug, {String? parentSlug}) {
    if (isGlobal) return true;
    final resolved = resolveRootSlug(rawSlug, parentSlug: parentSlug);
    if (resolved == null) return false;
    return resolved == categorySlug;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CategoryScope &&
          runtimeType == other.runtimeType &&
          categorySlug == other.categorySlug;

  @override
  int get hashCode => categorySlug.hashCode;

  @override
  String toString() => 'CategoryScope(${categorySlug ?? 'global'})';
}
