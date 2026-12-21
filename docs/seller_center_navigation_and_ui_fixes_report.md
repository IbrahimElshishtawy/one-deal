# Deal One — Seller Center Navigation & UI Bug Fix Report

**Date:** 2026-12-21  
**Scope:** Flutter Seller Mode only (zero Backend/API changes, Buyer Mode preserved).

| Issue | Root Cause | File Modified | Fix Applied |
| --- | --- | --- | --- |
| **Chat last conversation hidden & Unread chip contrast** | `ListView.separated` used fixed `EdgeInsets.all(16)` without `safeScrollBottomPadding`, and `FilterChip` had no Dark Mode selected colors. | `seller_chat_tab.dart` | Applied `DealOneBottomNavTokens.safeScrollBottomPadding(context)` + calm `#F59E0B` (16% tint + border) for selected Unread chip. |
| **AppBar Search icon jumping to Buyer Home** | `seller_center_buyer_mode_button` used `Icons.person_search_outlined` (looked like search) and navigated to Buyer Home. | `seller_center_page.dart` | Changed Buyer Mode switch icon to `Icons.swap_horiz_rounded` and added dedicated `Icons.search_rounded` that opens Seller Properties (`_navIndex = 1`) in Seller Mode. |
| **Seller Settings icons low contrast in Dark Mode** | Leading icon tiles used `DealOneTokens.navy` (`#0F172A`) on dark card surfaces. | `seller_settings_page.dart` | Mapped `DealOneTokens.navy` icon tiles to `#F59E0B` (18% tint) in Dark Mode while keeping all icons and actions intact. |
| **My Ads header clutter** | `SellerListingsHeaderWidget` rendered duplicate `إعلان جديد`, Bulk Select, and Refresh buttons. | `seller_listings_header_widget.dart` | Removed those 3 buttons from the header only (keeping create-listing routes and `+` FAB intact) and updated count badge to `#F59E0B` tint. |
| **Status filter selected color** | `ChoiceChip` used dark `DealOneTokens.navy` as `selectedColor`. | `listing_status_filter_widget.dart` | Switched to calm `#F59E0B` (16% tint + border + text, `showCheckmark: false`). |
| **Filter Bottom Sheet behind Floating Bottom Nav** | `showModalBottomSheet` omitted `useRootNavigator: true`, opening inside the nested branch behind the Shell's floating bar. | `listing_category_filter_widget.dart` | Added `useRootNavigator: true` and `useSafeArea: true` so the filter sheet cleanly covers/hides the floating bar while open and restores it on close/apply with zero layout jump. |

## Verification
- `flutter analyze` on all 6 modified files: **0 issues**.
- `flutter test` (`seller_center_test.dart`, `seller_settings_test.dart`, `my_ads_management_test.dart`): **All tests passed**.
- **Remaining Issues**: None.
