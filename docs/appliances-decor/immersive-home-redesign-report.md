# Appliances & Decor — Immersive Homepage Redesign Report

## 1. التصميم القديم (Before)
- **الهيدر**: `SliverToBoxAdapter` تقليدي (`_AppliancesHomeAppBar`) مع شريط بحث منفصل (`DealOneSearchBar`) وتصنيفات منفصلة، دون تجربة بصرية غامرة أو انكماش سلس عند التمرير.
- **المتاجر**: شريط كروت أفقية مستطيلة (`SuppliersStripSection`) يظهر لاحقاً داخل الـ feed دون تنقل مخصص لمنتجات كل متجر.
- **الفلاتر والتصنيفات**: شريط بحث أبيض/رمادي منفصل عن شريط التصنيفات الفرعية والفلاتر السريعة.

## 2. التصميم الجديد (After — Premium Dark Immersive Experience)
تمت إعادة تصميم `AppliancesDecorHomePage` فقط داخل `CustomScrollView` واحد بدون إنشاء صفحة موازية أو المساس بـ Global Navigation أو Real Estate:

1. **Immersive Hero Header (`AppliancesImmersiveHeroHeader`)**:
   - `SliverAppBar` (`pinned: true`, `stretch: true`) مع `LayoutBuilder` لحساب نسبة الانكماش (`collapseT`) بسلاسة دون Layout Jump.
   - صورة Hero تغطي عرض الشاشة بالكامل من المصادر الحقيقية المتاحة في الـ feed (`promotions` / `featured` / `latest`) مع خلفية Premium Dark متدرجة كـ fallback عند عدم توفر صورة.
   - تدرج داكن (Gradient Overlay) يضمن وضوح النصوص وStatus Bar وSafeArea.
   - شريط علوي شفاف فوق الصورة يتحول تدريجياً إلى خلفية داكنة ثابتة (`#12151B`) عند التمرير، مع الحفاظ على العنوان، محدد المحافظة، الإشعارات مع العداد، وزر القائمة (RTL).
   - محتوى تحريري (عنوان رئيسي، وصف مختصر، وزر CTA برتقالي `استكشف المنتجات`) يتلاشى تدريجياً أثناء التمرير ويمرّر الشاشة بسلاسة إلى قسم المنتجات.

2. **Story-Style Store Circles (`AppliancesStoreStoriesRail`)**:
   - قسم **"اكتشف المتاجر"** بأفاتار دائرية (عرض ثابت `78px` يمنع أي Overflow حتى مع `1.3x` text scale).
   - إطار برتقالي مميز للمتاجر الموثقة أو النشطة (`isVerified || listingsCount >= 5`).
   - شارة التوثيق الزرقاء تظهر **فقط** عندما تكون `provider.isVerified == true` من الـ Backend (بدون أي بيانات وهمية).
   - يدعم حالات: `Loading` (Skeleton)، `Empty`، `Error`، و`Retry`.
   - الضغط على المتجر يفتح `RouteNames.search` مفلترًا على اسم المتجر وقسم `home-appliances` وحالة التوثيق.

3. **Compact Search & Filter Rail (`AppliancesCompactFilterRail`)**:
   - الصف الأول: حقل بحث مدمج + زر فلاتر برتقالي بارز (`#F97316`) مع عداد الفلاتر النشطة، مرتبطان بنفس `RouteNames.search` و`showServerDrivenFilterSheet`.
   - الصف الثاني: شريط تصنيفات أفقية (`RTL`) مع إزالة أي تكرار حسب الـ `slug`، وتمييز التصنيف النشط باللون البرتقالي وبقية الخيارات بألوان محايدة.
   - الصف الثالث: فلاتر سريعة مدمجة (`جديد`، `مستعمل`، `عروض اليوم`، `بضمان`) مع الحفاظ على جميع الـ Keys والسلوكيات السابقة.

4. **Product Discovery Feed**:
   - عنوان **"اكتشف منتجات تستاهل تشوفها"** أعلى `DiscoveryMasonryGrid` (عمودان على الموبايل، صور متعددة الارتفاع، Lazy Loading، Pagination، Image Caching، Favorites، وحفظ Scroll Position عبر `PageStorageKey`).

## 3. الملفات المعدلة والجديدة
### ملفات جديدة:
- `deal one app/lib/features/appliances_decor/presentation/widgets/immersive_home/appliances_immersive_hero_header.dart`
- `deal one app/lib/features/appliances_decor/presentation/widgets/immersive_home/appliances_store_stories_rail.dart`
- `deal one app/lib/features/appliances_decor/presentation/widgets/immersive_home/appliances_compact_filter_rail.dart`
- `deal one app/test/features/appliances_decor/appliances_immersive_home_redesign_test.dart`
- `docs/appliances-decor/immersive-home-redesign-report.md`

### ملفات معدلة:
- `deal one app/lib/features/appliances_decor/presentation/pages/appliances_decor_home_page.dart`
- `deal one app/test/features/appliances_decor/appliances_decor_home_refactor_test.dart` (إضافة overrides المفقودة لـ `appliancesDiscoveryControllerProvider` و`editorialCollectionsProvider` و`dailyHighlightsProvider`).

## 4. المكونات المعاد استخدامها
- `DiscoveryMasonryGrid` & `DiscoveryMasonryProductCard` & `DiscoveryMasonrySkeleton`
- `showServerDrivenFilterSheet`
- `AppNetworkImage` (مع Image Caching)
- `DealOneSectionHeader`, `DealOneOfflineBanner`, `DealOnePromoBannerCarousel`
- `EditorialCollectionsStrip`, `DiscoveryHighlightsStrip`, `ShopByRoomStrip`, `SmartBundlesStrip`, `VerifiedPreOwnedStrip`, `RecentlyViewedSectionWidget`
- `DealOneSectionBottomNav`, `AppliancesDrawer`, `SectionMembershipBanner`
- `sectionHomeControllerProvider` & `appliancesDiscoveryControllerProvider`

## 5. تعديلات الـ API والفجوات الموثقة
- **لم يتم تعديل أي Backend API** ولم يتم تكرار أي طلبات شبكة.
- **فجوة موثقة (Public Store Profile Route)**: لا يوجد حالياً مسار عام مخصص لصفحة المتجر (Public Store Profile Page/API) للمشترين؛ لذلك تم ربط الضغط على دائرة المتجر بفتح `RouteNames.search` مفلترًا على `query: provider.displayName` و`categorySlug: 'home-appliances'` و`verifiedSeller` حتى يتم بناء صفحة متجر عامة مستقبلاً.

## 6. الأداء والاختبارات
- `CustomScrollView` واحد بدون Nested ScrollViews رأسية وبدون `shrinkWrap` على القوائم.
- **Static Analysis**: `flutter analyze` على `lib/features/appliances_decor/` وملفات الاختبار -> **0 issues**.
- **Widget & Unit Tests**: تشغيل:
  - `appliances_immersive_home_redesign_test.dart`
  - `appliances_decor_home_refactor_test.dart`
  - `appliances_discovery_test.dart`
  - النتيجة: **13/13 passed** بدون أي Overflow أو Regression.

## 7. التطوير المقترح لاحقاً
- إنشاء Public Store Profile Page + Backend endpoint (`/api/v1/stores/:slug`) لفتح صفحة المتجر الكاملة مباشرة من دوائر "اكتشف المتاجر".
- دعم صور Hero مخصصة من CMS (`home_cms_config`) لقسم الأجهزة والديكور.
