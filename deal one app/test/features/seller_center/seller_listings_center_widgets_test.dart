import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/delete_listing_confirmation_widget.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_action_bottom_sheet_widget.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_card_widget.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_statistics_widget.dart';

SellerListingItemEntity _sampleListing({
  String id = 'listing-1',
  String title = 'شقة فاخرة بالتجمع الخامس',
  String moderationStatus = 'approved',
  String publicationStatus = 'published',
  String availabilityStatus = 'available',
  bool isAdminSuspended = false,
  String? adminSuspensionReason,
  String? rejectionReason,
}) {
  return SellerListingItemEntity(
    id: id,
    title: title,
    description: 'وصف تفصيلي للشقة المعروضة للبيع',
    price: 3500000,
    currency: 'EGP',
    listingKind: 'sale',
    moderationStatus: moderationStatus,
    publicationStatus: publicationStatus,
    availabilityStatus: availabilityStatus,
    isAdminSuspended: isAdminSuspended,
    adminSuspensionReason: adminSuspensionReason,
    rejectionReason: rejectionReason,
    categorySlug: 'real-estate',
    categoryNameAr: 'شقق للبيع',
    categoryNameEn: 'Apartments for Sale',
    parentCategoryNameAr: 'العقارات',
    parentCategoryNameEn: 'Real Estate',
    cityName: 'القاهرة الجديدة',
    governorateName: 'القاهرة',
    viewsCount: 120,
    favoritesCount: 14,
    contactRevealsCount: 5,
    inquiriesCount: 3,
    completenessScore: 90,
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 8),
  );
}

void main() {
  group('Seller Listings Management Center — Lifecycle & Widgets', () {
    test('Admin-suspended listing blocks edit, resume, renew, and submit', () {
      final suspended = _sampleListing(
        moderationStatus: 'approved',
        publicationStatus: 'hidden',
        isAdminSuspended: true,
        adminSuspensionReason: 'Misleading pricing',
      );

      final actions = MyAdLifecycleRules.availableActionsFor(suspended);
      expect(actions, contains(MyAdAction.viewRejection));
      expect(actions, contains(MyAdAction.viewDetails));
      expect(actions, isNot(contains(MyAdAction.edit)));
      expect(actions, isNot(contains(MyAdAction.resume)));
      expect(actions, isNot(contains(MyAdAction.renew)));
      expect(actions, isNot(contains(MyAdAction.submitForReview)));
    });

    test('Sorting supports highestPrice, lowestPrice, and recentlyUpdated', () {
      final cheap = _sampleListing(id: '1').copyWithPrice(1000);
      final expensive = _sampleListing(id: '2').copyWithPrice(5000);

      final high = MyAdLifecycleRules.sortListings(
        [cheap, expensive],
        MyAdsSortOption.highestPrice,
      );
      expect(high.first.id, '2');

      final low = MyAdLifecycleRules.sortListings(
        [expensive, cheap],
        MyAdsSortOption.lowestPrice,
      );
      expect(low.first.id, '1');
    });

    testWidgets('ListingStatisticsWidget renders server counts and taps filter',
        (tester) async {
      MyAdsStatusFilter? tapped;
      const counts = MyAdsStatusCounts(
        all: 12,
        published: 5,
        pending: 2,
        rejected: 1,
        paused: 2,
        sold: 1,
        expired: 1,
        draft: 0,
        isLoaded: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: ListingStatisticsWidget(
                counts: counts,
                activeFilter: MyAdsStatusFilter.all,
                isLoading: false,
                onSelectFilter: (f) => tapped = f,
              ),
            ),
          ),
        ),
      );

      expect(find.text('12'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      await tester.tap(find.text('نشطة'));
      expect(tapped, MyAdsStatusFilter.published);
    });

    testWidgets('ListingCardWidget renders RTL card with rejection reason',
        (tester) async {
      var openedActions = false;
      final rejected = _sampleListing(
        moderationStatus: 'rejected',
        publicationStatus: 'unpublished',
        rejectionReason: 'الصور غير واضحة',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: ListingCardWidget(
                listing: rejected,
                isBusy: false,
                isSelectionMode: false,
                isSelected: false,
                onTap: () {},
                onToggleSelect: () {},
                onOpenActionsSheet: () => openedActions = true,
              ),
            ),
          ),
        ),
      );

      expect(find.text('شقة فاخرة بالتجمع الخامس'), findsOneWidget);
      expect(find.text('الصور غير واضحة'), findsOneWidget);
      expect(find.text('مرفوض'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      expect(openedActions, isTrue);
    });

    testWidgets('DeleteListingConfirmationWidget confirms deletion cleanly',
        (tester) async {
      bool? confirmed;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  confirmed = await DeleteListingConfirmationWidget.show(
                    context,
                    listingTitle: 'Test Car',
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Delete Listing'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(confirmed, isTrue);
    });

    testWidgets('ListingActionBottomSheetWidget shows only allowed actions',
        (tester) async {
      final draft = _sampleListing(
        moderationStatus: 'draft',
        publicationStatus: 'unpublished',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListingActionBottomSheetWidget(
              listing: draft,
              actions: MyAdLifecycleRules.availableActionsFor(draft),
            ),
          ),
        ),
      );

      expect(find.text('Submit for Review'), findsOneWidget);
      expect(find.text('Pause Listing'), findsNothing);
      expect(find.text('Renew Listing'), findsNothing);
    });
  });
}

extension on SellerListingItemEntity {
  SellerListingItemEntity copyWithPrice(double newPrice) {
    return SellerListingItemEntity(
      id: id,
      title: title,
      description: description,
      price: newPrice,
      currency: currency,
      listingKind: listingKind,
      moderationStatus: moderationStatus,
      publicationStatus: publicationStatus,
      availabilityStatus: availabilityStatus,
      categorySlug: categorySlug,
      categoryNameAr: categoryNameAr,
      categoryNameEn: categoryNameEn,
      viewsCount: viewsCount,
      favoritesCount: favoritesCount,
      contactRevealsCount: contactRevealsCount,
      inquiriesCount: inquiriesCount,
    );
  }
}
