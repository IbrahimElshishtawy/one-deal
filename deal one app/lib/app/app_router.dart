import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/navigation/presentation/widgets/deal_one_navigation_shell.dart';
import 'package:market_space/core/routing/app_page_transitions.dart';
import 'package:market_space/core/routing/route_guards.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/accounts/presentation/screens/edit_account_page.dart';
import 'package:market_space/features/accounts/presentation/screens/profile_screen.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/activity_hub/presentation/pages/activity_hub_page.dart';
import 'package:market_space/features/buyer_journey/presentation/pages/buyer_journey_center_page.dart';
import 'package:market_space/features/comparison/presentation/screens/product_comparison_screen.dart';
import 'package:market_space/features/real_estate/hub/presentation/pages/contracts_and_documents_screen.dart';
import 'package:market_space/features/real_estate/hub/presentation/pages/real_estate_developers_screen.dart';
import 'package:market_space/features/real_estate/hub/presentation/pages/real_estate_support_screen.dart';
import 'package:market_space/features/real_estate/hub/presentation/pages/real_estate_transactions_screen.dart';
import 'package:market_space/features/real_estate/hub/presentation/pages/recently_viewed_properties_screen.dart';
import 'package:market_space/features/appliances_decor/shop_the_look/presentation/screens/shop_the_look_hub_screen.dart';
import 'package:market_space/features/appliances_decor/buyer_center/presentation/screens/appliances_saved_designs_screen.dart';
import 'package:market_space/features/appliances_decor/buyer_center/presentation/screens/appliances_warranty_invoices_screen.dart';
import 'package:market_space/features/appliances_decor/buyer_center/presentation/screens/appliances_returns_screen.dart';
import 'package:market_space/features/appliances_decor/buyer_center/presentation/screens/appliances_recently_viewed_screen.dart';
import 'package:market_space/features/appliances_decor/buyer_center/presentation/screens/appliances_support_screen.dart';
import 'package:market_space/features/space_planner/presentation/screens/space_planner_home_screen.dart';
import 'package:market_space/features/space_planner/presentation/screens/create_space_project_wizard_screen.dart';
import 'package:market_space/features/space_planner/presentation/screens/space_project_details_screen.dart';
import 'package:market_space/features/appliances_decor/presentation/screens/home_living_cart_screen.dart';
import 'package:market_space/features/appliances_decor/presentation/pages/appliances_all_stores_page.dart';
import 'package:market_space/features/appliances_decor/presentation/pages/appliances_decor_home_page.dart';
import 'package:market_space/features/appliances_decor/presentation/pages/appliances_store_profile_page.dart';
import 'package:market_space/features/appliances_decor/presentation/pages/category_landing_page.dart';
import 'package:market_space/features/auth/domain/entities/auth_session.dart';
import 'package:market_space/features/auth/presentation/pages/login/login_page.dart';
import 'package:market_space/features/auth/presentation/pages/onboarding/onboarding_page.dart';
import 'package:market_space/features/welcome/presentation/pages/welcome_screen_page.dart';
import 'package:market_space/features/auth/presentation/pages/otp_verification/otp_verification_page.dart';
import 'package:market_space/features/auth/presentation/pages/sign_up/sign_up_page.dart';
import 'package:market_space/features/auth/presentation/pages/account_blocked/account_blocked_page.dart';
import 'package:market_space/features/auth/presentation/pages/verification_success/verification_success_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/automotive_buyer_shell_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/create_maintenance_request_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/maintenance_request_tracking_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/automotive_catalog_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/automotive_favorites_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/automotive_comparison_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/automotive_history_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/automotive_conversations_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/car_inquiries_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/vehicle_inspections_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/vehicle_appointments_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/vehicle_documents_vault_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/warranty_and_repairs_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/maintenance_invoices_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/emergency_request_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/maintenance_quotations_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/my_garage_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/repair_work_orders_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/vehicle_profile_and_history_page.dart';
import 'package:market_space/features/categories/presentation/screens/section_categories_page.dart';
import 'package:market_space/features/building_materials/presentation/pages/building_materials_shell_page.dart';
import 'package:market_space/features/building_materials/presentation/pages/buyer/bm_buyer_pages.dart';
import 'package:market_space/features/conversations/domain/entities/conversation_entity.dart';
import 'package:market_space/features/conversations/presentation/pages/chat_settings_page.dart';
import 'package:market_space/features/conversations/presentation/pages/conversation_chat_page.dart';
import 'package:market_space/features/conversations/presentation/pages/conversations_page.dart';
import 'package:market_space/features/fashion_accessories/presentation/pages/fashion_accessories_home_page.dart';
import 'package:market_space/features/fashion_accessories/presentation/pages/fashion_buyer_navigation_shell.dart';
import 'package:market_space/features/fashion_accessories/presentation/pages/fashion_cart_page.dart';
import 'package:market_space/features/fashion_accessories/presentation/pages/fashion_coupons_page.dart';
import 'package:market_space/features/fashion_accessories/presentation/pages/fashion_following_stores_page.dart';
import 'package:market_space/features/fashion_accessories/presentation/pages/fashion_returns_page.dart';
import 'package:market_space/features/fashion_accessories/presentation/pages/fashion_wishlists_page.dart';
import 'package:market_space/features/fashion_accessories/presentation/pages/my_sizes_and_preferences_page.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';
import 'package:market_space/features/listings/presentation/screens/create_listing_page.dart';
import 'package:market_space/features/listings/presentation/screens/listing_detail_screen.dart';
import 'package:market_space/features/listings/presentation/screens/seller_management_page.dart';
import 'package:market_space/features/main_hub/presentation/pages/main_hub_page.dart';
import 'package:market_space/features/maps/presentation/pages/category_map_page.dart';
import 'package:market_space/features/membership/presentation/pages/my_memberships_hub_page.dart';
import 'package:market_space/features/membership/presentation/pages/section_onboarding_page.dart';
import 'package:market_space/features/business_center/presentation/pages/business_activity_details_page.dart';
import 'package:market_space/features/business_center/presentation/pages/business_center_page.dart';
import 'package:market_space/features/notifications/presentation/pages/notifications_page.dart';
import 'package:market_space/features/real_estate/domain/entities/reel_item_entity.dart';
import 'package:market_space/features/real_estate/domain/models/real_estate_explore_models.dart';
import 'package:market_space/features/real_estate/presentation/pages/photo_gallery_page.dart';
import 'package:market_space/features/real_estate/presentation/pages/real_estate_details_page.dart';
import 'package:market_space/features/real_estate/presentation/pages/real_estate_explore_page.dart';
import 'package:market_space/features/real_estate/presentation/pages/real_estate_home_page.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/real_estate/presentation/pages/active_previews_page.dart';
import 'package:market_space/features/real_estate/presentation/pages/inspection_request_success_page.dart';
import 'package:market_space/features/real_estate/presentation/pages/preview_route_page.dart';
import 'package:market_space/features/real_estate/presentation/pages/real_estate_map_page.dart';
import 'package:market_space/features/real_estate/presentation/pages/request_inspection_page.dart';
import 'package:market_space/features/live_viewings/domain/models/property_viewing_models.dart';
import 'package:market_space/features/live_viewings/presentation/screens/create_edit_viewing_page.dart';
import 'package:market_space/features/live_viewings/presentation/screens/live_property_viewings_page.dart';
import 'package:market_space/features/live_viewings/presentation/screens/my_viewing_bookings_page.dart';
import 'package:market_space/features/live_viewings/presentation/screens/viewing_details_page.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/presentation/pages/seller_all_products_page.dart';
import 'package:market_space/features/seller_center/presentation/pages/seller_center_page.dart';
import 'package:market_space/core/navigation/domain/category_scope.dart';
import 'package:market_space/features/favorites/presentation/screens/favorites_screen.dart';
import 'package:market_space/features/appliances_decor/presentation/screens/appliances_create_product_wizard_page.dart';
import 'package:market_space/features/appliances_decor/presentation/screens/appliances_orders_screen.dart';
import 'package:market_space/features/appliances_decor/seller_studio/presentation/pages/appliances_price_inventory_page.dart';
import 'package:market_space/features/appliances_decor/seller_studio/presentation/pages/appliances_seller_studio_shell.dart';
import 'package:market_space/features/orders/presentation/screens/my_orders_screen.dart';
import 'package:market_space/features/orders/presentation/screens/seller_orders_screen.dart';
import 'package:market_space/features/real_estate/presentation/pages/real_estate_orders_page.dart';
import 'package:market_space/features/seller_center/presentation/pages/seller_edit_listing_page.dart';
import 'package:market_space/features/seller_center/presentation/pages/seller_listing_detail_page.dart';
import 'package:market_space/features/seller_center/presentation/pages/seller_property_media_page.dart';
import 'package:market_space/features/seller_center/presentation/pages/seller_property_viewings_page.dart';
import 'package:market_space/features/seller_settings/presentation/pages/business_profile_page.dart';
import 'package:market_space/features/seller_settings/presentation/pages/communication_settings_page.dart';
import 'package:market_space/features/seller_settings/presentation/pages/notification_preferences_page.dart';
import 'package:market_space/features/seller_settings/presentation/pages/security_privacy_page.dart';
import 'package:market_space/features/seller_settings/presentation/pages/seller_permissions_settings_page.dart';
import 'package:market_space/features/seller_settings/presentation/pages/seller_settings_page.dart';
import 'package:market_space/features/video_tours/presentation/pages/video_tours_reels_page.dart';
import 'package:market_space/features/video_tours/presentation/pages/create_reel_page.dart';
import 'package:market_space/features/video_tours/presentation/providers/seller_reels_providers.dart';
import 'package:market_space/features/real_estate/viewings/presentation/pages/my_property_viewings_page.dart';
import 'package:market_space/features/real_estate/requests/presentation/pages/my_property_requests_page.dart';
import 'package:market_space/features/seller_profile/presentation/pages/seller_public_profile_page.dart';
import 'package:market_space/features/search/presentation/screens/search_screen.dart';
import 'package:market_space/features/seller_verification/presentation/pages/business_upgrade_page.dart';
import 'package:market_space/features/seller_verification/presentation/pages/document_requirements_page.dart';
import 'package:market_space/features/seller_verification/presentation/pages/document_upload_page.dart';
import 'package:market_space/features/seller_verification/presentation/pages/seller_information_form_page.dart';
import 'package:market_space/features/seller_verification/presentation/pages/seller_type_selection_page.dart';
import 'package:market_space/features/seller_verification/presentation/pages/seller_verification_wizard_page.dart';
import 'package:market_space/features/seller_verification/presentation/pages/submission_success_page.dart';
import 'package:market_space/features/seller_verification/presentation/pages/verification_review_page.dart';
import 'package:market_space/features/seller_verification/presentation/pages/verification_tracking_page.dart';
import 'package:market_space/features/seller_verification/presentation/pages/verified_seller_profile_page.dart';
import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_appointments_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_category_detail_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_comparison_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_disputes_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_documents_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_favorites_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_project_budget_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_project_library_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_projects_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_reviews_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_saved_locations_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_section_settings_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_transactions_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/engineering_consultations_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/engineering_services_shell_page.dart';
import 'package:market_space/features/settings/presentation/pages/account_security_page.dart';
import 'package:market_space/features/settings/presentation/pages/account_settings_page.dart';
import 'package:market_space/features/settings/presentation/pages/active_sessions_page.dart';
import 'package:market_space/features/settings/presentation/pages/appearance_settings_page.dart';
import 'package:market_space/features/settings/presentation/pages/delete_account_page.dart';
import 'package:market_space/features/settings/presentation/pages/faq_page.dart';
import 'package:market_space/features/settings/presentation/pages/help_center_page.dart';
import 'package:market_space/features/settings/presentation/pages/language_settings_page.dart';
import 'package:market_space/features/settings/presentation/pages/legal_content_page.dart';
import 'package:market_space/features/settings/presentation/pages/my_requests_page.dart';
import 'package:market_space/features/settings/presentation/pages/my_support_requests_page.dart';
import 'package:market_space/features/settings/presentation/pages/notification_settings_page.dart';
import 'package:market_space/features/settings/presentation/pages/report_technical_problem_page.dart';
import 'package:market_space/features/settings/presentation/pages/settings_page.dart';
import 'package:market_space/features/settings/presentation/pages/submit_complaint_page.dart';
import 'package:market_space/features/settings/presentation/pages/support_request_details_page.dart';
import 'package:market_space/features/settings/presentation/pages/support_ticket_page.dart';
import 'package:market_space/features/stores/presentation/pages/department_store_profile_page.dart';
import 'package:market_space/features/stores/presentation/pages/department_stores_page.dart';
import 'package:market_space/features/stores/presentation/pages/global_stores_directory_page.dart';
import 'package:market_space/features/transactions/domain/entities/transaction_center_entities.dart';
import 'package:market_space/features/transactions/presentation/screens/buyer_transaction_center_screen.dart';
import 'package:market_space/features/transactions/presentation/screens/request_offers_screen.dart';
import 'package:market_space/features/transactions/presentation/screens/seller_transaction_center_screen.dart';
import 'package:market_space/features/transactions/presentation/screens/transaction_detail_screen.dart';

class AppRouter {
  static GoRouter createRouter({
    RouteGuard? routeGuard,
    Listenable? refreshListenable,
    String initialLocation = RouteNames.root,
  }) {
    final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
    final branchNavigatorKeys = List<GlobalKey<NavigatorState>>.generate(
      6,
      (i) => GlobalKey<NavigatorState>(debugLabel: 'branch_$i'),
    );
    final fashionBranchNavigatorKeys = List<GlobalKey<NavigatorState>>.generate(
      5,
      (i) => GlobalKey<NavigatorState>(debugLabel: 'fashion_branch_$i'),
    );

    GoRoute listingDetailChildRoute({String? nameOverride}) => GoRoute(
      path: 'listings/:id',
      name: nameOverride,
      pageBuilder: (context, state) {
        final id = state.pathParameters['id'] ?? '';
        return AppPageTransitions.buildCinematicPage(
          context: context,
          state: state,
          child: ListingDetailScreen(listingId: id),
        );
      },
    );

    return GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: initialLocation,
      refreshListenable: refreshListenable,
      redirect: routeGuard == null
          ? null
          : (context, state) =>
                routeGuard.evaluateRedirect(context, state.uri.toString()),
      routes: [
        // Static route MUST precede StatefulShellRoute (whose Branch 0 has
        // `listings/:id`) so `/listings/create` is never captured as `id = "create"`.
        GoRoute(
          path: RouteNames.createListing,
          name: RouteNames.createListingName,
          parentNavigatorKey: rootNavigatorKey,
          pageBuilder: (context, state) {
            final rawSlug =
                state.uri.queryParameters['category'] ??
                state.uri.queryParameters['categorySlug'] ??
                'real-estate';
            final slug = rawSlug.trim().toLowerCase();
            final isAppliances =
                slug == 'home-appliances' ||
                slug == 'home_appliances' ||
                slug == 'appliances' ||
                slug == 'decor';
            final kind = state.uri.queryParameters['kind'] ?? 'sale';
            final extraMap = state.extra is Map
                ? Map<String, dynamic>.from(state.extra as Map)
                : null;
            final copyDraft = extraMap?['copyDraft'] is Map
                ? Map<String, dynamic>.from(extraMap!['copyDraft'] as Map)
                : null;
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.verticalLift,
              child: isAppliances
                  ? AppliancesCreateProductWizardPage(initialListingKind: kind)
                  : CreateListingPage(
                      categorySlug: slug,
                      listingKind: kind,
                      initialCopyDraft: copyDraft,
                    ),
            );
          },
        ),
        StatefulShellRoute(
          navigatorContainerBuilder: (context, navigationShell, children) =>
              DealOneAnimatedBranchContainer(
                currentIndex: navigationShell.currentIndex,
                children: children,
              ),
          builder: (context, state, navigationShell) => DealOneNavigationShell(
            navigationShell: navigationShell,
            branchNavigatorKeys: branchNavigatorKeys,
          ),
          branches: [
            // Branch 0: Home (الرئيسية)
            StatefulShellBranch(
              navigatorKey: branchNavigatorKeys[0],
              routes: [
                GoRoute(
                  path: RouteNames.root,
                  name: RouteNames.rootName,
                  pageBuilder: (context, state) =>
                      AppPageTransitions.buildCinematicPage(
                        context: context,
                        state: state,
                        style: CinematicTransitionStyle.reveal,
                        child: const MainHubPage(),
                      ),
                ),
              ],
            ),
            // Branch 1: Favorites (المفضلة — Buyer Journey Center)
            StatefulShellBranch(
              navigatorKey: branchNavigatorKeys[1],
              routes: [
                GoRoute(
                  path: RouteNames.favorites,
                  name: RouteNames.favoritesName,
                  pageBuilder: (context, state) =>
                      AppPageTransitions.buildCinematicPage(
                        context: context,
                        state: state,
                        child: const BuyerJourneyCenterPage(
                          key: ValueKey<String>('shell_favorites_tab'),
                        ),
                      ),
                  routes: [
                    listingDetailChildRoute(
                      nameOverride: '${RouteNames.listingDetailName}_favorites',
                    ),
                  ],
                ),
              ],
            ),
            // Branch 2: Orders (طلباتي)
            StatefulShellBranch(
              navigatorKey: branchNavigatorKeys[2],
              routes: [
                GoRoute(
                  path: RouteNames.activityHub,
                  name: RouteNames.activityHubName,
                  pageBuilder: (context, state) {
                    final tab = ActivityHubTab.fromQuery(
                      state.uri.queryParameters['tab'],
                    );
                    final categorySlug = state.uri.queryParameters['category'];
                    return AppPageTransitions.buildCinematicPage(
                      context: context,
                      state: state,
                      child: ActivityHubPage(
                        key: const ValueKey<String>('shell_orders_tab'),
                        initialTab: tab,
                        initialCategorySlug: categorySlug,
                      ),
                    );
                  },
                  routes: [
                    listingDetailChildRoute(
                      nameOverride: '${RouteNames.listingDetailName}_orders',
                    ),
                  ],
                ),
              ],
            ),
            // Branch 3: Profile (البروفايل)
            StatefulShellBranch(
              navigatorKey: branchNavigatorKeys[3],
              routes: [
                GoRoute(
                  path: RouteNames.profile,
                  name: RouteNames.profileName,
                  pageBuilder: (context, state) =>
                      AppPageTransitions.buildCinematicPage(
                        context: context,
                        state: state,
                        child: const ProfileScreen(),
                      ),
                  routes: [
                    listingDetailChildRoute(
                      nameOverride: '${RouteNames.listingDetailName}_profile',
                    ),
                  ],
                ),
              ],
            ),
            // Branch 4: Seller Center (مركز البائع)
            StatefulShellBranch(
              navigatorKey: branchNavigatorKeys[4],
              routes: [
                GoRoute(
                  path: RouteNames.sellerCenter,
                  name: RouteNames.sellerCenterName,
                  pageBuilder: (context, state) {
                    final tab =
                        int.tryParse(state.uri.queryParameters['tab'] ?? '') ??
                        0;
                    final filterParam = state.uri.queryParameters['filter'];
                    final sectionSlug = state.uri.queryParameters['section'];
                    MyAdsStatusFilter? initialAdsFilter;
                    if (filterParam != null) {
                      for (final f in MyAdsStatusFilter.values) {
                        if (f.apiValue == filterParam ||
                            f.name == filterParam) {
                          initialAdsFilter = f;
                          break;
                        }
                      }
                    }
                    return AppPageTransitions.buildCinematicPage(
                      context: context,
                      state: state,
                      style: CinematicTransitionStyle.glide,
                      child: SellerCenterPage(
                        initialTabIndex: tab,
                        initialAdsFilter: initialAdsFilter,
                        sectionSlug: sectionSlug,
                      ),
                    );
                  },
                  routes: [
                    GoRoute(
                      path: 'all-products',
                      name: RouteNames.sellerAllProductsName,
                      pageBuilder: (context, state) =>
                          AppPageTransitions.buildCinematicPage(
                            context: context,
                            state: state,
                            child: const SellerAllProductsPage(),
                          ),
                    ),
                    listingDetailChildRoute(
                      nameOverride: '${RouteNames.listingDetailName}_seller',
                    ),
                    GoRoute(
                      path: 'my-listings/:id',
                      name: RouteNames.sellerListingDetailName,
                      pageBuilder: (context, state) =>
                          AppPageTransitions.buildCinematicPage(
                            context: context,
                            state: state,
                            child: SellerListingDetailPage(
                              listingId: state.pathParameters['id'] ?? '',
                            ),
                          ),
                      routes: [
                        GoRoute(
                          path: 'edit',
                          name: RouteNames.sellerListingEditName,
                          pageBuilder: (context, state) =>
                              AppPageTransitions.buildCinematicPage(
                                context: context,
                                state: state,
                                child: SellerEditListingPage(
                                  listingId: state.pathParameters['id'] ?? '',
                                  submitAfterSave:
                                      state.uri.queryParameters['resubmit'] ==
                                      'true',
                                ),
                              ),
                        ),
                      ],
                    ),
                    GoRoute(
                      path: 'listings/:listingId/media',
                      name: RouteNames.sellerListingMediaName,
                      pageBuilder: (context, state) =>
                          AppPageTransitions.buildCinematicPage(
                            context: context,
                            state: state,
                            child: SellerPropertyMediaPage(
                              listingId:
                                  state.pathParameters['listingId'] ?? '',
                            ),
                          ),
                    ),
                    GoRoute(
                      path: 'listings/:listingId/viewings',
                      name: RouteNames.sellerListingViewingsName,
                      pageBuilder: (context, state) =>
                          AppPageTransitions.buildCinematicPage(
                            context: context,
                            state: state,
                            child: SellerPropertyViewingsPage(
                              listingId:
                                  state.pathParameters['listingId'] ?? '',
                              initialFilter:
                                  SellerPropertyViewingsPage.parseFilter(
                                    state.uri.queryParameters['status'],
                                  ),
                            ),
                          ),
                    ),
                    GoRoute(
                      path: 'listings/:listingId/edit',
                      name: RouteNames.sellerListingWorkspaceEditName,
                      pageBuilder: (context, state) =>
                          AppPageTransitions.buildCinematicPage(
                            context: context,
                            state: state,
                            child: SellerEditListingPage(
                              listingId:
                                  state.pathParameters['listingId'] ?? '',
                              submitAfterSave:
                                  state.uri.queryParameters['resubmit'] ==
                                  'true',
                            ),
                          ),
                    ),
                  ],
                ),
              ],
            ),
            // Branch 5: Conversations (الشات)
            StatefulShellBranch(
              navigatorKey: branchNavigatorKeys[5],
              routes: [
                GoRoute(
                  path: RouteNames.conversations,
                  name: RouteNames.conversationsName,
                  pageBuilder: (context, state) {
                    final sectionSlug = state.uri.queryParameters['section'];
                    if (sectionSlug != null && sectionSlug.isNotEmpty) {
                      return AppPageTransitions.buildCinematicPage(
                        context: context,
                        state: state,
                        child: ConversationsPage(sectionSlug: sectionSlug),
                      );
                    }
                    return AppPageTransitions.buildCinematicPage(
                      context: context,
                      state: state,
                      style: CinematicTransitionStyle.glide,
                      child: const ConversationsPage(),
                    );
                  },
                  routes: [
                    listingDetailChildRoute(
                      nameOverride: '${RouteNames.listingDetailName}_chat',
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: RouteNames.listingDetail,
          name: RouteNames.listingDetailName,
          parentNavigatorKey: rootNavigatorKey,
          pageBuilder: (context, state) {
            final id = state.pathParameters['id'] ?? '';
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              child: ListingDetailScreen(listingId: id),
            );
          },
        ),
        GoRoute(
          path: RouteNames.myOrders,
          name: RouteNames.myOrdersName,
          parentNavigatorKey: rootNavigatorKey,
          pageBuilder: (context, state) {
            final categorySlug =
                state.uri.queryParameters['categorySlug'] ??
                state.uri.queryParameters['category'];
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              child: categorySlug == kHomeAppliancesDepartmentSlug
                  ? const AppliancesBuyerOrdersScreen()
                  : MyOrdersScreen(categorySlug: categorySlug),
            );
          },
        ),
        GoRoute(
          path: RouteNames.sellerOrders,
          name: RouteNames.sellerOrdersName,
          parentNavigatorKey: rootNavigatorKey,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const SellerOrdersScreen(),
              ),
        ),
        GoRoute(
          path: RouteNames.realEstate,
          name: RouteNames.realEstateName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const RealEstateHomePage(),
              ),
        ),
        GoRoute(
          path: RouteNames.homeAppliances,
          name: RouteNames.homeAppliancesName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const AppliancesDecorHomePage(),
              ),
        ),
        GoRoute(
          path: RouteNames.appliancesSellerStudio,
          name: RouteNames.appliancesSellerStudioName,
          pageBuilder: (context, state) {
            final tab =
                int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: AppliancesSellerStudioShell(initialTabIndex: tab),
            );
          },
        ),
        GoRoute(
          path: RouteNames.appliancesPriceInventory,
          name: RouteNames.appliancesPriceInventoryName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const AppliancesPriceInventoryPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.appliancesAllStores,
          name: RouteNames.appliancesAllStoresName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const AppliancesAllStoresPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.appliancesShopTheLook,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const ShopTheLookHubScreen(),
              ),
        ),
        GoRoute(
          path: RouteNames.appliancesSavedDesigns,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const AppliancesSavedDesignsScreen(),
              ),
        ),
        GoRoute(
          path: RouteNames.appliancesWarrantyInvoices,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const AppliancesWarrantyInvoicesScreen(),
              ),
        ),
        GoRoute(
          path: RouteNames.appliancesReturns,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const AppliancesReturnsScreen(),
              ),
        ),
        GoRoute(
          path: RouteNames.appliancesRecentlyViewed,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const AppliancesRecentlyViewedScreen(),
              ),
        ),
        GoRoute(
          path: RouteNames.appliancesSupport,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const AppliancesSupportScreen(),
              ),
        ),
        GoRoute(
          path: RouteNames.spacePlannerHome,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const SpacePlannerHomeScreen(),
              ),
        ),
        GoRoute(
          path: RouteNames.spacePlannerCreate,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const CreateSpaceProjectWizardScreen(),
              ),
        ),
        GoRoute(
          path: RouteNames.spacePlannerProject,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: SpaceProjectDetailsScreen(
                  projectId: state.pathParameters['projectId'] ?? '',
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.appliancesCart,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const HomeLivingCartScreen(),
              ),
        ),
        GoRoute(
          path: RouteNames.appliancesStoreProfile,
          name: RouteNames.appliancesStoreProfileName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: AppliancesStoreProfilePage(
                  accountId: state.pathParameters['accountId'] ?? '',
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.globalStores,
          name: RouteNames.globalStoresName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const GlobalStoresDirectoryPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.departmentStores,
          name: RouteNames.departmentStoresName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: DepartmentStoresPage(
                  sectionSlug: state.pathParameters['sectionSlug'] ?? '',
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.departmentStoreProfile,
          name: RouteNames.departmentStoreProfileName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: DepartmentStoreProfilePage(
                  sectionSlug: state.pathParameters['sectionSlug'] ?? '',
                  accountId: state.pathParameters['accountId'] ?? '',
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.homeServices,
          name: RouteNames.homeServicesName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringServicesShellPage(
                  initialTabId: SectionNavigationRegistry.homeTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringSearch,
          name: RouteNames.engineeringSearchName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringServicesShellPage(
                  initialTabId: SectionNavigationRegistry.searchTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringMyRequests,
          name: RouteNames.engineeringMyRequestsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringServicesShellPage(
                  initialTabId: SectionNavigationRegistry.myRequestsTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringConsultations,
          name: RouteNames.engineeringConsultationsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringServicesShellPage(
                  initialTabId: SectionNavigationRegistry.myConsultationsTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringConsultationDetail,
          name: RouteNames.engineeringConsultationDetailName,
          pageBuilder: (context, state) {
            final consultationId = state.pathParameters['consultationId'] ?? '';
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              child: EngineeringConsultationsPage(
                initialConsultationId: consultationId,
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.engineeringConversations,
          name: RouteNames.engineeringConversationsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringServicesShellPage(
                  initialTabId: SectionNavigationRegistry.chatTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.homeServicesFavorites,
          name: RouteNames.homeServicesFavoritesName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringServicesShellPage(
                  initialTabId: SectionNavigationRegistry.favoritesTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringSellerDashboard,
          name: RouteNames.engineeringSellerDashboardName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringServicesShellPage(
                  initialTabId: SectionNavigationRegistry.dashboardTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringSellerServices,
          name: RouteNames.engineeringSellerServicesName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringServicesShellPage(
                  initialTabId: SectionNavigationRegistry.myServicesTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringSellerRequests,
          name: RouteNames.engineeringSellerRequestsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringServicesShellPage(
                  initialTabId: SectionNavigationRegistry.requestsTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringSellerConversations,
          name: RouteNames.engineeringSellerConversationsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringServicesShellPage(
                  initialTabId: SectionNavigationRegistry.chatTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringSellerProjects,
          name: RouteNames.engineeringSellerProjectsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringServicesShellPage(
                  initialTabId: SectionNavigationRegistry.myProjectsTabId,
                ),
              ),
        ),
        // Engineering Services — Dedicated Buyer Hub Routes (Section-Isolated)
        GoRoute(
          path: RouteNames.engineeringProfile,
          name: RouteNames.engineeringProfileName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const ProfileScreen(),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringSavedLocations,
          name: RouteNames.engineeringSavedLocationsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringSavedLocationsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringFavorites,
          name: RouteNames.engineeringFavoritesName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringFavoritesPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringTransactions,
          name: RouteNames.engineeringTransactionsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringTransactionsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringProjects,
          name: RouteNames.engineeringProjectsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringProjectsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringAppointments,
          name: RouteNames.engineeringAppointmentsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringAppointmentsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringDocuments,
          name: RouteNames.engineeringDocumentsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringDocumentsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringComparison,
          name: RouteNames.engineeringComparisonName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringComparisonPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringReviews,
          name: RouteNames.engineeringReviewsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringReviewsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringProjectBudget,
          name: RouteNames.engineeringProjectBudgetName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: EngineeringProjectBudgetPage(
                  initialProjectId: state.uri.queryParameters['projectId'],
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringProjectLibrary,
          name: RouteNames.engineeringProjectLibraryName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: EngineeringProjectLibraryPage(
                  initialProjectId: state.uri.queryParameters['projectId'],
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringSupport,
          name: RouteNames.engineeringSupportName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const HelpCenterPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringDisputes,
          name: RouteNames.engineeringDisputesName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringDisputesPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringSettings,
          name: RouteNames.engineeringSettingsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const EngineeringSectionSettingsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringNotificationSettings,
          name: RouteNames.engineeringNotificationSettingsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const NotificationSettingsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringSecurity,
          name: RouteNames.engineeringSecurityName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const AccountSecurityPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.engineeringCategoryDetail,
          name: RouteNames.engineeringCategoryDetailName,
          pageBuilder: (context, state) {
            final slug = state.pathParameters['slug'] ?? 'services';
            final nameAr =
                state.uri.queryParameters['nameAr'] ?? 'الخدمات الهندسية';
            final nameEn = state.uri.queryParameters['nameEn'] ?? '';
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              child: EngineeringCategoryDetailPage(
                categorySlug: slug,
                categoryNameAr: nameAr,
                categoryNameEn: nameEn,
              ),
            );
          },
        ),
        // Deep links for Engineering Services Requests, Quotes & Projects
        GoRoute(
          path: RouteNames.engineeringRequestDetail,
          name: RouteNames.engineeringRequestDetailName,
          pageBuilder: (context, state) {
            final extra = state.extra;
            final requestId = state.pathParameters['requestId'] ?? '';
            final req = extra is BuyerRequestEntity
                ? extra
                : BuyerRequestEntity(
                    id: requestId,
                    reference: requestId,
                    sectionSlug: MapCategoryRegistry.servicesSlug,
                    title:
                        state.uri.queryParameters['title'] ??
                        'Engineering Request',
                    description: '',
                    status: state.uri.queryParameters['status'] ?? 'OPEN',
                    acceptanceMode: 'EXCLUSIVE',
                    currency: 'EGP',
                  );
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              child: RequestOffersScreen(request: req),
            );
          },
        ),
        GoRoute(
          path: RouteNames.engineeringQuoteDetail,
          name: RouteNames.engineeringQuoteDetailName,
          pageBuilder: (context, state) {
            final extra = state.extra;
            final requestId = state.pathParameters['requestId'] ?? '';
            final req = extra is BuyerRequestEntity
                ? extra
                : BuyerRequestEntity(
                    id: requestId,
                    reference: requestId,
                    sectionSlug: MapCategoryRegistry.servicesSlug,
                    title:
                        state.uri.queryParameters['title'] ??
                        'Engineering Quotes',
                    description: '',
                    status: state.uri.queryParameters['status'] ?? 'QUOTED',
                    acceptanceMode: 'EXCLUSIVE',
                    currency: 'EGP',
                  );
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              child: RequestOffersScreen(request: req),
            );
          },
        ),
        GoRoute(
          path: RouteNames.engineeringProjectDetail,
          name: RouteNames.engineeringProjectDetailName,
          pageBuilder: (context, state) {
            final projectId = state.pathParameters['projectId'] ?? '';
            final q = state.uri.queryParameters;
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              child: TransactionDetailScreen(
                transactionId: projectId,
                sectionSlug: MapCategoryRegistry.servicesSlug,
                currentStepKey: q['step'] ?? 'INITIATED',
                mainStatus: q['status'] ?? 'IN_PROGRESS',
                fulfillmentId: q['fulfillmentId'],
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.buildingMaterials,
          name: RouteNames.buildingMaterialsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsShellPage(
                  initialTabId: SectionNavigationRegistry.homeTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.buildingMaterialsSuppliers,
          name: RouteNames.buildingMaterialsSuppliersName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsShellPage(
                  initialTabId: SectionNavigationRegistry.suppliersTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.buildingMaterialsMap,
          name: RouteNames.buildingMaterialsMapName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsShellPage(
                  initialTabId: SectionNavigationRegistry.mapTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.buildingMaterialsRfq,
          name: RouteNames.buildingMaterialsRfqName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsShellPage(
                  initialTabId: SectionNavigationRegistry.priceRequestsTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.buildingMaterialsProjects,
          name: RouteNames.buildingMaterialsProjectsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsShellPage(
                  initialTabId: SectionNavigationRegistry.myProjectsTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.buildingMaterialsSellerDashboard,
          name: RouteNames.buildingMaterialsSellerDashboardName,
          redirect: (context, state) {
            final caps = ProviderScope.containerOf(
              context,
              listen: false,
            ).read(accountCapabilitiesProvider);
            if (!caps.canManageBuildingMaterialsProducts) {
              return RouteNames.buildingMaterials;
            }
            return null;
          },
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsShellPage(
                  initialTabId: SectionNavigationRegistry.dashboardTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.buildingMaterialsSellerProducts,
          name: RouteNames.buildingMaterialsSellerProductsName,
          redirect: (context, state) {
            final caps = ProviderScope.containerOf(
              context,
              listen: false,
            ).read(accountCapabilitiesProvider);
            if (!caps.canManageBuildingMaterialsProducts) {
              return RouteNames.buildingMaterials;
            }
            return null;
          },
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsShellPage(
                  initialTabId: SectionNavigationRegistry.myProductsTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.buildingMaterialsSellerQuotations,
          name: RouteNames.buildingMaterialsSellerQuotationsName,
          redirect: (context, state) {
            final caps = ProviderScope.containerOf(
              context,
              listen: false,
            ).read(accountCapabilitiesProvider);
            if (!caps.canManageBuildingMaterialsProducts) {
              return RouteNames.buildingMaterials;
            }
            return null;
          },
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsShellPage(
                  initialTabId: SectionNavigationRegistry.quotationsTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.buildingMaterialsSellerInventory,
          name: RouteNames.buildingMaterialsSellerInventoryName,
          redirect: (context, state) {
            final caps = ProviderScope.containerOf(
              context,
              listen: false,
            ).read(accountCapabilitiesProvider);
            if (!caps.canManageBuildingMaterialsProducts) {
              return RouteNames.buildingMaterials;
            }
            return null;
          },
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsShellPage(
                  initialTabId: SectionNavigationRegistry.inventoryTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.buildingMaterialsSellerFulfillment,
          name: RouteNames.buildingMaterialsSellerFulfillmentName,
          redirect: (context, state) {
            final caps = ProviderScope.containerOf(
              context,
              listen: false,
            ).read(accountCapabilitiesProvider);
            if (!caps.canManageBuildingMaterialsProducts) {
              return RouteNames.buildingMaterials;
            }
            return null;
          },
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsShellPage(
                  initialTabId: SectionNavigationRegistry.fulfillmentTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerProfile,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsBuyerProfilePage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerProjectLocations,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsProjectLocationsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerSavedSuppliers,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsSavedSuppliersPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerFavorites,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsFavoritesPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerPurchaseHistory,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsPurchaseHistoryPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerPurchaseRequests,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsPurchaseRequestsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerReceivedQuotations,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsReceivedQuotationsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerQuotationsComparison,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsQuotationsComparisonPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerInvoicesDocuments,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsInvoicesDocumentsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerPaymentsBalances,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsPaymentsBalancesPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerSupplyHistory,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsSupplyHistoryPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerMyProjects,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsMyProjectsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerProjectBoq,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsProjectBoqPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerProjectBudget,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsProjectBudgetPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerSupplySchedules,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsSupplySchedulesPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerMilestoneSupply,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsMilestoneSupplyPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerPriceIndex,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsPriceIndexPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerSupplierComparison,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsSupplierComparisonPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerPriceHistory,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: BuildingMaterialsPriceHistoryPage(
                  initialMaterialKey: state.uri.queryParameters['key'],
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerSupportHelp,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsSupportHelpPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerSectionSettings,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsSectionSettingsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerNotificationSettings,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsNotificationSettingsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.bmBuyerSwitchToSeller,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const BuildingMaterialsSwitchToSellerPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.cars,
          name: RouteNames.carsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const AutomotiveBuyerShellPage(
                  initialTabId: SectionNavigationRegistry.homeTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.carsMaintenance,
          name: 'carsMaintenanceDiscovery',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const AutomotiveBuyerShellPage(
                  initialTabId: SectionNavigationRegistry.maintenanceTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.carsMaintenanceRequestNew,
          name: 'carsMaintenanceRequestNew',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: CreateMaintenanceRequestPage(
                  initialCenterId: state.uri.queryParameters['centerId'],
                  initialSpecialty: state.uri.queryParameters['specialty'],
                ),
              ),
        ),
        GoRoute(
          path: '/cars/maintenance/requests/:requestId',
          name: 'carsMaintenanceRequestTracking',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: MaintenanceRequestTrackingPage(
                  requestId: state.pathParameters['requestId'] ?? '',
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.carsReels,
          name: 'carsReels',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const AutomotiveBuyerShellPage(
                  initialTabId: SectionNavigationRegistry.reelsTabId,
                ),
              ),
        ),
        GoRoute(
          path: '/seller/reels',
          name: 'sellerReels',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: SellerReelsDashboardContainer(
                  initialSectionSlug: state.uri.queryParameters['sectionSlug'],
                  initialStatus: state.uri.queryParameters['status'],
                ),
              ),
        ),
        GoRoute(
          path: '/seller/reels/create',
          name: 'sellerReelsCreate',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: CreateReelPage(
                  initialSectionSlug: state.uri.queryParameters['sectionSlug'],
                ),
              ),
        ),
        GoRoute(
          path: '/seller/reels/upload',
          name: 'sellerReelsUpload',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: CreateReelPage(
                  initialSectionSlug: state.uri.queryParameters['sectionSlug'],
                ),
              ),
        ),
        GoRoute(
          path: '/seller/reels/analytics',
          name: 'sellerReelsAnalytics',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: SellerReelsAnalyticsContainer(
                  initialSectionSlug: state.uri.queryParameters['sectionSlug'],
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.carsActivities,
          name: 'carsActivities',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const AutomotiveBuyerShellPage(
                  initialTabId: SectionNavigationRegistry.ordersTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.carsMap,
          name: 'carsMap',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const AutomotiveBuyerShellPage(
                  initialTabId: SectionNavigationRegistry.mapTabId,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.carsGarage,
          name: 'carsMyGarage',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const MyGaragePage(),
              ),
        ),
        GoRoute(
          path: RouteNames.carsCompare,
          name: 'carsCompare',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const AutomotiveComparisonPage(),
              ),
        ),
        GoRoute(
          path: '/cars/garage/:vehicleId',
          name: 'carsVehicleProfile',
          pageBuilder: (context, state) {
            final vehicleId = state.pathParameters['vehicleId'] ?? '';
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              child: VehicleProfileAndHistoryPage(vehicleId: vehicleId),
            );
          },
        ),
        GoRoute(
          path: '/cars/maintenance-requests',
          name: 'carsMaintenanceQuotations',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const MaintenanceQuotationsPage(),
              ),
        ),
        GoRoute(
          path: '/cars/work-orders',
          name: 'carsRepairWorkOrders',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const RepairWorkOrdersPage(),
              ),
        ),
        GoRoute(
          path: '/cars/catalog',
          name: 'carsCatalog',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: AutomotiveCatalogPage(
                  initialBrand: state.uri.queryParameters['brand'],
                  initialCategory: state.uri.queryParameters['category'],
                  initialMode: state.uri.queryParameters['mode'] ?? 'all',
                  title: state.uri.queryParameters['title'],
                ),
              ),
        ),
        GoRoute(
          path: '/cars/favorites',
          name: 'carsFavorites',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const AutomotiveFavoritesPage(),
              ),
        ),
        GoRoute(
          path: '/cars/compare-detail',
          name: 'carsCompareDetail',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const AutomotiveComparisonPage(),
              ),
        ),
        GoRoute(
          path: '/cars/history',
          name: 'carsHistory',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const AutomotiveHistoryPage(),
              ),
        ),
        GoRoute(
          path: '/cars/conversations',
          name: 'carsConversations',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const AutomotiveConversationsPage(),
              ),
        ),
        GoRoute(
          path: '/cars/inquiries',
          name: 'carsInquiries',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const CarInquiriesPage(),
              ),
        ),
        GoRoute(
          path: '/cars/inspections',
          name: 'carsInspections',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const VehicleInspectionsPage(),
              ),
        ),
        GoRoute(
          path: '/cars/appointments',
          name: 'carsAppointments',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const VehicleAppointmentsPage(),
              ),
        ),
        GoRoute(
          path: '/cars/documents-vault',
          name: 'carsDocumentsVault',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const VehicleDocumentsVaultPage(),
              ),
        ),
        GoRoute(
          path: '/cars/warranties',
          name: 'carsWarranties',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const WarrantyAndRepairsPage(),
              ),
        ),
        GoRoute(
          path: '/cars/invoices',
          name: 'carsInvoices',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: const MaintenanceInvoicesPage(),
              ),
        ),
        GoRoute(
          path: '/cars/emergency/:serviceSlug',
          name: 'carsEmergencyRequest',
          pageBuilder: (context, state) {
            final slug = state.pathParameters['serviceSlug'] ?? 'winch-rescue';
            final label = state.uri.queryParameters['label'];
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              child: EmergencyRequestPage(
                serviceSlug: slug,
                serviceLabelAr: label,
              ),
            );
          },
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              FashionBuyerNavigationShell(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              navigatorKey: fashionBranchNavigatorKeys[0],
              routes: [
                GoRoute(
                  path: RouteNames.fashion,
                  name: RouteNames.fashionName,
                  pageBuilder: (context, state) =>
                      AppPageTransitions.buildCinematicPage(
                        context: context,
                        state: state,
                        child: FashionAccessoriesHomePage(
                          embeddedInShell: true,
                          onOpenDrawer: () =>
                              FashionBuyerShellScope.openDrawerOf(context),
                        ),
                      ),
                  routes: [
                    GoRoute(
                      path: 'favorites',
                      name: RouteNames.fashionFavoritesName,
                      pageBuilder: (context, state) =>
                          AppPageTransitions.buildCinematicPage(
                            context: context,
                            state: state,
                            child: const FavoritesScreen(
                              scope: CategoryScope.fashion,
                              showSectionBottomNav: false,
                            ),
                          ),
                    ),
                    GoRoute(
                      path: 'sizes',
                      name: 'fashionMySizes',
                      pageBuilder: (context, state) =>
                          AppPageTransitions.buildCinematicPage(
                            context: context,
                            state: state,
                            child: MySizesAndPreferencesPage(
                              initialTab:
                                  state.uri.queryParameters['tab'] ==
                                      'preferences'
                                  ? 1
                                  : 0,
                            ),
                          ),
                    ),
                    GoRoute(
                      path: 'wishlists',
                      name: 'fashionWishlists',
                      pageBuilder: (context, state) =>
                          AppPageTransitions.buildCinematicPage(
                            context: context,
                            state: state,
                            child: FashionWishlistsPage(
                              initialTab:
                                  state.uri.queryParameters['tab'] == 'viewed'
                                  ? 1
                                  : 0,
                            ),
                          ),
                    ),
                    GoRoute(
                      path: 'following',
                      name: 'fashionFollowingStores',
                      pageBuilder: (context, state) =>
                          AppPageTransitions.buildCinematicPage(
                            context: context,
                            state: state,
                            child: const FashionFollowingStoresPage(),
                          ),
                    ),
                    GoRoute(
                      path: 'returns',
                      name: 'fashionReturns',
                      pageBuilder: (context, state) =>
                          AppPageTransitions.buildCinematicPage(
                            context: context,
                            state: state,
                            child: const FashionReturnsPage(),
                          ),
                    ),
                    GoRoute(
                      path: 'coupons',
                      name: 'fashionCoupons',
                      pageBuilder: (context, state) =>
                          AppPageTransitions.buildCinematicPage(
                            context: context,
                            state: state,
                            child: const FashionCouponsPage(),
                          ),
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              navigatorKey: fashionBranchNavigatorKeys[1],
              routes: [
                GoRoute(
                  path: RouteNames.fashionReels,
                  name: RouteNames.fashionReelsName,
                  pageBuilder: (context, state) =>
                      AppPageTransitions.buildCinematicPage(
                        context: context,
                        state: state,
                        child: VideoToursReelsPage(
                          initialScope: 'section',
                          initialSectionSlug: 'fashion',
                          embeddedInFashionShell: true,
                          lockSectionFilter: true,
                          onOpenDrawer: () =>
                              FashionBuyerShellScope.openDrawerOf(context),
                        ),
                      ),
                ),
              ],
            ),
            StatefulShellBranch(
              navigatorKey: fashionBranchNavigatorKeys[2],
              routes: [
                GoRoute(
                  path: RouteNames.fashionCart,
                  name: RouteNames.fashionCartName,
                  pageBuilder: (context, state) =>
                      AppPageTransitions.buildCinematicPage(
                        context: context,
                        state: state,
                        child: const FashionCartPage(),
                      ),
                ),
              ],
            ),
            StatefulShellBranch(
              navigatorKey: fashionBranchNavigatorKeys[3],
              routes: [
                GoRoute(
                  path: RouteNames.fashionMap,
                  name: RouteNames.fashionMapName,
                  pageBuilder: (context, state) =>
                      AppPageTransitions.buildCinematicPage(
                        context: context,
                        state: state,
                        child: const CategoryMapPage(
                          categorySlug: MapCategoryRegistry.fashionSlug,
                          showBottomNavigation: false,
                        ),
                      ),
                ),
              ],
            ),
            StatefulShellBranch(
              navigatorKey: fashionBranchNavigatorKeys[4],
              routes: [
                GoRoute(
                  path: RouteNames.fashionOrders,
                  name: RouteNames.fashionOrdersName,
                  pageBuilder: (context, state) =>
                      AppPageTransitions.buildCinematicPage(
                        context: context,
                        state: state,
                        child: MyOrdersScreen(
                          categorySlug: 'fashion',
                          onOpenTransactions: () => context.go(
                            '${RouteNames.buyerTransactionCenter}?section=fashion',
                          ),
                          onOpenDrawer: () =>
                              FashionBuyerShellScope.openDrawerOf(context),
                        ),
                      ),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: RouteNames.search,
          name: RouteNames.searchName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                child: SearchScreen(
                  initialOpenFilters:
                      state.uri.queryParameters['filters'] == '1',
                  initialCategorySlug:
                      state.uri.queryParameters['categorySlug'],
                  initialCategoryId: state.uri.queryParameters['categoryId'],
                  lockRootCategory:
                      state.uri.queryParameters['lockCategory'] == '1',
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.editAccount,
          name: RouteNames.editAccountName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const EditAccountPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.chatSettings,
          name: RouteNames.chatSettingsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const ChatSettingsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.conversationChat,
          name: RouteNames.conversationChatName,
          pageBuilder: (context, state) {
            final id = state.pathParameters['id'] ?? '';
            final extra = state.extra;
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: ConversationChatPage(
                conversationId: id,
                initialConversation: extra is ConversationEntity ? extra : null,
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.globalNotifications,
          name: RouteNames.globalNotificationsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.verticalLift,
                child: const NotificationsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.realEstateFavorites,
          name: RouteNames.realEstateFavoritesName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const FavoritesScreen(
                  key: ValueKey<String>('real_estate_scoped_favorites'),
                  scope: CategoryScope.realEstate,
                  showSectionBottomNav: true,
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.realEstateOrders,
          name: RouteNames.realEstateOrdersName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const MyPropertyRequestsPage(
                  key: ValueKey<String>('real_estate_scoped_orders'),
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.scopedSectionFavorites,
          name: RouteNames.scopedSectionFavoritesName,
          pageBuilder: (context, state) {
            final slug = state.pathParameters['categorySlug'];
            final scope = CategoryScope.fromSlug(slug);
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: FavoritesScreen(
                key: ValueKey<String>('scoped_favorites_${scope.categorySlug}'),
                scope: scope,
                showSectionBottomNav: scope.isScoped,
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.scopedSectionOrders,
          name: RouteNames.scopedSectionOrdersName,
          pageBuilder: (context, state) {
            final slug = state.pathParameters['categorySlug'];
            final scope = CategoryScope.fromSlug(slug);
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: RealEstateOrdersPage(
                key: ValueKey<String>('scoped_orders_${scope.categorySlug}'),
                scope: scope,
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.realEstateMap,
          name: RouteNames.realEstateMapName,
          pageBuilder: (context, state) {
            final extra = state.extra;
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.verticalLift,
              child: RealEstateMapPage(
                focusedProperty: extra is ListingItem ? extra : null,
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.activePreviews,
          name: RouteNames.activePreviewsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const ActivePreviewsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.previewRoute,
          name: RouteNames.previewRouteName,
          pageBuilder: (context, state) {
            final extra = state.extra;
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.verticalLift,
              child: PreviewRoutePage(
                booking: extra is BookingEntity ? extra : null,
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.requestInspection,
          name: RouteNames.requestInspectionName,
          pageBuilder: (context, state) {
            final extra = state.extra;
            final args = extra is RequestInspectionArgs
                ? extra
                : const RequestInspectionArgs(
                    title: 'معاينة عقارية',
                    location: '',
                    sellerName: 'المعلن',
                  );
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: RequestInspectionPage(args: args),
            );
          },
        ),
        GoRoute(
          path: RouteNames.inspectionSuccess,
          name: RouteNames.inspectionSuccessName,
          pageBuilder: (context, state) {
            final extra = state.extra;
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.reveal,
              child: InspectionRequestSuccessPage(
                args: extra is InspectionSuccessArgs ? extra : null,
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.liveViewings,
          pageBuilder: (context, state) {
            final propertyId = state.uri.queryParameters['propertyId'];
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: LivePropertyViewingsPage(initialPropertyId: propertyId),
            );
          },
        ),
        GoRoute(
          path: RouteNames.createLiveViewing,
          pageBuilder: (context, state) {
            final propertyId = state.uri.queryParameters['propertyId'];
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: CreateEditViewingPage(preselectedPropertyId: propertyId),
            );
          },
        ),
        GoRoute(
          path: RouteNames.myLiveViewingBookings,
          pageBuilder: (context, state) {
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: const MyViewingBookingsPage(),
            );
          },
        ),
        GoRoute(
          path: RouteNames.editLiveViewing,
          pageBuilder: (context, state) {
            final extra = state.extra;
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: CreateEditViewingPage(
                existingViewing: extra is PropertyViewingEntity ? extra : null,
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.liveViewingDetail,
          pageBuilder: (context, state) {
            final viewingId = state.pathParameters['id'] ?? '';
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: ViewingDetailsPage(viewingId: viewingId),
            );
          },
        ),
        GoRoute(
          path: RouteNames.categoryMap,
          name: RouteNames.categoryMapName,
          pageBuilder: (context, state) {
            final slug = state.pathParameters['categorySlug'] ?? 'real-estate';
            final extra = state.extra;
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.reveal,
              child: CategoryMapPage(
                categorySlug: slug,
                focusedListing: extra is ListingItem ? extra : null,
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.categoryLanding,
          pageBuilder: (context, state) {
            final idOrSlug = state.pathParameters['id'] ?? 'home-appliances';
            final fallbackTitle = state.extra is String
                ? state.extra as String
                : null;
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: CategoryLandingPage(
                categoryIdOrSlug: idOrSlug,
                fallbackTitle: fallbackTitle,
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.sectionCategories,
          name: RouteNames.sectionCategoriesName,
          pageBuilder: (context, state) {
            final slug =
                state.pathParameters['categorySlug'] ?? 'building-materials';
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: SectionCategoriesPage(categorySlug: slug),
            );
          },
        ),
        GoRoute(
          path: RouteNames.sellerSettings,
          name: 'seller_settings',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const SellerSettingsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.sellerSettingsBusinessProfile,
          name: 'seller_settings_business_profile',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const BusinessProfilePage(),
              ),
        ),
        GoRoute(
          path: RouteNames.sellerSettingsPermissions,
          name: 'seller_settings_permissions',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const SellerPermissionsSettingsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.sellerSettingsNotifications,
          name: 'seller_settings_notifications',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const NotificationPreferencesPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.sellerSettingsCommunication,
          name: 'seller_settings_communication',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const CommunicationSettingsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.sellerSettingsSecurity,
          name: 'seller_settings_security',
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const SecurityPrivacyPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.businessCenter,
          name: RouteNames.businessCenterName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const BusinessCenterPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.businessActivityDetails,
          name: RouteNames.businessActivityDetailsName,
          pageBuilder: (context, state) {
            final activityId = state.pathParameters['activityId'] ?? '';
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: BusinessActivityDetailsPage(activityId: activityId),
            );
          },
        ),
        GoRoute(
          path: RouteNames.myMemberships,
          name: RouteNames.myMembershipsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const MyMembershipsHubPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.sectionOnboarding,
          name: RouteNames.sectionOnboardingName,
          pageBuilder: (context, state) {
            final slug = state.pathParameters['sectionSlug'] ?? 'real-estate';
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: SectionOnboardingPage(sectionSlug: slug),
            );
          },
        ),
        GoRoute(
          path: RouteNames.sellerManagement,
          name: RouteNames.sellerManagementName,
          pageBuilder: (context, state) {
            final slug = state.pathParameters['categorySlug'] ?? 'real-estate';
            final mode = state.pathParameters['mode'] ?? 'listings';
            final tabParam = state.uri.queryParameters['tab'];
            final initialTabIndex = tabParam == 'incoming' ? 1 : 0;
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              child: SellerManagementPage(
                categorySlug: slug,
                mode: mode,
                initialTabIndex: initialTabIndex,
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.realEstateGallery,
          name: RouteNames.realEstateGalleryName,
          pageBuilder: (context, state) {
            final id = state.pathParameters['id'] ?? '';
            final extra = state.extra;
            final args = extra is PhotoGalleryArgs ? extra : null;
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.reveal,
              child: PhotoGalleryPage(
                listingId: id,
                initialListing: args?.listing,
                initialIndex: args?.initialIndex ?? 0,
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.sellerPublicProfile,
          name: RouteNames.sellerPublicProfileName,
          pageBuilder: (context, state) {
            final sellerId = state.pathParameters['sellerId'] ?? '';
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: SellerPublicProfilePage(sellerId: sellerId),
            );
          },
        ),
        GoRoute(
          path: '/reels',
          name: 'globalReels',
          pageBuilder: (context, state) {
            final initialIdx =
                int.tryParse(state.uri.queryParameters['index'] ?? '') ?? 0;
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.reveal,
              child: VideoToursReelsPage(
                initialIndex: initialIdx,
                initialScope: state.uri.queryParameters['scope'],
                initialSectionSlug: state.uri.queryParameters['sectionSlug'],
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.realEstateReels,
          name: RouteNames.realEstateReelsName,
          pageBuilder: (context, state) {
            final initialIdx =
                int.tryParse(state.uri.queryParameters['index'] ?? '') ?? 0;
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.reveal,
              child: VideoToursReelsPage(
                initialIndex: initialIdx,
                initialScope: 'section',
                initialSectionSlug: 'real-estate',
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.realEstateExplore,
          name: RouteNames.realEstateExploreName,
          pageBuilder: (context, state) {
            final extra = state.extra;
            final initialTab = RealEstateExploreTab.fromQuery(
              state.uri.queryParameters['tab'],
            );
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: RealEstateExplorePage(
                initialTab: initialTab,
                initialReels: extra is List<ReelItemEntity> ? extra : null,
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.realEstateDetail,
          name: RouteNames.realEstateDetailName,
          pageBuilder: (context, state) {
            final id = state.uri.queryParameters['id'] ?? '';
            final extra = state.extra;
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: RealEstateDetailsPage(
                listingId: id,
                preloadedItem: extra is ListingItem ? extra : null,
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.welcome,
          name: RouteNames.welcomeName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.reveal,
                child: const WelcomeScreenPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.onboarding,
          name: RouteNames.onboardingName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.reveal,
                child: const OnboardingPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.signUp,
          name: RouteNames.signUpName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.reveal,
                child: SignUpPage(
                  redirectTo: state.uri.queryParameters['redirect'],
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.login,
          name: RouteNames.loginName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.reveal,
                child: LoginPage(
                  redirectTo: state.uri.queryParameters['redirect'],
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.otpVerification,
          name: RouteNames.otpVerificationName,
          pageBuilder: (context, state) {
            final extra = state.extra;
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.reveal,
              child: OtpVerificationPage(
                authContext: extra is PendingAuthContext ? extra : null,
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.verificationSuccess,
          name: RouteNames.verificationSuccessName,
          pageBuilder: (context, state) {
            final extra = state.extra;
            final page = extra is VerificationSuccessArgs
                ? VerificationSuccessPage(
                    session: extra.session,
                    redirectTo: extra.redirectTo,
                  )
                : VerificationSuccessPage(
                    session: extra is AuthSession ? extra : null,
                  );
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.reveal,
              child: page,
            );
          },
        ),
        GoRoute(
          path: RouteNames.accountBlocked,
          name: RouteNames.accountBlockedName,
          pageBuilder: (context, state) {
            final extra = state.extra;
            final args = extra is AccountBlockedArgs
                ? extra
                : const AccountBlockedArgs(
                    status: BlockedAccountStatus.suspended,
                  );
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.reveal,
              child: AccountBlockedPage(args: args),
            );
          },
        ),
        GoRoute(
          path: RouteNames.terms,
          name: RouteNames.termsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.verticalLift,
                child: const TermsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.privacy,
          name: RouteNames.privacyName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.verticalLift,
                child: const PrivacyPolicyPage(),
              ),
        ),
        // Complete Settings, Requests & Support Center Routes
        GoRoute(
          path: RouteNames.settings,
          name: RouteNames.settingsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const SettingsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.accountSettings,
          name: RouteNames.accountSettingsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const AccountSettingsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.accountSecurity,
          name: RouteNames.accountSecurityName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const AccountSecurityPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.activeSessions,
          name: RouteNames.activeSessionsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const ActiveSessionsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.languageSettings,
          name: RouteNames.languageSettingsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const LanguageSettingsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.appearanceSettings,
          name: RouteNames.appearanceSettingsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const AppearanceSettingsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.notificationSettings,
          name: RouteNames.notificationSettingsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const NotificationSettingsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.deleteAccount,
          name: RouteNames.deleteAccountName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const DeleteAccountPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.myRequests,
          name: RouteNames.myRequestsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const MyRequestsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.inspectionAppointments,
          name: RouteNames.inspectionAppointmentsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const MyPropertyViewingsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.helpCenter,
          name: RouteNames.helpCenterName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const HelpCenterPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.supportFaq,
          name: RouteNames.supportFaqName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: FaqPage(
                  initialCategory: state.uri.queryParameters['category'],
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.submitComplaint,
          name: RouteNames.submitComplaintName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: SubmitComplaintPage(
                  initialListingId: state.uri.queryParameters['listingId'],
                  initialUserId: state.uri.queryParameters['userId'],
                  initialConversationId:
                      state.uri.queryParameters['conversationId'],
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.reportTechnicalProblem,
          name: RouteNames.reportTechnicalProblemName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const ReportTechnicalProblemPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.mySupportRequests,
          name: RouteNames.mySupportRequestsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const MySupportRequestsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.supportRequestDetails,
          name: RouteNames.supportRequestDetailsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: SupportRequestDetailsPage(
                  ticketId: state.pathParameters['id'] ?? '',
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.supportTicket,
          name: RouteNames.supportTicketName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: SupportTicketPage(
                  initialCategory:
                      state.uri.queryParameters['category'] ?? 'general',
                  initialListingId: state.uri.queryParameters['listingId'],
                ),
              ),
        ),
        // Seller Verification & Business Upgrade Routes
        GoRoute(
          path: RouteNames.sellerVerification,
          name: RouteNames.sellerVerificationName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const SellerVerificationWizardPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.sellerVerificationType,
          name: RouteNames.sellerVerificationTypeName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const SellerTypeSelectionPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.sellerVerificationInfo,
          name: RouteNames.sellerVerificationInfoName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const SellerInformationFormPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.sellerVerificationRequirements,
          name: RouteNames.sellerVerificationRequirementsName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const DocumentRequirementsPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.sellerVerificationUpload,
          name: RouteNames.sellerVerificationUploadName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const DocumentUploadPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.sellerVerificationReview,
          name: RouteNames.sellerVerificationReviewName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const VerificationReviewPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.sellerVerificationSuccess,
          name: RouteNames.sellerVerificationSuccessName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.reveal,
                child: const SubmissionSuccessPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.sellerVerificationTracking,
          name: RouteNames.sellerVerificationTrackingName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const VerificationTrackingPage(),
              ),
        ),
        GoRoute(
          path: RouteNames.sellerVerificationProfile,
          name: RouteNames.sellerVerificationProfileName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const VerifiedSellerProfilePage(),
              ),
        ),
        GoRoute(
          path: RouteNames.sellerVerificationUpgrade,
          name: RouteNames.sellerVerificationUpgradeName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const BusinessUpgradePage(),
              ),
        ),
        GoRoute(
          path: RouteNames.compare,
          name: RouteNames.compareName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: const ProductComparisonScreen(),
              ),
        ),
        GoRoute(
          path: RouteNames.realEstateDevelopers,
          builder: (context, state) => const RealEstateDevelopersScreen(),
        ),
        GoRoute(
          path: RouteNames.realEstateRecentlyViewed,
          builder: (context, state) => const RecentlyViewedPropertiesScreen(),
        ),
        GoRoute(
          path: RouteNames.realEstateContracts,
          builder: (context, state) => const ContractsAndDocumentsScreen(),
        ),
        GoRoute(
          path: RouteNames.realEstateTransactions,
          builder: (context, state) => const RealEstateTransactionsScreen(),
        ),
        GoRoute(
          path: RouteNames.realEstateSupport,
          builder: (context, state) => const RealEstateSupportScreen(),
        ),
        GoRoute(
          path: RouteNames.buyerTransactionCenter,
          name: RouteNames.buyerTransactionCenterName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: BuyerTransactionCenterScreen(
                  initialSectionSlug: state.uri.queryParameters['section'],
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.sellerTransactionCenter,
          name: RouteNames.sellerTransactionCenterName,
          pageBuilder: (context, state) =>
              AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: SellerTransactionCenterScreen(
                  sectionSlug: state.uri.queryParameters['section'],
                ),
              ),
        ),
        GoRoute(
          path: RouteNames.requestOffers,
          name: RouteNames.requestOffersName,
          pageBuilder: (context, state) {
            final extra = state.extra;
            if (extra is BuyerRequestEntity) {
              return AppPageTransitions.buildCinematicPage(
                context: context,
                state: state,
                style: CinematicTransitionStyle.glide,
                child: RequestOffersScreen(request: extra),
              );
            }
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: const BuyerTransactionCenterScreen(),
            );
          },
        ),
        GoRoute(
          path: RouteNames.transactionDetail,
          name: RouteNames.transactionDetailName,
          pageBuilder: (context, state) {
            final id = state.pathParameters['transactionId'] ?? '';
            final q = state.uri.queryParameters;
            return AppPageTransitions.buildCinematicPage(
              context: context,
              state: state,
              style: CinematicTransitionStyle.glide,
              child: TransactionDetailScreen(
                transactionId: id,
                sectionSlug: q['section'] ?? 'home-appliances',
                currentStepKey: q['step'] ?? 'INITIATED',
                mainStatus: q['status'] ?? 'OPEN',
                fulfillmentId: q['fulfillmentId'],
              ),
            );
          },
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        appBar: AppBar(title: const Text('الصفحة غير موجودة')),
        body: Center(child: Text('404 - المسار غير موجود: ${state.uri}')),
      ),
    );
  }
}
