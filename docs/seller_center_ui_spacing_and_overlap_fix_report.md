# Deal One — Seller Center UI Spacing & Overlap Fix Report

**Date:** 2026-12-21  
**Scope:** Flutter Mobile App (`deal one app/`) — Seller Center Analytics, Requests, Viewings, CRM, and Ads tabs.

---

## 1. Root Causes Identified

1. **Large Empty Gap in Analytics (`seller_analytics_tab.dart`)**:
   - The inner `GridView(shrinkWrap: true, ...)` inside `ListView` did not specify `padding: EdgeInsets.zero`. In Flutter, a `GridView` with `padding == null` automatically inherits `MediaQuery.paddingOf(context)` (top & bottom SafeArea insets), injecting a large unintended vertical gap between the KPI grid and the Activity Chart.
   - Additionally, `mainAxisExtent` was `98` instead of `105`.
2. **Bottom Navigation & `(+)` FAB Overlap in Analytics (`الأعلى أداءً`), CRM, and Ads**:
   - `DealOneNavigationShell` uses `extendBody: true` so the floating curved bottom bar + `(+)` FAB float over the body.
   - `seller_analytics_tab.dart` and `seller_crm_tab.dart` used fixed `EdgeInsets.all(AppSpacing.lg)` (16px bottom), and `seller_ads_tab.dart`'s `CustomScrollView` had `0px` bottom clearance sliver, causing the last 1–2 cards to be obscured behind the floating bar.
3. **Requests `SegmentedButton` Wrapping onto 2 Lines (`seller_center_page.dart`)**:
   - `SegmentedButton<int>` had `showSelectedIcon: true` (default), which consumed horizontal width inside the 3-segment Arabic bar (`المعاينات` | `عروض الأسعار` | `سجل الصفقات`) and forced text wrapping.
4. **Low-Contrast `مكتمل` (Completed) Badge in Dark Mode**:
   - `ViewingStatusBadgeWidget` used muted grey (`softTileBgOf` / `textSecondaryOf`) and `SellerViewingsTab` individual bookings used `DealOneTokens.navy` (`#0F172A`), making `مكتمل` hard to read on dark cards.

---

## 2. Files Modified & Old vs. New Values

| File | Old Value | New Value |
| --- | --- | --- |
| `lib/features/seller_center/presentation/widgets/seller_analytics_tab.dart` | `ListView(padding: EdgeInsets.all(16))`, `GridView(padding: null, mainAxisExtent: 98)` | `ListView(padding: EdgeInsets.fromLTRB(16, 16, 16, safeScrollBottomPadding(context)))`, `GridView(padding: EdgeInsets.zero, mainAxisExtent: 105)` |
| `lib/features/seller_center/presentation/widgets/seller_crm_tab.dart` | `ListView.separated(padding: EdgeInsets.all(16))` | `ListView.separated(padding: EdgeInsets.fromLTRB(16, 16, 16, safeScrollBottomPadding(context)))` |
| `lib/features/seller_center/presentation/widgets/seller_ads_tab.dart` | No bottom clearance sliver in `CustomScrollView` | Added `SliverToBoxAdapter(child: SizedBox(height: safeScrollBottomPadding(context)))` |
| `lib/features/seller_center/presentation/pages/seller_center_page.dart` | `SegmentedButton` default `showSelectedIcon: true`, unwrapped `Text` | `showSelectedIcon: false`, full-width `SizedBox`, `maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis` |
| `lib/features/live_viewings/presentation/widgets/viewing_status_badge_widget.dart` | `completed`: grey `softTileBgOf` / `textSecondaryOf` | `completed`: `#22C55E` text on `#22C55E` at 14% alpha |
| `lib/features/live_viewings/presentation/widgets/seller_viewings_tab.dart` | `BookingStatus.completed`: `DealOneTokens.navy` | `BookingStatus.completed`: `#22C55E` text on `#22C55E` at 14% alpha |

---

## 3. Preventing Duplicate Bottom Clearance
- `SellerCenterPage` itself applies **zero** bottom padding (and renders `bottomNavigationBar: null` inside `DealOneNavigationShellScope`).
- Each scrollable leaf tab (`SellerDashboardTab`, `SellerAnalyticsTab`, `SellerAdsTab`, `SellerViewingsTab`, `SellerPurchaseRequestsTab`, `SellerCrmTab`) is the single owner of its scroll clearance via `DealOneBottomNavTokens.safeScrollBottomPadding(context)`.

---

## 4. Verification Results
- `flutter analyze` on all 6 modified files: **0 issues**.
- `flutter test` on Seller Center, Live Viewings, and Navigation suites: **All tests passed**.
- **Unresolved Issues**: None.
