import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:market_space/core/design_system/loading/loading.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/app/app_localization.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/home/providers/recently_viewed_provider.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/security/auth_action_guard.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/features/activity_hub/application/providers/cart_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/bookings/booking_request_sheet.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/cart/cart_variant_picker_sheet.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/rfq/rfq_create_sheet.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_action_button.dart';
import 'package:market_space/features/comparison/domain/models/comparison_models.dart';
import 'package:market_space/features/comparison/presentation/widgets/compare_toggle_button.dart';
import 'package:market_space/features/favorites/presentation/widgets/favorite_heart_button.dart';
import 'package:market_space/features/appliances_decor/discovery/presentation/widgets/similar_appliances_section.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';
import 'package:market_space/features/listings/presentation/providers/listings_providers.dart';
import 'package:market_space/features/listings/presentation/widgets/deal_one_listing_card.dart';
import 'package:market_space/features/listings/presentation/widgets/listing_location_map_preview.dart';
import 'package:market_space/features/moderation/data/dto/report_dto.dart';
import 'package:market_space/features/moderation/data/repositories/reports_repository_impl.dart';
import 'package:market_space/features/purchase_requests/presentation/widgets/purchase_request_sheet.dart';
import 'package:market_space/features/real_estate/presentation/pages/real_estate_details_page.dart';

class ListingDetailScreen extends ConsumerWidget {
  final String listingId;

  const ListingDetailScreen({super.key, required this.listingId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(listingDetailsFamily(listingId));

    return detailAsync.when(
      data: (item) {
        final localeCode = Directionality.of(context) == TextDirection.rtl
            ? 'ar'
            : 'en';
        // Persist in both hybrid cache and recentlyViewedProvider post-frame
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref
              .read(hybridCacheManagerProvider)
              .recordViewedListing(
                id: item.id,
                title: item.title,
                price: item.price,
                currency: item.currency,
                imageUrl: item.primaryImageUrl,
                categorySlug: item.categorySlug,
              );
          ref
              .read(recentlyViewedProvider.notifier)
              .recordView(
                item,
                sectionSlug: item.categorySlug,
                localeCode: localeCode,
              );
        });
        if (MarketplaceSectorCategory.fromCategorySlug(item.categorySlug) ==
            MarketplaceSectorCategory.realEstate) {
          return RealEstateDetailsPage(listingId: item.id, preloadedItem: item);
        }
        return _DetailView(item: item);
      },
      loading: () => const Scaffold(
        body: SafeArea(child: ProductDetailSkeleton()),
      ),
      error: (err, _) {
        final isArabic = Directionality.of(context) == TextDirection.rtl;
        final presented = ErrorPresenter.present(err, isArabic: isArabic);
        return Scaffold(
          appBar: AppBar(
            title: Text(isArabic ? 'تفاصيل الإعلان' : 'Listing Details'),
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    presented.kind == FeatureErrorKind.offline
                        ? Icons.wifi_off_rounded
                        : Icons.error_outline,
                    size: 48,
                    color: AppColors.errorOf(context),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    presented.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    presented.message,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textMutedOf(context)),
                  ),
                  if (presented.canRetry) ...[
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: () =>
                          ref.invalidate(listingDetailsFamily(listingId)),
                      child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DetailView extends ConsumerStatefulWidget {
  final ListingItem item;

  const _DetailView({required this.item});

  @override
  ConsumerState<_DetailView> createState() => _DetailViewState();
}

class _DetailViewState extends ConsumerState<_DetailView> {
  int _currentImageIndex = 0;

  ({String label, IconData icon}) _specMeta(String key, bool isArabic) {
    final k = key.toLowerCase();
    return switch (k) {
      'rooms' => (
        label: isArabic ? 'الغرف' : 'Rooms',
        icon: Icons.bed_outlined,
      ),
      'baths' => (
        label: isArabic ? 'الحمامات' : 'Bathrooms',
        icon: Icons.bathtub_outlined,
      ),
      'area_sqm' => (
        label: isArabic ? 'المساحة (م²)' : 'Area (sqm)',
        icon: Icons.square_foot_rounded,
      ),
      'land_area_sqm' => (
        label: isArabic ? 'مساحة الأرض (م²)' : 'Land Area (sqm)',
        icon: Icons.landscape_outlined,
      ),
      'floor' => (
        label: isArabic ? 'الدور' : 'Floor',
        icon: Icons.stairs_outlined,
      ),
      'finishing' => (
        label: isArabic ? 'التشطيب' : 'Finishing',
        icon: Icons.format_paint_outlined,
      ),
      'furnished' => (
        label: isArabic ? 'مفروش' : 'Furnished',
        icon: Icons.chair_outlined,
      ),
      'rental_period' => (
        label: isArabic ? 'مدة الإيجار' : 'Rental Period',
        icon: Icons.calendar_month_outlined,
      ),
      'has_pool' => (
        label: isArabic ? 'حمام سباحة' : 'Swimming Pool',
        icon: Icons.pool_rounded,
      ),
      'unit_type' => (
        label: isArabic ? 'نوع الوحدة' : 'Unit Type',
        icon: Icons.business_outlined,
      ),
      'land_type' => (
        label: isArabic ? 'نوع الأرض' : 'Land Type',
        icon: Icons.terrain_outlined,
      ),
      'brand' || 'make' => (
        label: isArabic ? 'الماركة' : 'Brand',
        icon: Icons.branding_watermark_outlined,
      ),
      'model' => (
        label: isArabic ? 'الموديل' : 'Model',
        icon: Icons.directions_car_outlined,
      ),
      'year' => (
        label: isArabic ? 'سنة الصنع' : 'Year',
        icon: Icons.date_range_outlined,
      ),
      'mileage' || 'kilometers' => (
        label: isArabic ? 'الكيلومترات' : 'Mileage',
        icon: Icons.speed_rounded,
      ),
      'transmission' => (
        label: isArabic ? 'ناقل الحركة' : 'Transmission',
        icon: Icons.settings_outlined,
      ),
      'fuel_type' => (
        label: isArabic ? 'الوقود' : 'Fuel Type',
        icon: Icons.local_gas_station_outlined,
      ),
      'condition' => (
        label: isArabic ? 'الحالة' : 'Condition',
        icon: Icons.verified_outlined,
      ),
      'warranty' => (
        label: isArabic ? 'الضمان' : 'Warranty',
        icon: Icons.shield_outlined,
      ),
      'size' => (
        label: isArabic ? 'المقاس' : 'Size',
        icon: Icons.straighten_rounded,
      ),
      'color' => (
        label: isArabic ? 'اللون' : 'Color',
        icon: Icons.palette_outlined,
      ),
      'material' => (
        label: isArabic ? 'الخامة' : 'Material',
        icon: Icons.texture_rounded,
      ),
      'service_type' => (
        label: isArabic ? 'نوع الخدمة' : 'Service Type',
        icon: Icons.handyman_outlined,
      ),
      _ => (label: key.replaceAll('_', ' '), icon: Icons.info_outline_rounded),
    };
  }

  String _formatSpecValue(dynamic val, bool isArabic) {
    if (val is bool) {
      return val ? (isArabic ? 'نعم' : 'Yes') : (isArabic ? 'لا' : 'No');
    }
    return val.toString();
  }

  String _sellerTypeLabel(String type, bool isArabic) {
    return switch (type.toLowerCase()) {
      'company' => isArabic ? 'شركة معتمدة' : 'Company',
      'store' => isArabic ? 'متجر' : 'Store',
      'factory' => isArabic ? 'مصنع' : 'Factory',
      'office' => isArabic ? 'مكتب هندسي / عقاري' : 'Office',
      _ => isArabic ? 'حساب أفراد' : 'Individual',
    };
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final revealState = ref.watch(contactRevealProvider(item.id));
    final categoryLabel = isArabic
        ? (item.categoryNameAr.isNotEmpty
              ? item.categoryNameAr
              : item.categoryNameEn)
        : (item.categoryNameEn.isNotEmpty
              ? item.categoryNameEn
              : item.categoryNameAr);

    return Scaffold(
      appBar: AppBar(
        title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Center(
              child: CompareToggleButton(
                candidate: ComparisonCandidate.fromListingItem(item),
                size: 36,
                iconSize: 19,
                showBorder: false,
                backgroundColor: Colors.transparent,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Center(
              child: FavoriteHeartButton(
                listingId: item.id,
                listing: item,
                size: 36,
                iconSize: 21,
                showBorder: false,
                backgroundColor: Colors.transparent,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.flag_outlined),
            tooltip: isArabic ? 'إبلاغ عن الإعلان' : 'Report listing',
            onPressed: () => _showReportDialog(context, ref, item.id),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Images Gallery with counter & dots
            if (item.media.isNotEmpty)
              SizedBox(
                height: 290,
                child: Stack(
                  children: [
                    PageView.builder(
                      itemCount: item.media.length,
                      onPageChanged: (idx) =>
                          setState(() => _currentImageIndex = idx),
                      itemBuilder: (context, index) {
                        final media = item.media[index];
                        return AppNetworkImage(
                          imageUrl: media.publicUrl,
                          variantSize: ImageVariantSize.largeDetails,
                          fit: BoxFit.cover,
                          enableRetry: true,
                          fallbackIcon: Icons.photo_outlined,
                        );
                      },
                    ),
                    PositionedDirectional(
                      bottom: 12,
                      end: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          '${_currentImageIndex + 1} / ${item.media.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    if (item.isFeatured)
                      PositionedDirectional(
                        top: 12,
                        start: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: DealOneDesignColors.priceAmber,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            isArabic ? 'إعلان مميز' : 'Featured',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              )
            else
              Container(
                height: 200,
                color: AppColors.surfaceSecondaryOf(context),
                child: Center(
                  child: Icon(
                    Icons.photo_outlined,
                    size: 60,
                    color: AppColors.textMutedOf(context),
                  ),
                ),
              ),

            // Main Product Info
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (categoryLabel.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: DealOneDesignColors.navy,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            categoryLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSecondaryOf(context),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          item.condition.toUpperCase() == 'NEW'
                              ? (isArabic ? 'جديد' : 'New')
                              : (isArabic
                                    ? 'مستعمل / متاح'
                                    : 'Used / Available'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    formatEgpPrice(item.price, isArabic: isArabic),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: DealOneDesignColors.priceAmber,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_rounded,
                        size: 16,
                        color: AppColors.textMutedOf(context),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          item.localizedLocation(isArabic ? 'ar' : 'en'),
                          style: TextStyle(
                            color: AppColors.textMutedOf(context),
                          ),
                        ),
                      ),
                      Icon(
                        Icons.visibility_outlined,
                        size: 16,
                        color: AppColors.textMutedOf(context),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${item.viewsCount}',
                        style: TextStyle(color: AppColors.textMutedOf(context)),
                      ),
                    ],
                  ),
                  const Divider(height: 28),

                  // Dynamic Category-Specific Specifications
                  if (item.attributes.isNotEmpty) ...[
                    Text(
                      isArabic ? 'المواصفات والخصائص' : 'Specifications',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: item.attributes.entries
                          .where(
                            (e) =>
                                e.value != null &&
                                e.value.toString().isNotEmpty,
                          )
                          .map((entry) {
                            final meta = _specMeta(entry.key, isArabic);
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceSecondaryOf(context),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.borderOf(context),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    meta.icon,
                                    size: 16,
                                    color: DealOneDesignColors.navy,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      '${meta.label}: ${_formatSpecValue(entry.value, isArabic)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          })
                          .toList(),
                    ),
                    const Divider(height: 28),
                  ],

                  // Description
                  Text(
                    isArabic ? 'الوصف' : 'Description',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.description,
                    style: const TextStyle(fontSize: 14.5, height: 1.6),
                  ),
                  const Divider(height: 28),

                  // Geographic Location Map Preview
                  ListingLocationMapPreview(
                    item: item,
                    onOpenMap: () =>
                        context.push(RouteNames.realEstateMap, extra: item),
                  ),
                  const Divider(height: 28),

                  // Seller Information Card
                  Text(
                    isArabic ? 'معلومات البائع' : 'Seller Information',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSecondaryOf(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.borderOf(context)),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: DealOneDesignColors.navy,
                          child: Text(
                            item.sellerName.isNotEmpty
                                ? item.sellerName.characters.first
                                : 'S',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      item.sellerName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                  if (item.isVerified) ...[
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.verified_rounded,
                                      size: 16,
                                      color: Color(0xFF2563EB),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _sellerTypeLabel(item.sellerType, isArabic),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textMutedOf(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Builder(
                    builder: (context) {
                      final cat = (item.categorySlug).toLowerCase();
                      final isDirectCommerce = cat.contains('appliance') ||
                          cat.contains('decor') ||
                          cat.contains('furniture') ||
                          cat.contains('kitchen') ||
                          cat.contains('home') ||
                          cat.contains('electronics') ||
                          cat.contains('lighting');
                      final isServiceListing =
                          item.listingKind.toLowerCase() == 'service' ||
                          cat.contains('service') ||
                          cat.contains('engineer') ||
                          cat.contains('maintenance') ||
                          cat.contains('moving') ||
                          cat.contains('plumbing') ||
                          cat.contains('carpentry') ||
                          cat.contains('finishing');
                      final effectiveDirectCommerce =
                          isDirectCommerce && !isServiceListing;
                      return SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: Icon(
                            effectiveDirectCommerce
                                ? Icons.add_shopping_cart_rounded
                                : isServiceListing
                                    ? Icons.calendar_month_rounded
                                    : Icons.shopping_bag_outlined,
                          ),
                          label: Text(
                            effectiveDirectCommerce
                                ? (isArabic ? 'أضف إلى السلة' : 'Add to Cart')
                                : isServiceListing
                                    ? (isArabic ? 'حجز الخدمة' : 'Book Service')
                                    : (isArabic
                                        ? 'إرسال طلب شراء'
                                        : 'Send Purchase Request'),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          onPressed: () async {
                            if (!AuthActionGuard.requireAuth(context, ref)) {
                              return;
                            }
                            if (effectiveDirectCommerce) {
                              try {
                                await ref.read(apiClientProvider).post(
                                  '/cart/items',
                                  data: {'listingId': item.id, 'quantity': 1},
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isArabic
                                            ? 'تمت إضافة المنتج إلى السلة'
                                            : 'Added to cart',
                                      ),
                                    ),
                                  );
                                }
                              } catch (_) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isArabic
                                            ? 'تعذر إضافة المنتج إلى السلة'
                                            : 'Failed to add to cart',
                                      ),
                                    ),
                                  );
                                }
                              }
                            } else if (isServiceListing) {
                              await _openServiceBookingSheet(
                                context,
                                ref,
                                item,
                                isArabic,
                              );
                            } else {
                              PurchaseRequestSheet.show(context, listing: item);
                            }
                          },
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  _buildSectorActivityActions(context, ref, item),
                ],
              ),
            ),
            SimilarAppliancesSection(productId: item.id),
            const SizedBox(height: 24),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceOf(context),
            border: Border(top: BorderSide(color: AppColors.borderOf(context))),
          ),
          child: Builder(
            builder: (context) {
              final currentUserId = ref.watch(sessionProvider).userId;
              final isOwner = currentUserId != null &&
                  item.ownerUserId != null &&
                  currentUserId == item.ownerUserId;
              if (isOwner) {
                return Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () =>
                            context.push('/seller-center/listings/${item.id}/edit'),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(isArabic ? 'تعديل الإعلان' : 'Edit Listing'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.push('/seller-center'),
                        icon: const Icon(Icons.dashboard_outlined, size: 18),
                        label: Text(isArabic ? 'إدارة الإعلان' : 'Manage'),
                      ),
                    ),
                  ],
                );
              }
              return revealState.when(
            data: (contactResult) {
              if (contactResult != null) {
                return Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.successOf(context),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.phone),
                        label: Text(
                          contactResult.phone,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: () async {
                          final uri = Uri(scheme: 'tel', path: contactResult.phone);
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(uri);
                          } else if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isArabic
                                      ? 'تعذر فتح تطبيق الاتصال للرقم ${contactResult.phone}'
                                      : 'Unable to open dialer for ${contactResult.phone}',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: isArabic ? 'محادثة داخل التطبيق' : 'In-App Chat',
                      style: IconButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      ),
                      icon: const Icon(Icons.chat_bubble_rounded),
                      onPressed: () {
                        if (!AuthActionGuard.requireAuth(context, ref)) return;
                        context.push('/conversations?listingId=${item.id}');
                      },
                    ),
                  ],
                );
              }

              return ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: DealOneDesignColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.phone_in_talk_rounded),
                label: Text(
                  isArabic
                      ? 'إظهار رقم الهاتف والتواصل'
                      : 'Reveal Phone & Contact Seller',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onPressed: () {
                  if (!AuthActionGuard.requireAuth(context, ref)) return;
                  ref
                      .read(contactRevealProvider(item.id).notifier)
                      .reveal(item.id);
                },
              );
            },
            loading: () => const Center(
              heightFactor: 1.5,
              child: CircularProgressIndicator.adaptive(),
            ),
            error: (err, _) {
              final raw = err.toString().toLowerCase();
              String message;
              if (raw.contains('own_listing_contact') ||
                  raw.contains('own listing')) {
                message = isArabic
                    ? 'لا يمكنك عرض رقم التواصل لإعلانك الخاص.'
                    : 'Cannot reveal contact info for your own listing.';
              } else if (raw.contains('seller_phone_unavailable') ||
                  raw.contains('phone number is not registered')) {
                message = isArabic
                    ? 'رقم التواصل غير مسجل لهذا البائع.'
                    : 'Seller phone number is not registered.';
              } else if (raw.contains('listing_not_available') ||
                  raw.contains('not published')) {
                message = isArabic
                    ? 'المنتج غير منشور أو غير متاح حالياً.'
                    : 'Product is not published or currently unavailable.';
              } else if (raw.contains('listing_not_found') ||
                  raw.contains('not found')) {
                message = isArabic
                    ? 'المنتج غير موجود.'
                    : 'Product not found.';
              } else if (raw.contains('daily_quota_exceeded') ||
                  raw.contains('quota')) {
                message = isArabic
                    ? 'تجاوزت الحد اليومي المسموح لعرض أرقام التواصل.'
                    : 'Daily contact reveal limit reached.';
              } else if (raw.contains('429') ||
                  raw.contains('too many')) {
                message = isArabic
                    ? 'تجاوزت الحد المسموح للطلبات، يرجى المحاولة لاحقاً.'
                    : 'Too many requests. Please try again later.';
              } else if (raw.contains('401') ||
                  raw.contains('unauthorized')) {
                message = isArabic
                    ? 'يلزم تسجيل الدخول لعرض رقم التواصل.'
                    : 'Please sign in to view the seller phone number.';
              } else if (raw.contains('403') ||
                  raw.contains('forbidden')) {
                message = isArabic
                    ? 'لا تملك صلاحية تنفيذ هذه العملية.'
                    : 'You do not have permission to perform this action.';
              } else {
                message = ErrorPresenter.present(err, isArabic: isArabic).message;
              }
              return Row(
                children: [
                  Expanded(
                    child: Text(
                      message,
                      style: TextStyle(
                        color: AppColors.errorOf(context),
                        fontSize: 12,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => ref
                        .read(contactRevealProvider(item.id).notifier)
                        .reveal(item.id),
                    child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                  ),
                ],
              );
            },
          );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _openServiceBookingSheet(
    BuildContext context,
    WidgetRef ref,
    ListingItem item,
    bool isArabic,
  ) async {
    final addressCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    var appointmentType = 'SITE_INSPECTION';
    var selectedDate = DateTime.now().add(const Duration(days: 1));
    var selectedTime = const TimeOfDay(hour: 10, minute: 0);
    var submitting = false;
    String? errorMsg;

    final booked = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final scheduledAt = DateTime(
            selectedDate.year,
            selectedDate.month,
            selectedDate.day,
            selectedTime.hour,
            selectedTime.minute,
          );
          return Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.viewInsetsOf(ctx).bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isArabic ? 'حجز الخدمة' : 'Book Service',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(ctx).hintColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: appointmentType,
                    decoration: InputDecoration(
                      labelText: isArabic ? 'نوع الحجز' : 'Booking Type',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'SITE_INSPECTION',
                        child: Text(isArabic ? 'معاينة / تنفيذ بالموقع' : 'Site Inspection / Service'),
                      ),
                      DropdownMenuItem(
                        value: 'CONSULTATION',
                        child: Text(isArabic ? 'استشارة هندسية' : 'Consultation'),
                      ),
                      DropdownMenuItem(
                        value: 'SUPERVISION_VISIT',
                        child: Text(isArabic ? 'زيارة إشراف' : 'Supervision Visit'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setSheetState(() => appointmentType = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: selectedDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(
                                const Duration(days: 90),
                              ),
                            );
                            if (picked != null) {
                              setSheetState(() => selectedDate = picked);
                            }
                          },
                          icon: const Icon(Icons.calendar_today_rounded, size: 16),
                          label: Text(
                            '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: selectedTime,
                            );
                            if (picked != null) {
                              setSheetState(() => selectedTime = picked);
                            }
                          },
                          icon: const Icon(Icons.access_time_rounded, size: 16),
                          label: Text(selectedTime.format(ctx)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: addressCtrl,
                    decoration: InputDecoration(
                      labelText: isArabic ? 'عنوان الموقع' : 'Service Address',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: isArabic
                          ? 'ملاحظات إضافية (اختياري)'
                          : 'Notes (Optional)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  if (errorMsg != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      errorMsg!,
                      style: const TextStyle(
                        color: Color(0xFFEF4444),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: submitting
                          ? null
                          : () async {
                              if (addressCtrl.text.trim().isEmpty) {
                                setSheetState(
                                  () => errorMsg = isArabic
                                      ? 'يرجى إدخال عنوان الموقع'
                                      : 'Please enter the service address',
                                );
                                return;
                              }
                              setSheetState(() {
                                submitting = true;
                                errorMsg = null;
                              });
                              try {
                                await ref.read(apiClientProvider).post(
                                  '/engineering-services/appointments',
                                  data: {
                                    'providerAccountId': item.accountId,
                                    'listingId': item.id,
                                    'appointmentType': appointmentType,
                                    'address': addressCtrl.text.trim(),
                                    'scheduledAt':
                                        scheduledAt.toUtc().toIso8601String(),
                                    if (notesCtrl.text.trim().isNotEmpty)
                                      'notes': notesCtrl.text.trim(),
                                  },
                                );
                                if (ctx.mounted) Navigator.of(ctx).pop(true);
                              } catch (e) {
                                setSheetState(() {
                                  submitting = false;
                                  errorMsg = e.toString().contains('409')
                                      ? (isArabic
                                          ? 'هذا الموعد محجوز بالفعل، اختر وقتاً آخر'
                                          : 'This slot is already booked; pick another time')
                                      : (isArabic
                                          ? 'تعذر إرسال طلب الحجز، حاول مرة أخرى'
                                          : 'Failed to submit booking');
                                });
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        submitting
                            ? (isArabic ? 'جاري الحجز...' : 'Booking...')
                            : (isArabic ? 'تأكيد حجز الخدمة' : 'Confirm Booking'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (booked == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم إرسال طلب حجز الخدمة بنجاح'
                : 'Service booking submitted successfully',
          ),
        ),
      );
      context.push(RouteNames.engineeringAppointments);
    }
  }

  Widget _buildSectorActivityActions(
    BuildContext context,
    WidgetRef ref,
    ListingItem item,
  ) {
    final l10n = AppLocalization.of(context);
    final sector = MarketplaceSectorCategory.fromCategorySlug(
      item.categorySlug,
    );

    switch (sector) {
      case MarketplaceSectorCategory.realEstate:
        return SizedBox(
          width: double.infinity,
          child: ActivityActionButton(
            label: l10n.actionRequestViewing,
            icon: Icons.event_available_outlined,
            isOutlined: true,
            onPressed: () {
              if (!AuthActionGuard.requireAuth(context, ref)) return;
              BookingRequestSheet.show(
                context,
                listingId: item.id,
                title: item.title,
                providerName: item.sellerName,
                category: BookingCategory.realEstate,
                defaultType: BookingType.propertyViewing,
              );
            },
          ),
        );
      case MarketplaceSectorCategory.carsMaintenance:
        return SizedBox(
          width: double.infinity,
          child: ActivityActionButton(
            label: l10n.actionBookInspection,
            icon: Icons.car_repair_outlined,
            isOutlined: true,
            onPressed: () {
              if (!AuthActionGuard.requireAuth(context, ref)) return;
              BookingRequestSheet.show(
                context,
                listingId: item.id,
                title: item.title,
                providerName: item.sellerName,
                category: BookingCategory.carsMaintenance,
                defaultType: BookingType.vehicleInspection,
              );
            },
          ),
        );
      case MarketplaceSectorCategory.servicesEngineering:
        return SizedBox(
          width: double.infinity,
          child: ActivityActionButton(
            label: l10n.actionBookService,
            icon: Icons.handyman_outlined,
            isOutlined: true,
            onPressed: () {
              if (!AuthActionGuard.requireAuth(context, ref)) return;
              BookingRequestSheet.show(
                context,
                listingId: item.id,
                title: item.title,
                providerName: item.sellerName,
                category: BookingCategory.servicesEngineering,
                defaultType: BookingType.engineering,
              );
            },
          ),
        );
      case MarketplaceSectorCategory.buildingMaterials:
        return Row(
          children: [
            Expanded(
              child: ActivityActionButton(
                label: l10n.cartAddToCartAction,
                icon: Icons.add_shopping_cart_rounded,
                isOutlined: true,
                onPressed: () async {
                  if (!AuthActionGuard.requireAuth(context, ref)) return;
                  final added = await ref
                      .read(cartProvider.notifier)
                      .addListingToCart(item);
                  if (added && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.cartAddedSuccess),
                        action: SnackBarAction(
                          label: l10n.activityTabCart,
                          onPressed: () => context.go(
                            RouteNames.activityHubFor(tab: 'cart'),
                          ),
                        ),
                      ),
                    );
                  }
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ActivityActionButton(
                label: l10n.actionRequestQuotation,
                icon: Icons.request_quote_outlined,
                isOutlined: true,
                onPressed: () {
                  if (!AuthActionGuard.requireAuth(context, ref)) return;
                  RfqCreateSheet.show(context, initialMaterials: item.title);
                },
              ),
            ),
          ],
        );
      case MarketplaceSectorCategory.homeAppliances:
        return SizedBox(
          width: double.infinity,
          child: ActivityActionButton(
            label: l10n.cartAddToCartAction,
            icon: Icons.shopping_basket_outlined,
            isOutlined: true,
            onPressed: () async {
              if (!AuthActionGuard.requireAuth(context, ref)) return;
              final added = await ref
                  .read(cartProvider.notifier)
                  .addListingToCart(item);
              if (added && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l10n.cartAddedSuccess),
                    action: SnackBarAction(
                      label: l10n.activityTabCart,
                      onPressed: () =>
                          context.go(RouteNames.activityHubFor(tab: 'cart')),
                    ),
                  ),
                );
              }
            },
          ),
        );
      case MarketplaceSectorCategory.fashionAccessories:
        return SizedBox(
          width: double.infinity,
          child: ActivityActionButton(
            label: l10n.cartAddToCartAction,
            icon: Icons.shopping_bag_outlined,
            isOutlined: true,
            onPressed: () async {
              if (!AuthActionGuard.requireAuth(context, ref)) return;
              final added = await CartVariantPickerSheet.show(
                context,
                listing: item,
                requireSizeAndColor: true,
              );
              if (added == true && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l10n.cartAddedSuccess),
                    action: SnackBarAction(
                      label: l10n.activityTabCart,
                      onPressed: () =>
                          context.go(RouteNames.activityHubFor(tab: 'cart')),
                    ),
                  ),
                );
              }
            },
          ),
        );
      case MarketplaceSectorCategory.all:
        return const SizedBox.shrink();
    }
  }

  void _showReportDialog(
    BuildContext context,
    WidgetRef ref,
    String listingId,
  ) {
    if (!AuthActionGuard.requireAuth(context, ref)) return;
    String selectedReason = 'scam';
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('إبلاغ عن هذا الإعلان'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButton<String>(
                      value: selectedReason,
                      isExpanded: true,
                      dropdownColor: AppColors.surfaceOf(context),
                      items: const [
                        DropdownMenuItem(
                          value: 'scam',
                          child: Text('احتيال أو إعلان مضلل'),
                        ),
                        DropdownMenuItem(
                          value: 'inappropriate',
                          child: Text('محتوى غير لائق'),
                        ),
                        DropdownMenuItem(
                          value: 'false_info',
                          child: Text('معلومات غير صحيحة'),
                        ),
                        DropdownMenuItem(
                          value: 'duplicate',
                          child: Text('إعلان مكرر'),
                        ),
                        DropdownMenuItem(
                          value: 'prohibited',
                          child: Text('سلعة محظورة'),
                        ),
                        DropdownMenuItem(
                          value: 'other',
                          child: Text('أسباب أخرى'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => selectedReason = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'ملاحظات إضافية (اختياري)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('إلغاء'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final apiClient = ref.read(apiClientProvider);
                    final repo = ReportsRepositoryImpl(apiClient: apiClient);
                    await repo.fileReport(
                      CreateReportDto(
                        listingId: listingId,
                        reason: selectedReason,
                        notes: notesController.text.trim().isNotEmpty
                            ? notesController.text.trim()
                            : null,
                      ),
                    );
                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'تم استلام البلاغ وسيقوم فريق المراجعة بفحصه',
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text('إرسال البلاغ'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
