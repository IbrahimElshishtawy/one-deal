# Appliances & Decor Home — Backend-Integrated + Admin-Controlled Immersive Experience

## 1. ملخص التطوير (Overview)
تم استكمال وتطوير الصفحة الرئيسية لقسم **الأجهزة والديكور (Appliances & Decor)** لتحويلها إلى تجربة **Compact Premium Dark** متصلة بالكامل بالـ Backend APIs وقابلة للإدارة الكاملة من **Admin Dashboard**، دون إنشاء APIs مكررة أو جداول جديدة أو التأثير على Global Navigation أو Real Estate.

## 2. العناصر التي تم تصغيرها وتحسينها (Compact UI)
- **Hero Header (`AppliancesImmersiveHeroHeader`)**:
  - تقليل الارتفاع من `272/248dp` إلى `196/182dp` (`toolbarHeight: 58dp`) مع الحفاظ على تأثير الانكماش السلس.
  - تقليل أحجام العناوين والمسافات الرأسية لعرض عدد أكبر من المنتجات فوق الطيّ (Above the fold).
- **إزالة زر الاكتشاف العام + إضافة زر الاكتشاف الصغير**:
  - تم حذف زر CTA الكبير (`appliances_hero_cta`) من داخل Hero.
  - تم إضافة زر أيقونة صغير ومضغوط (`appliances_discovery_button`, `36x36`, `Icons.explore_outlined`) بجانب زر الإشعارات في الـ AppBar مع الحفاظ الكامل على محاذاة RTL ومساحة الإشعارات.
- **Store Stories (`AppliancesStoreStoriesRail`)**:
  - تصغير الأفاتار الدائرية من `66px` إلى `54px` (عرض العنصر `68px` وارتفاع الشريط `88px`).
- **Unified Category Selector + Filter Controls (`AppliancesCompactFilterRail`)**:
  - تصغير حقل البحث إلى `40dp`.
  - استبدال الـ Horizontal Category Chips بقائمة اختيار موحدة **Dropdown (`PopupMenuButton`)** `[ القسم المختار ▼ ]` وبجوارها زر `[ الفلاتر ]` البرتقالي مع عداد الفلاتر النشطة.
  - تصغير الفلاتر السريعة (`30dp`).

## 3. Backend APIs المستخدمة والموسّعة
تمت توسعة النظام الموجود في `backend/src/modules/commerce-operations/` دون أي تكرار:
- `GET /api/v1/marketplace/electronics-decor/config` (Public): يعيد الآن أيضاً `heroBanner`, `storeStories`, `defaultCategorySlug` بجانب `quickCategories`, `homeSections`, `productPolicies`, `commercialSettings`, `featureFlags`.
- `GET /api/v1/admin/marketplace/electronics-decor/config` (`@Permissions('settings.read')`): يعيد الإعدادات + سجل التدقيق (`auditHistory`).
- `PUT /api/v1/admin/marketplace/electronics-decor/config` (`@Permissions('settings.update')`): يتحقق من صحة القيم (`heroBanner.imageUrl`, `storeStories.maxItems`, `productPolicies`, `commercialSettings`)، يحفظ في `PlatformSetting` داخل Transaction مع `AuditLog` (`ELECTRONICS_DECOR_CONFIG_UPDATED`)، ويقوم بعمل `invalidateCache()`.
- **Endpoint جديد (Read-Only)**: `GET /api/v1/admin/marketplace/electronics-decor/stores` (`@Permissions('settings.read')`): يعيد المتاجر الحقيقية النشطة من `prisma.account` مع حالة التوثيق الحقيقية (`verificationStatus === 'verified'`) وعدد المنتجات — للقراءة فقط دون السماح بتعديل التوثيق من إعدادات العرض.
- **Product Discovery & Section Home**: نفس الـ APIs الحالية (`sectionHomeControllerProvider` + `appliancesDiscoveryControllerProvider`).

## 4. Admin Dashboard Management
تمت إضافة تبويب **Immersive Hero & Store Stories** داخل الصفحة الإدارية الحالية [ElectronicsDecorManagementPage.tsx](file:///home/ibrahim-elshishtawy/flutter%20project/deal%20one/admin-web/src/features/electronics-decor/ElectronicsDecorManagementPage.tsx):
- **Hero Management**: تفعيل/تعطيل، رابط الصورة، العنوان والوصف (AR/EN)، الشارة (AR/EN)، مع **Live Mobile Preview (Dark RTL)** قبل النشر.
- **Default Category Selector**: تحديد القسم الافتراضي لقائمة الاختيار الموحدة.
- **Store Stories Management**: تفعيل/تعطيل، الحد الأقصى للعناصر، تثبيت (Pin) أو إخفاء (Hide) المتاجر الحقيقية القادمة من Backend، مع عرض شارة `Verified` للقراءة فقط.
- **RBAC**: محمي بـ `PermissionGate permission="settings.update"` في الواجهة و`AdminJwtAuthGuard + PermissionsGuard` في الـ Backend.

## 5. Cache Strategy & Live Synchronization
- الـ Backend يستخدم TTL (`30s`) مع `invalidateCache()` فوري عند كل `PUT /admin/marketplace/electronics-decor/config`.
- تطبيق Flutter يقوم بعمل `ref.invalidate(electronicsDecorConfigProvider)` عند السحب للتحديث (Pull-to-Refresh) لضمان وصول تعديلات الأدمن فوراً.

## 6. Security & RBAC
- التحقق الأمني يتم بالكامل في الـ Backend عبر `AdminJwtAuthGuard` و`PermissionsGuard`.
- التحقق من روابط الصور (`http://`, `https://`, أو مسار نسبي `/`) لمنع `javascript:` أو روابط غير صالحة.
- حالة `isVerified` للمتاجر تأتي حصرياً من جدول `Account` في Backend ولا يمكن تعديلها من إعدادات العرض.
- تسجيل كل تعديل في `AuditLog`.

## 7. نتائج الاختبارات والبناء
- **Backend**:
  - `npx jest src/modules/commerce-operations/electronics-decor-config.service.spec.ts` -> **3/3 passed**.
  - `npm run build` (`nest build`) -> **0 errors**.
- **Admin Dashboard**:
  - `npm run build` (`tsc -b && vite build`) -> **0 errors**.
- **Flutter**:
  - `flutter analyze` -> **No issues found!**.
  - `flutter test` (`appliances_immersive_home_redesign_test.dart`, `appliances_decor_home_refactor_test.dart`, `appliances_discovery_test.dart`) -> **13/13 passed**.

## 8. المشاكل المتبقية / التطوير المقترح
- إضافة Public Store Profile Page/API مخصصة (`/api/v1/stores/:slug`) لفتح صفحة المتجر مباشرة عند الضغط على دائرة المتجر بدلاً من شاشة البحث المفلترة.
- دعم رفع ملف صورة Hero مباشرة إلى Object Storage من لوحة الأدمن بدلاً من إدخال رابط الصورة فقط.
