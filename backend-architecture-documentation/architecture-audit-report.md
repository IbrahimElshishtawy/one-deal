# Deal One — Backend Architecture Audit Report

**تاريخ الفحص:** 2026-12-27 | **الفرع:** `main` | **Commit:** `8bc487a`

---

## 1. الإحصائيات الفعلية من الكود (Verified Codebase Metrics)

| المكون | العدد الفعلي | المصدر |
| --- | --- | --- |
| **NestJS Modules** | **59** | `find backend/src -name '*.module.ts'` (`AppModule` + 3 Core + `WorkerModule` + 54 Feature Modules) |
| **Controllers** | **93** | `find backend/src -name '*.controller.ts'` (`726` route مسجلة على `/api/v1`) |
| **Services** | **111** | `find backend/src -name '*.service.ts'` |
| **Prisma Models** | **181** | `backend/prisma/schema.prisma` (`61` Migration مطبّقة) |
| **BullMQ Processors / Queues** | **10 Processors + 1 Image Queue** | `backend/src/workers/*.processor.ts`, `image-optimization.queue.ts`, `whatsapp-queue.processor.ts` |
| **Guards** | **12** | `find backend/src -name '*.guard.ts'` |
| **Global Interceptors** | **3** | `MetricsInterceptor`, `LoggingInterceptor`, `TransformInterceptor` (`backend/src/main.ts`) |
| **`forwardRef()` Usages** | **2** | داخل `WhatsAppModule` (`WhatsAppQueueProcessor` ↔ `WhatsAppConnectionService`) |

---

## 2. أهم العلاقات والاعتماديات (Key Dependencies)

1. **Core Global Layer**: `ConfigModule` (مع Zod `validateEnv` في `backend/src/core/config/env.config.ts`), `PrismaModule`, `RedisModule`, `MetricsModule` يتم حقنها في جميع الوحدات.
2. **Dual Redis Isolation (`backend/src/core/redis/redis.service.ts`)**:
   - `REDIS_CACHE_URL` (`:6379`): كاش القوائم والـ Rate Limiting (`allkeys-lru`).
   - `REDIS_QUEUE_URL` (`:6380`): BullMQ فقط (`noeviction` + `appendonly yes`) لمنع فقدان الـ Jobs.
3. **Feature-Flagged Modules (`backend/src/app.module.ts`)**:
   - `PaymentsModule` (Paymob V2) مفعّل شرطيًا عبر `ENABLE_V2_PAYMENTS=true` (معطّل حاليًا في V1/Staging).
4. **Shared Domain Core**:
   - الأقسام الستة (`Real Estate`, `Appliances & Decor`, `Services`, `Building Materials`, `Cars`, `Fashion`) تشترك جميعها في `ListingsModule`, `SearchModule`, `FiltersModule`, `MediaModule`, `SectionMembershipsModule` وتصب في `ChatModule` و `WorkflowsModule` (Transaction Center).

---

## 3. نقاط الاختناق المحتملة (Potential Bottlenecks)

1. **`whatsapp_worker` Single-Replica Constraint**:
   - عند استخدام `WHATSAPP_PROVIDER=BAILEYS_QR` يجب تشغيل نسخة واحدة فقط (بسبب WebSocket Lease واحد). للتوسع الإنتاجي العالي يُوصى بالتبديل إلى `META_CLOUD`.
2. **حجم `ListingsService` (`~1,812` سطر في `backend/src/modules/listings/listings.service.ts`)**:
   - يجمع بين CRUD، Feed، Map PostGIS، Batch Prices، View Tracking، وContact Quotas؛ يُوصى بتقسيمه لاحقًا إلى Services أصغر.
3. **Local Uploads Volume (`/app/public/uploads`)**:
   - مناسب لـ Staging، لكن في الإنتاج متعدد النسخ يجب تفعيل Cloudflare R2 (`R2_ACCOUNT_ID`, `R2_BUCKET_NAME`) لتجنب الاعتماد على قرص محلي واحد.

---

## 4. Circular Dependencies & Schema Drift الملاحظة

- **Circular Dependencies**: محصورة جدًا — فقط `2` استخدام لـ `forwardRef()` داخل `WhatsAppModule` (`WhatsAppQueueProcessor` ↔ `WhatsAppConnectionService`).
- **Schema Drift**: تم إصلاح `listings.moderation_notes` و `l.full_address` في Phase 3A/3A.1؛ ما زالت توجد فروقات قديمة في أسماء بعض قيود Foreign Keys (ظهرت عبر `prisma migrate diff`) يُنصح بتسويتها لاحقًا في Migration مخصصة ومختبرة.

---

## 5. أجزاء خارج نطاق التحقق الكامل في هذا التدقيق

- لم يتم فحص منطق Paymob V2 (`PaymentsModule`) في وقت التشغيل لأنه معطّل بـ `ENABLE_V2_PAYMENTS=false`.
- لم يتم فحص تكامل Cloudflare R2 / Stream وResend وFCM في وقت التشغيل لعدم ضبط مفاتيحها على Staging.
