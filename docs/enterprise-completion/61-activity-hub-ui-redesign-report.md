# 61 — Activity Hub UI/UX Redesign Report (Compact Action-First Layout)

## 1. Existing Implementation Audit

Before modifying any files, the existing Flutter Activity Hub implementation under `deal one app/lib/features/activity_hub/` and its connected features was audited:

| Area | Pre-Redesign Implementation | Issues Identified |
| --- | --- | --- |
| **Screen & Routing** | `ActivityHubPage` mounted in `app_router.dart` under Shell Branch 1 (`/favorites`, `isFavoritesOnly: true`) and Shell Branch 2 (`/activity-hub`, query `tab`, `category`). | Rendered a duplicated `ActivitySummarySection` stats strip above an oversized pill-style `ActivityHubTabBar`. |
| **Header** | `ActivityHubHeader` always rendered a `44×44` back button, title `"مركز النشاط والتجارة"`, and a descriptive subtitle. | Unnecessary back button when opened from Bottom Navigation; no Buyer/Seller switch despite backend seller roles (`AccountCapabilities`, `BookingsRepositoryImpl(role: 'provider')`, `RfqRepositoryImpl(scope: 'open_for_suppliers')`, `sellerPurchaseRequestsProvider`, `sellerOrdersNotifierProvider`). |
| **Tabs** | `ActivityHubTabBar` used heavy pill containers with icons and listed 5 tabs (`cart`, `bookings`, `rfq`, `favorites`, `purchaseRequests`) while Favorites already had its own Bottom Navigation branch. | Duplicated summary counts; visually heavy pills; tab order did not match the core 4-tab marketplace flow. |
| **Search & Filters** | `ActivitySearchBar` had no status filter control; Bookings showed all 3 categories even when empty; Cart had no category chips; RFQs and Negotiations had no status filter. | No unified status filtering (Active / Completed / Cancelled); irrelevant empty categories shown on Bookings. |
| **Cards & Empty States** | Oversized cards and `AppEmptyState` with large padded circular icon containers; `BuyerPurchaseRequestsView` did not support search, status filtering, or Seller mode switching. | High vertical bloat; `buyerPurchaseRequestsProvider` also watched `purchaseRequestsRepositoryProvider` unconditionally before checking `session.isAuthenticated`, causing unauthenticated widget tests to throw `UnimplementedError: appConfigProvider must be overridden`. |

---

## 2. Files Created & Modified

### Created
- `deal one app/lib/features/activity_hub/presentation/theme/activity_hub_theme.dart` — Compact Action-First Dark Mode design tokens (`#0D0D0F` background, `#16161A` card surface, `#1C1C21` input surface, `#F5F5F7` primary text, `#92929A` secondary text, `white @ 6%` subtle borders, single Deal One brand accent `#D97706`, semantic Green/Orange/Red status colors).
- `deal one app/lib/features/activity_hub/presentation/widgets/negotiations/negotiations_tab_view.dart` — Compact Negotiations & Purchase Requests tab view supporting both Buyer (`buyerPurchaseRequestsProvider`) and Seller (`sellerPurchaseRequestsProvider`) modes, search, status filtering, listing navigation, chat navigation, and Buyer/Seller actions.

### Modified
- `deal one app/lib/features/activity_hub/domain/entities/activity_hub_tab.dart` — Added `ActivityHubRoleMode`, `ActivityStatusFilter`, `ActivityHubTab.hubTabs`, and query aliases (`negotiations`, `reservations`, `price_requests`, `quotations`).
- `deal one app/lib/features/activity_hub/application/providers/activity_hub_provider.dart` — Added `canAccessSellerActivityProvider` (backed by `accountCapabilitiesProvider`), `effectiveActivityRoleProvider`, `roleMode`, `statusFilter`, `selectedCartSector`, `resetFilters()`, and role-aware `activityHubSummaryProvider` with `negotiationsCount`.
- `deal one app/lib/features/activity_hub/application/providers/bookings_provider.dart` — Added `sellerBookingsProvider` (`role: 'provider'`, auto-disposed so zero extra requests occur in Buyer mode).
- `deal one app/lib/features/activity_hub/application/providers/rfq_provider.dart` — Added `sellerRfqProvider` (`scope: 'open_for_suppliers'`, auto-disposed).
- `deal one app/lib/features/purchase_requests/application/providers/purchase_requests_providers.dart` — Guarded unauthenticated sessions before reading `purchaseRequestsRepositoryProvider` to prevent guest crashes and unauthorized API calls.
- `deal one app/lib/features/activity_hub/presentation/utils/activity_hub_l10n.dart` — Added localized labels for `"مركز النشاط"`, Buyer/Seller segments, search placeholder `"ابحث برقم الطلب أو المنتج..."`, status filters, compact category labels (`الكل`, `مواد البناء`, `السيارات`, `العقارات`, `الخدمات`, `الأجهزة`, `الأزياء`), and chat/empty-state labels.
- `deal one app/lib/features/activity_hub/presentation/pages/activity_hub_page.dart` — Removed `ActivitySummarySection`, applied `ActivityHubTheme.backgroundOf(context)`, wired Buyer/Seller role switching, 4-tab underline bar, search + status filter sheet, and `NegotiationsTabView`.
- `deal one app/lib/features/activity_hub/presentation/widgets/activity_hub_header.dart` — Compact single-row header with `"مركز النشاط"`, Buyer/Seller segmented switch (hidden when user lacks seller permissions), back button hidden inside Bottom Navigation shell, and no subtitle.
- `deal one app/lib/features/activity_hub/presentation/widgets/activity_hub_tab_bar.dart` — Compact horizontally scrollable underline tab bar for Cart, Price Requests, Reservations, and Negotiations with live count badges and RTL support.
- `deal one app/lib/features/activity_hub/presentation/widgets/activity_search_bar.dart` — Compact 40px search field with `"ابحث برقم الطلب أو المنتج..."` placeholder and status filter button + bottom sheet (All / Active / Completed / Cancelled).
- `deal one app/lib/features/activity_hub/presentation/widgets/activity_filter_bar.dart` — Compact 34px horizontal category chip row.
- `deal one app/lib/features/activity_hub/presentation/widgets/shared/activity_empty_widget.dart` — Compact contextual empty state (~48px icon, short title, one concise sentence, one CTA).
- `deal one app/lib/features/activity_hub/presentation/widgets/shared/activity_action_button.dart` — Compact 36px action buttons aligned with Deal One accent and subtle dark borders.
- `deal one app/lib/features/activity_hub/presentation/widgets/cart/cart_empty_state.dart` — Updated copy (`"السلة فارغة"` / `"ابدأ بإضافة المنتجات التي تحتاجها."` / CTA `"تصفح المنتجات"`) + filtered empty state.
- `deal one app/lib/features/activity_hub/presentation/widgets/cart/cart_item_card.dart` — Compact card hierarchy (category • `#ref` header, 58px thumbnail, price + quantity stepper, Save/Chat/Remove footer).
- `deal one app/lib/features/activity_hub/presentation/widgets/cart/cart_item_image.dart` — Aligned fallback surface and icon color with `ActivityHubTheme`.
- `deal one app/lib/features/activity_hub/presentation/widgets/cart/cart_price_summary.dart` — Compact single-row checkout/contact summary footer.
- `deal one app/lib/features/activity_hub/presentation/widgets/cart/cart_tab_view.dart` — Added dynamic category chips (only categories present in loaded cart items) and Seller mode incoming orders view (`sellerOrdersNotifierProvider`).
- `deal one app/lib/features/activity_hub/presentation/widgets/rfq/rfq_empty_state.dart` — Updated copy (`"لا توجد طلبات تسعير حالياً"` / CTA `"اطلب عرض سعر"`) + Seller/filtered variants.
- `deal one app/lib/features/activity_hub/presentation/widgets/rfq/rfq_status_badge.dart` — Semantic status pill (Green/Orange/Red/Muted).
- `deal one app/lib/features/activity_hub/presentation/widgets/rfq/rfq_request_card.dart` — Compact card with `مواد البناء • #ref` header, supplier count, real computed lowest quotation price, Compare Quotations primary action, and Chat secondary action.
- `deal one app/lib/features/activity_hub/presentation/widgets/rfq/rfq_quotation_card.dart` — Compact dark-surface quotation comparison card.
- `deal one app/lib/features/activity_hub/presentation/widgets/rfq/rfq_tab_view.dart` — Wired Buyer vs Seller RFQ providers, search, and status filter.
- `deal one app/lib/features/activity_hub/presentation/widgets/bookings/booking_empty_state.dart` — Updated copy (`"لا توجد حجوزات حالياً"` / CTA `"استكشف الخدمات"`) + Seller/filtered variants.
- `deal one app/lib/features/activity_hub/presentation/widgets/bookings/booking_status_badge.dart` — Semantic status pill (Green/Orange/Red/Muted).
- `deal one app/lib/features/activity_hub/presentation/widgets/bookings/booking_card.dart` — Compact card with category • `#ref` header, 52px thumbnail, schedule/address/price, View Listing / Chat / Cancel footer.
- `deal one app/lib/features/activity_hub/presentation/widgets/bookings/bookings_tab_view.dart` — Wired Buyer vs Seller booking providers, dynamic present-only category chips, search, and status filter.
- `deal one app/test/features/activity_hub/activity_hub_widget_test.dart` — Updated and expanded widget, interaction, Buyer/Seller switching, search/status/category filtering, RTL, and responsive tests.

---

## 3. Components Redesigned

1. **Compact Header (`ActivityHubHeader`)**: Single-row layout, `"مركز النشاط"`, permission-gated Buyer/Seller segmented switch, back button omitted inside Bottom Navigation shell, subtitle removed.
2. **Unified Underline Tab Bar (`ActivityHubTabBar`)**: Replaced duplicated stats row (`ActivitySummarySection`) and oversized pill tabs with one compact scrollable underline tab bar (`Cart`, `Price Requests`, `Reservations`, `Negotiations`) with live role-aware count badges.
3. **Search & Status Filter Row (`ActivitySearchBar`)**: Compact 40px search bar (`"ابحث برقم الطلب أو المنتج..."`) paired with a status filter button and modal sheet (`All`, `Active`, `Completed`, `Cancelled`).
4. **Dynamic Category Chips (`ActivityFilterBar`)**: Rendered only when the active tab supports product categories and has matching items in loaded data; irrelevant/empty categories are omitted.
5. **Domain-Specific Compact Activity Cards**: Separate compact card layouts for Cart, Price Requests (with dynamically computed lowest quotation), Reservations, and Negotiations (Buyer & Seller actions), each preserving real model properties and actions including Chat navigation.
6. **Compact Contextual Empty States**: 48px icons, concise copy, valid route CTAs (`RouteNames.root`, `RouteNames.homeServices`, `RfqCreateSheet.show`).

---

## 4. Screenshots

Headless Linux CLI environment (no attached Android emulator/device for live UI screenshots). Visual & layout integrity was verified programmatically via Flutter widget tests across 4 screen sizes (`320×568`, `360×780`, `412×915`, `1024×1366`) in Arabic RTL + Dark Mode with zero `RenderFlex` overflow exceptions.

---

## 5. Tests Executed & Exact Results

| Command | Result | Details |
| --- | --- | --- |
| `flutter analyze lib/features/activity_hub lib/features/purchase_requests/application/providers/purchase_requests_providers.dart test/features/activity_hub/activity_hub_widget_test.dart` | **PASS (exit 0)** | `No issues found! (ran in 1.9s)` |
| `flutter test test/features/activity_hub/` | **PASS (19/19)** | Unit tests (cart summary, DTO mapping, sector slug resolution, favorites filtering) + Widget tests (4 unified tabs in Arabic RTL Dark Mode, Buyer/Seller switching with real data changes, search by reference # + status filter, cart category chips + qty + remove confirmation, BookingCard, RfqRequestCard lowest quote & comparison, Negotiations Buyer/Seller cards, responsive matrix `320×568` / `360×780` / `412×915` / `1024×1366`). |
| `flutter test test/features/orders/orders_routing_and_actions_test.dart test/core/routing/app_page_transitions_test.dart` | **PASS (5/5)** | Verified order routing guards, SellerOrdersScreen, and GoRouter page transitions remain unaffected. |
| `flutter test test/core/navigation/deal_one_bottom_navigation_test.dart test/core/navigation/persistent_navigation_stack_test.dart` | **Pre-existing failure (unrelated)** | Failed on pre-existing bottom-nav slot order expectation (`Expected ['favorites', 'orders', 'home', 'profile', 'menu']`, `Actual ['listings', 'orders', 'home', 'chat', 'menu']`); Bottom Navigation was not modified in this task. |

---

## 6. Remaining Issues / Notes

- **Pre-existing Bottom Navigation Tests**: `test/core/navigation/deal_one_bottom_navigation_test.dart` and `test/core/navigation/persistent_navigation_stack_test.dart` have pre-existing expectations for an older 5-slot bottom nav configuration (`favorites`/`profile` instead of `listings`/`chat`) unrelated to the Activity Hub redesign; per strict rules, Bottom Navigation was left untouched.
- **Unused Legacy Widget File**: `activity_summary_section.dart` is no longer mounted in `ActivityHubPage` (retained in repository for backward import safety without deleting files unnecessarily).
