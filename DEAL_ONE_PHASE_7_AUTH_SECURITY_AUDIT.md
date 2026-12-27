# Deal One — Phase 7: Advanced Authentication & Account Takeover Security Audit

**تاريخ التدقيق:** 2026-12-27  
**الفرع:** `main` | **Commit المنشور على Staging:** `276bc7e`  
**النطاق:** NestJS 10 + Fastify + Prisma + PostgreSQL 16 + Dual Redis + WhatsApp OTP + Admin RBAC + Flutter Auth

---

## 1. Executive Summary
تم تنفيذ تدقيق أمني متقدم لنظام المصادقة وحماية الحسابات من **Account Takeover** و**Authentication Bypass** عبر مراجعة الكود الفعلي، وتشغيل **111/111 اختبار Auth**، وتنفيذ اختبارات حية على **Staging (`191.45.18.113`)**.

- **النتيجة العامة**: **لا توجد ثغرات Critical أو High مفتوحة** ضمن نطاق الفحص بعد إصلاح ثغرة Silent Auto-Registration في Commit `276bc7e`.
- **حماية Production**: لم يتم لمس Railway أو قاعدة بيانات Production أو حذف أي بيانات مستخدمين.

---

## 2. Authentication Architecture Diagram
راجع الرسم التفصيلي في [`backend-architecture-documentation/06-auth-security.mmd`](./backend-architecture-documentation/06-auth-security.mmd):
- **User Auth**: `/api/v1/auth/*` → `RateLimitGuard` → `AuthController` → `AuthService` / `OtpService` / `SessionService` → `JwtStrategy` (`HS256`, `iss: deal-one.eg`, `aud: deal-one-mobile`, فحص `isAccessTokenRevoked` وحالة الحظر/التعليق من PostgreSQL).
- **Admin Auth**: `/api/v1/admin/auth/*` → `AdminJwtAuthGuard` (مفتاح مستقل `ADMIN_JWT_ACCESS_SECRET` + كوكي `HttpOnly` `dealone_admin_rt`) → `PermissionsGuard` (`14` دورًا رسميًا).

---

## 3. Full Endpoint Inventory
- **User Auth (`backend/src/modules/auth/auth.controller.ts`)**: `POST /auth/otp/send`, `POST /auth/otp/resend`, `GET /auth/otp/status`, `POST /auth/otp/verify`, `POST /auth/password/login`, `POST /auth/password/set`, `POST /auth/password/change`, `POST /auth/password/forgot`, `POST /auth/password/reset`, `POST /auth/refresh`, `POST /auth/logout`, `GET /auth/sessions`, `DELETE /auth/sessions/:sessionId`, `POST /auth/sessions/terminate-all`, `POST /auth/sessions/terminate-others`, `GET /auth/me`, `POST /auth/email/send-otp`, `POST /auth/email/verify-otp`, `POST /auth/dev-guest` (محجوب بـ 403 في الإنتاج).
- **Admin Auth (`backend/src/modules/admin-auth/`)**: `POST /admin/auth/login`, `POST /admin/auth/mfa/verify`, `POST /admin/auth/refresh`, `POST /admin/auth/logout`, `GET /admin/auth/me`, `GET /admin/auth/sessions`, `DELETE /admin/auth/sessions/:sessionId`, `POST /admin/auth/mfa/*`, `POST /admin/auth/password/*`.

---

## 4. Security Findings & Risk Classification

| # | البند | التصنيف | الحالة | الدليل |
| --- | --- | --- | --- | --- |
| 1 | Silent Auto-Registration عند `intent: 'login'` لرقم غير مسجل | **High** | **FIXED (`276bc7e`)** | تم الإصلاح في `auth.service.ts` وإثباته حيًا (`404 ACCOUNT_NOT_FOUND`) |
| 2 | User JWT يحاول الوصول إلى Admin APIs | **Critical** | **PROTECTED** | أرجع `403 Forbidden` على `/admin/auth/me` و `/admin/whatsapp/overview` |
| 3 | التلاعب بـ `role` / `sellerStatus` / `phone` عبر `PATCH /users/me` | **High** | **PROTECTED** | مرفوض بـ `400 VALIDATION_FAILED` (`forbidNonWhitelisted`) |
| 4 | إعادة استخدام Refresh Token مسروق/قديم بعد Rotation | **High** | **PROTECTED** | أرجع `401 Unauthorized` + إلغاء عائلة الجلسة (`session.service.spec.ts`) |
| 5 | عدم تفعيل HTTPS على Staging حتى الآن (بانتظار Domain) | **Medium** | **OPEN (Staging Only)** | يمنع استخدام Admin/User Credentials الحقيقية عبر HTTP |
| 6 | اعتماد `BAILEYS_QR` على نسخة واحدة (Single Replica) | **Low** | **KNOWN** | موثق؛ يوصى بـ `META_CLOUD` للإنتاج |

---

## 5. Root Cause & Fixes Implemented
- **Root Cause**: في `AuthService.verifyOtp()`، لم يكن هناك شرط يرفض `dto.intent === 'login'` عند `!user`، مما كان يؤدي لإنشاء حساب جديد باسم `مستخدم XXXX`.
- **Fix**: إضافة فحص صريح يرمي `NotFoundException('ACCOUNT_NOT_FOUND')` ويسجل `LOGIN_REJECTED_UNKNOWN_PHONE` دون إنشاء مستخدم أو Session.
- **Files Modified in Phase 7**: `DEAL_ONE_PHASE_7_AUTH_SECURITY_AUDIT.md` فقط (لم تُكتشف ثغرات جديدة تستدعي تعديل كود أو Migration).

---

## 6. Test Results Summary
- **Auth Unit & Security Tests (`npx jest src/modules/auth/`)**: **10/10 Suites — 111/111 Tests PASSED**.
- **Backend Build (`npm run build`)**: **PASSED**.
- **Live Staging E2E Verification (`191.45.18.113`, Commit `276bc7e`)**:
  - `GET /api/v1/users/me` (User JWT): **200 OK**
  - `GET /api/v1/admin/auth/me` & `/admin/whatsapp/overview` (User JWT): **403 / 403** (عزل كامل)
  - `PATCH /api/v1/users/me` بـ `{ role, sellerStatus, phone }`: **400 Bad Request** (منع تصعيد الصلاحيات)
  - `POST /api/v1/auth/refresh` Rotation: **200 OK** | Reuse old Refresh Token: **401 Unauthorized**
  - `POST /api/v1/auth/otp/verify` Rate Limit (`RATE_LIMIT_OTP_VERIFY_MAX=10`): مفعّل حيًا ويمنع تجاوز الحد
  - `users_count`: ظل ثابتًا عند `2` (لا حسابات غير مقصودة).

---

## 7. Flutter Security Review (`deal one app/lib/core/network/interceptors/auth_interceptor.dart`)
- **Trusted Origin Scoping**: لا يُرسل `Authorization` إلا للـ `trustedOrigin` فقط (يمنع تسريب التوكن لـ R2/CDN).
- **Single-Flight Refresh Lock**: `_isRefreshing` + `_refreshCompleter` يمنع تعارض طلبات Refresh المتزامنة.
- **Anti-Refresh-Loop**: يمنع التكرار اللانهائي عبر `is_retry` واستثناء مسارات Auth/Logout.
- **Log Redaction**: `NetworkLoggingInterceptor` يطبع `Auth: Bearer [REDACTED]`.

---

## 8. Admin RBAC Review
- مفتاح توقيع مستقل (`ADMIN_JWT_ACCESS_SECRET`) + كوكي `HttpOnly` (`dealone_admin_rt`).
- تحقق حي من `staff.isActive` و `staff.status === 'active'` وصلاحيات الدور (`14` دورًا رسميًا).
- مستخدمو الموبايل (`USER`) لا يمكنهم أبدًا الوصول إلى مسارات Admin في `NODE_ENV=production`.

---

## 9. Remaining Risks & Production Readiness Assessment
- **Production Readiness (Auth & RBAC)**: **جاهز معماريًا وأمنيًا** (لا توجد ثغرات Critical/High مفتوحة).
- **شرط إلزامي قبل الإطلاق**: تفعيل **HTTPS (TLS 1.2/1.3)** على Domain رسمي (Phase 3D)، والانتقال إلى **Meta WhatsApp Cloud API** أو **SMS Misr** بدل `BAILEYS_QR` عند الأحمال الإنتاجية.
