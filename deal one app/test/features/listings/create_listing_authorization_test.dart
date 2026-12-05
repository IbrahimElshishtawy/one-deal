import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/features/accounts/presentation/providers/seller_category_permissions_provider.dart';
import 'package:market_space/features/categories/domain/entities/category_entity.dart';
import 'package:market_space/features/categories/presentation/providers/categories_providers.dart';
import 'package:market_space/features/listings/presentation/screens/create_listing_page.dart';
import 'package:market_space/features/locations/domain/entities/location_entity.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';

void main() {
  group('CreateListingPage seller category authorization & flow', () {
    testWidgets('blocks ad creation when seller has NO approved categories', (
      tester,
    ) async {
      const noApprovedSummary = SellerCategoryPermissionsSummary(
        accountId: 'acc-1',
        sellerAccountApproved: true,
        hasApprovedCategories: false,
        approvedCategories: [],
        permissions: [
          SellerCategoryPermissionItem(
            categorySlug: 'real-estate',
            labelAr: 'العقارات والأراضي',
            labelEn: 'Real Estate & Land',
            status: SellerCategoryPermissionStatus.pending,
            isApproved: false,
            compatibleListingKinds: ['sale', 'rent'],
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            accountCapabilitiesProvider.overrideWithValue(
              const AccountCapabilities.guest(),
            ),
            sellerCategoryPermissionsProvider.overrideWith(
              (ref) async => noApprovedSummary,
            ),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: CreateListingPage(categorySlug: 'real-estate'),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('create_listing_no_approved_categories')),
        findsOneWidget,
      );
      expect(find.text('طلب تفعيل قسم'), findsOneWidget);
      expect(find.byKey(const Key('create_listing_submit_btn')), findsNothing);
    });

    testWidgets(
      'displays ONLY approved compatible categories, collapsible form, preview, draft & submit buttons',
      (tester) async {
        const realEstateOnlySummary = SellerCategoryPermissionsSummary(
          accountId: 'acc-1',
          sellerAccountApproved: true,
          hasApprovedCategories: true,
          approvedCategories: ['real-estate'],
          permissions: [
            SellerCategoryPermissionItem(
              categorySlug: 'real-estate',
              labelAr: 'العقارات والأراضي',
              labelEn: 'Real Estate & Land',
              status: SellerCategoryPermissionStatus.approved,
              isApproved: true,
              compatibleListingKinds: ['sale', 'rent'],
            ),
            SellerCategoryPermissionItem(
              categorySlug: 'cars',
              labelAr: 'السيارات',
              labelEn: 'Cars',
              status: SellerCategoryPermissionStatus.notRequested,
              isApproved: false,
              compatibleListingKinds: ['sale', 'rent', 'service'],
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              accountCapabilitiesProvider.overrideWithValue(
                const AccountCapabilities.guest(),
              ),
              sellerCategoryPermissionsProvider.overrideWith(
                (ref) async => realEstateOnlySummary,
              ),
              categoryBySlugProvider.overrideWith(
                (ref, slug) async => const CategoryItem(
                  id: 'cat-re',
                  slug: 'real-estate',
                  nameAr: 'العقارات والأراضي',
                  nameEn: 'Real Estate',
                  subcategories: [
                    CategoryItem(
                      id: 'sub-apt',
                      slug: 'apartments',
                      nameAr: 'شقق',
                      nameEn: 'Apartments',
                    ),
                  ],
                ),
              ),
              categoryFieldsProvider.overrideWith(
                (ref, slug) async => const [
                  CategoryField(
                    fieldKey: 'rooms',
                    fieldType: CategoryFieldType.number,
                    labelAr: 'عدد الغرف',
                    labelEn: 'Rooms',
                    isRequired: true,
                    isFilterable: true,
                  ),
                ],
              ),
              governoratesProvider.overrideWith(
                (ref) async => const [
                  GovernorateEntity(
                    id: 1,
                    nameAr: 'القاهرة',
                    nameEn: 'Cairo',
                    slug: 'cairo',
                    cities: [
                      CityEntity(
                        id: 10,
                        governorateId: 1,
                        nameAr: 'مدينة نصر',
                        nameEn: 'Nasr City',
                        slug: 'nasr-city',
                      ),
                    ],
                  ),
                ],
              ),
            ],
            child: const MaterialApp(
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: CreateListingPage(categorySlug: 'real-estate'),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        // Only sale & rent chips appear (service/product are NOT compatible with real-estate).
        expect(find.byKey(const Key('ad_type_chip_sale')), findsOneWidget);
        expect(find.byKey(const Key('ad_type_chip_rent')), findsOneWidget);
        expect(find.byKey(const Key('ad_type_chip_service')), findsNothing);
        expect(find.text('العقارات والأراضي'), findsOneWidget);
        expect(find.text('السيارات'), findsNothing);

        await tester.scrollUntilVisible(
          find.byKey(const Key('create_listing_submit_btn')),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.byKey(const Key('create_listing_preview_btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('create_listing_draft_btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('create_listing_submit_btn')),
          findsOneWidget,
        );
      },
    );
  });
}
