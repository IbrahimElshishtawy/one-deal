# ملخص شامل لكل ما تم تنفيذه في مشروع Deal One

**تاريخ التنفيذ:** 1 ديسمبر 2026  
**النطاق:** Flutter Mobile App (`deal one app`) + NestJS Backend (`backend`) + Admin Dashboard (`admin-web`) + GitHub Actions CI/CD + اختبارات شاملة وتقارير.

---

## 1. نظام تحديث التطبيق (App Update System — Store Policy)

نظام تحكم عن بُعد في إصدارات التطبيق (تحديث اختياري، تحديث إجباري، ووضع الصيانة) بدون الحاجة لإعادة نشر الباك إند أو التطبيق.

### الباك إند (`backend/src/modules/app-update/`)
- **الملفات المُنشأة:**
  - `utils/semver.util.ts`: مقارنة دقيقة للإصدارات الدلالية (`MAJOR.MINOR.PATCH`) مع `buildNumber`.
  - `dto/app-update-policy.dto.ts`: التحقق الكامل من المدخلات عبر `class-validator`.
  - `app-update.service.ts`: تخزين سياسات Android و iOS في جدول `PlatformSetting` مع تسجيل `AuditLog` وتخزين مؤقت في Redis (60 ثانية) مع مسح فوري للكاش عند التعديل.
  - `app-update.controller.ts`:
    - `GET /api/v1/app-update/policy` (عام قبل تسجيل الدخول، محمي بـ `RateLimitGuard` مع `Cache-Control: no-store`).
    - `GET /api/v1/admin/app-updates` و `PUT /api/v1/admin/app-updates/:platform` (محمية بـ `AdminJwtAuthGuard` و `PermissionsGuard` بصلاحيات `settings.read` / `settings.update`).
  - `app-update.module.ts` وتم تسجيله في `backend/src/app.module.ts`.
  - الاختبارات: `app-update.service.spec.ts` و `app-update.controller.spec.ts` (**13/13 اختبار ناجح**).

### لوحة التحكم (`admin-web/`)
- **الملفات المُنشأة والمعدلة:**
  - `src/features/app-updates/AppUpdatesPage.tsx`: إدارة إصدارات Android و iOS، تفعيل التحديث الإجباري ووضع الصيانة، كتابة ملاحظات الإصدار، ومعاينة فورية (Preview Modal) لشكل نافذة التحديث على الموبايل.
  - ربط الصفحة في `App.tsx` و `AppShell.tsx` وترجمتها (عربي/إنجليزي) في `I18nContext.tsx`.
  - الاختبارات: `src/tests/app-updates.test.tsx`.

### تطبيق Flutter (`deal one app/lib/core/update/`)
- **الحزم المضافة في `pubspec.yaml`:** `in_app_update: ^5.0.0` و `url_launcher: ^6.3.3`.
- **الملفات المُنشأة:**
  - `app_update_policy.dart`: موديل السياسة والتحقق الصارم من الإصدارات وروابط المتاجر (`https://`).
  - `app_update_repository.dart`: جلب السياسة، حفظ آخر سياسة صالحة محلياً، وإدارة تأجيل التحديث الاختياري (24 ساعة أو عند إصدار نسخة أحدث).
  - `app_update_service.dart`: قراءة الإصدار من `package_info_plus`، دعم Google Play In-App Updates (Immediate / Flexible) على Android مع Fallback لرابط المتجر، وفتح App Store على iOS.
  - `app_update_controller.dart`: إدارة الحالة بـ Riverpod مع منع الطلبات المتزامنة المكررة (Single-flight) وإعادة الفحص عند العودة من المتجر (`onAppResumed`).
  - `update_dialog.dart` و `mandatory_update_screen.dart` (شاشة حجب كاملة مع `PopScope(canPop: false)`).
  - الدمج عند بدء التشغيل في `lib/app/app.dart`.
  - الاختبارات: `test/core/update/app_update_test.dart` (**14/14 اختبار ناجح**).

---

## 2. نظام التحديثات الفورية OTA عبر Shorebird

نظام متكامل لإدارة الـ Releases والـ Patches والـ Rollback عبر CI/CD بشكل آمن.

### تطبيق Flutter (`deal one app/`)
- إضافة `shorebird_code_push: ^2.0.7` وإنشاء `shorebird.yaml` وإضافته في `pubspec.yaml`.
- إنشاء `lib/core/ota/`:
  - `ota_update_service.dart`: فحص وتحميل التحديثات في الخلفية عبر `ShorebirdUpdater` مع إعادة المحاولة عند انقطاع الشبكة.
  - `ota_update_controller.dart`: إدارة الحالة بـ Riverpod ومنع تكرار الفحص والإشعارات.
  - `ota_restart_banner.dart`: شريط إشعار غير مزعج يخبر المستخدم بجاهزية التحديث للتطبيق عند إعادة التشغيل دون إجباره أثناء المحادثات أو العمليات المهمة.
- دمجه في `lib/app/app.dart` بشكل غير معطّل (Non-blocking).
- الاختبارات: `test/core/ota/ota_update_test.dart` (**7/7 اختبارات ناجحة**).

### الباك إند وقاعدة البيانات (`backend/`)
- تحديث `prisma/schema.prisma` وإنشاء Migration:
  - `prisma/migrations/20261201000001_add_shorebird_ota_system/migration.sql`
  - جداول: `ota_releases`، `ota_patches`، `ota_telemetry_events` مع حالات النشر الـ 11 (`DRAFT` إلى `ROLLED_BACK`/`CANCELLED`).
- إنشاء `src/modules/ota-updates/`:
  - `ota-updates.service.ts` و `ota-updates.controller.ts` و `dto/ota-updates.dto.ts`.
  - `guards/ota-cicd-webhook.guard.ts`: التحقق من توقيع HMAC-SHA256 (`X-OTA-Signature`) لـ Callbacks القادمة من GitHub Actions.
  - قفل النشر المتزامن عبر Redis (`ota:deploy:lock:<platform>:<env>`) وحماية فروع الإنتاج (`main`/`master`/`release/*`).
  - الاختبارات: `ota-updates.service.spec.ts` (**8/8 اختبارات ناجحة**).

### لوحة التحكم (`admin-web/`)
- إنشاء `src/features/ota-updates/OtaUpdatesPage.tsx` (نظرة عامة، إدارة الإصدارات، نشر Patch عبر CI/CD، سجل الـ Patches والـ Rollback مع تأكيد وعرض السجلات، والتحليلات).
- الاختبارات: `src/tests/ota-updates.test.tsx`.

### CI/CD والتوثيق
- إنشاء `.github/workflows/shorebird-ota-deploy.yml` (يدعم `patch` و `rollback` على Android و iOS مع Concurrency Locking وإرسال Callbacks موقّعة).
- إنشاء ملفات التوثيق الإنتاجي في `docs/ota/`:
  - `SHOREBIRD_SETUP.md`
  - `OTA_DEPLOYMENT_GUIDE.md`
  - `OTA_ROLLBACK_GUIDE.md`
  - `OTA_SECURITY.md`
  - `OTA_TROUBLESHOOTING.md`

---

## 3. الفحص الشامل للمنصة، إصلاح الأخطاء، واختبارات التزامن (E2E Audit)

### أخطاء حرجة تم اكتشافها وإصلاحها
1. **توقف الباك إند عند التشغيل (Fatal Crash):** كان هناك مسار مكرر `POST /api/v1/media/video/upload-token` في كل من `MediaController` و `VideoController`. تم إزالة المكرر من `backend/src/modules/media/media.controller.ts` وتشغيل السيرفر بنجاح.
2. **نظام طلبات الشراء/الحجز الذري ومشكلة التزامن (Single-Item Race Condition):**
   - إضافة عمود `available_quantity` بجدول `listings` مع قيد قاعدة بيانات `CHECK (available_quantity >= 0)`.
   - إنشاء جدول `purchase_requests` مع Migration: `prisma/migrations/20261201000002_add_purchase_requests_and_listing_quantity/migration.sql` (وتطبيق جميع الـ Migrations على قاعدة البيانات المحلية).
   - إنشاء `backend/src/modules/purchase-requests/` (`POST /purchase-requests`، `/my`، `/seller`، `/:id/respond`، `/:id/cancel`) باستخدام تحديث شرطي ذري في PostgreSQL (`UPDATE listings SET available_quantity = available_quantity - $qty ... WHERE available_quantity >= $qty`) مع دعم `idempotencyKey` ومنع الطلبات المكررة واسترجاع الكمية تلقائياً عند الرفض أو الإلغاء.
   - إضافة المسارات الجديدة إلى `deal one app/lib/core/network/api_endpoints.dart`.
3. **إغلاق ثغرة تزامن في الحجوزات (`BookingsService`):** إضافة Row Lock (`SELECT ... FOR UPDATE`) داخل `createBooking` لمنع حجز نفس الموعد بشكل متزامن.

### اختبارات التعدد والتزامن الفعلية (Live E2E)
- إنشاء سكريبت الاختبار الفعلي `scripts/e2e_marketplace_audit.mjs` وتشغيله ضد السيرفر الحي (`http://127.0.0.1:3000/api/v1`) و PostgreSQL و Redis:
  - **13/13 اختبار حي ناجح:**
    - تسجيل ودخول **12 حساب اختبار حقيقي** (5 مشترين، 3 بائعين موثقين، بائع غير موثق، بائع قيد المراجعة، بائع مرفوض، ومستخدم غير مصرح).
    - إنشاء **8 إعلانات اختبار حقيقية** + اختبار رفض إعلان غير صالح (`400`) وإخفاء الإعلانات المعلقة والمرفوضة من البحث العام.
    - اختبار المحادثات المتعددة، منع التكرار بـ `clientMessageId`، وعزل المحادثات (`403` للمتطفلين).
    - **اختبار التزامن الحرج (5 مشترين على قطعة واحدة `availableQuantity = 1`):** فائز واحد فقط (`201 Created`) و 4 مرفوضين (`409 Conflict`)، وتأكيد قاعدة البيانات (`available_quantity = 0`، `availability_status = 'reserved'` ثم `'sold'` بعد إتمام البائع، وصف واحد فقط في `purchase_requests`).
- إضافة `test-results/` إلى `.gitignore` وتوليد كافة التقارير محلياً:
  - `test-results/deal-one-marketplace-test-report.md`
  - `test-results/deal-one-buyer-seller-scenarios.md`
  - `test-results/deal-one-test-accounts.md` و `test-results/deal-one-test-accounts.json`
  - `test-results/deal-one-test-listings.json`

---

## 4. ملخص نتائج الاختبارات
- **Live E2E & Concurrency (`scripts/e2e_marketplace_audit.mjs`):** `13/13` ناجح.
- **Backend Jest (`app-update`, `ota-updates`, `purchase-requests`, `bookings`, `listings`, `chat`, `seller-center`):** `80/80` ناجح، وبناء `nest build` سليم.
- **Admin Dashboard (`admin-web` Vitest + `vite build`):** `8/8` ناجح، والبناء سليم.
- **Flutter (`test/core/update/` + `test/core/ota/` + `flutter analyze`):** `21/21` ناجح بدون أي تحذيرات.

---

## 5. الخطوات اليدوية المتبقية قبل الإطلاق الإنتاجي
1. تثبيت Shorebird CLI محلياً وتشغيل `shorebird login` ثم `shorebird init` داخل `deal one app/` لتحديث `app_id` في `shorebird.yaml`.
2. إعداد الأسرار (Secrets) في GitHub Actions (`SHOREBIRD_TOKEN`, `OTA_CICD_WEBHOOK_SECRET`, `OTA_BACKEND_CALLBACK_URL`) وفي بيئة الباك إند (`GITHUB_TOKEN`, `GITHUB_REPOSITORY`, `OTA_CICD_WEBHOOK_SECRET`).
3. بناء أول إصدار رسمي عبر `shorebird release android` و `shorebird release ios` وتسجيلهما في لوحة التحكم، وتحديث روابط المتاجر في قسم **App Updates**.
4. تشغيل محاكيي Android (`Pixel_10` و `Pixel_7`) لتجربة الواجهة التفاعلية متعددة المستخدمين على الموبايل مباشرة.
الحساب	الدور	الإيميل	رقم الهاتف	حالة توثيق البائع
Buyer 01	buyer	e2e.buyer.01.838650@test.dealone.local	01083865001	NOT_REQUESTED
Buyer 02	buyer	e2e.buyer.02.838650@test.dealone.local	01083865002	NOT_REQUESTED
Buyer 03	buyer	e2e.buyer.03.838650@test.dealone.local	01083865003	NOT_REQUESTED
Buyer 04	buyer	e2e.buyer.04.838650@test.dealone.local	01083865004	NOT_REQUESTED
Buyer 05	buyer	e2e.buyer.05.838650@test.dealone.local	01083865005	NOT_REQUESTED
Seller 01	seller_verified	e2e.seller.01.838650@test.dealone.local	01083865011	APPROVED
Seller 02	seller_verified	e2e.seller.02.838650@test.dealone.local	01083865012	APPROVED
Seller 03	seller_verified	e2e.seller.03.838650@test.dealone.local	01083865013	APPROVED
Unverified Seller	seller_unverified	e2e.unverified.seller.838650@test.dealone.local	01083865021	NOT_REQUESTED
Pending Seller	seller_pending	e2e.pending.seller.838650@test.dealone.local	01083865022	PENDING
Rejected Seller	seller_rejected	e2e.rejected.seller.838650@test.dealone.local	01083865023	REJECTED
Unauthorized User	unauthorized	e2e.unauthorized.user.838650@test.dealone.local	01083865031	NOT_REQUESTED

كلمات