# Deal One — Backend Architecture Documentation

وثيقة معمارية شاملة ومبنية على الكود الفعلي للـ Backend في مشروع **Deal One** (`backend/` — Commit `8bc487a` على فرع `main`).

## نظرة عامة على البنية

يعمل Backend بنمط **Modular Monolith** على:
- **Runtime**: Node.js 20 Alpine + **NestJS 10** + **Fastify** (`backend/src/main.ts`)
- **Database**: **PostgreSQL 16 + PostGIS 3.4** عبر **Prisma 5** (`181` Model، `61` Migration)
- **Caching & Queues (Dual Isolated Redis 7.2)**:
  - `redis_cache` (`:6379`, `allkeys-lru`, `256MB`) للكاش والـ Rate Limiting.
  - `redis_queue` (`:6380`, `AOF + noeviction`, `512MB`) لـ **BullMQ**.
- **Deployment Topology**:
  - `api` (`127.0.0.1:3000`, `ENABLE_WORKERS=false`, `ENABLE_WHATSAPP_WORKER=false`) خلف **Nginx Reverse Proxy**.
  - `general_worker` (`:3001`, `ENABLE_WORKERS=true`) لمعالجة الصور والمهام الدورية.
  - `whatsapp_worker` (`:3002`, **1 Replica فقط**, `ENABLE_WHATSAPP_WORKER=true`) لإدارة جلسة Baileys QR والرسائل.

## فهرس الرسومات المعمارية (Mermaid Diagrams)

| الملف | الوصف |
| --- | --- |
| [`01-overall-architecture.mmd`](./01-overall-architecture.mmd) | الصورة الكاملة: Clients → Nginx → API / Workers → PostgreSQL / Dual Redis / External |
| [`02-nestjs-modules.mmd`](./02-nestjs-modules.mmd) | خريطة الـ 59 NestJS Module وعلاقات الاعتماد والوحدات المشتركة |
| [`03-request-lifecycle.mmd`](./03-request-lifecycle.mmd) | رحلة الـ HTTP Request من Nginx إلى Controller/Service/DB والعودة عبر Interceptors & Filters |
| [`04-database-architecture.mmd`](./04-database-architecture.mmd) | علاقات Prisma Models الرئيسية مجمّعة حسب Business Domains |
| [`05-background-workers.mmd`](./05-background-workers.mmd) | بنية BullMQ وRedis Queue (`6380`) والفصل بين `general_worker` و `whatsapp_worker` |
| [`06-auth-security.mmd`](./06-auth-security.mmd) | مصادقة المستخدمين (OTP/Password/JWT) ومصادقة Admin (Argon2/MFA/14 RBAC Roles) والحماية |
| [`07-business-domains.mmd`](./07-business-domains.mmd) | تدفق العمليات للأقسام الستة ونقاط الاشتراك مع Listings وChat وTransaction Center |
| [`architecture-audit-report.md`](./architecture-audit-report.md) | تقرير التدقيق المعماري الكامل (الأعداد الفعلية، نقاط الاختناق، التوصيات) |

## كيفية عرض الرسومات
يمكن فتح أي ملف `.mmd` مباشرة في VS Code (باستخدام إضافة Mermaid Preview) أو نسخه في [mermaid.live](https://mermaid.live).
