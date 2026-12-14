# Welcome Screen Integration — Architecture

## 1. System Overview & Single Source of Truth

The Backend (`backend/src/modules/welcome-screen/`) is the **single source of truth** for the Deal One Welcome Screen across Admin Dashboard (`admin-web/`) and Mobile (`deal one app/`).

```
ADMIN DASHBOARD (React 18 + React Query)
  │  AdminJwtAuthGuard + PermissionsGuard + HttpOnly Refresh Cookie + CSRF
  ▼
BACKEND API (/api/v1/admin/welcome-screen/*)
  │  DTO Validation + Zod Component-Type Validation + SecurityAuditService
  ▼
POSTGRESQL (Normalized: WelcomeScreen → WelcomeScreenVersion → WelcomeComponent → WelcomeComponentMedia)
MEDIA STORAGE (Cloudflare R2 / Local /uploads/cms/welcome/ with magic-byte validation)
  │  Atomic $transaction Publish → ETag Computation → Redis Cache Invalidation
  ▼
PUBLIC API (GET /api/v1/welcome-screen, GET /api/v1/welcome-screen/components/:id)
  │  Public (no login), Rate-Limited, ETag (304 Not Modified), Published-only projection
  ▼
FLUTTER MOBILE APP (Riverpod + Dio + HybridCacheManager + ETag)
  │  WelcomeScreenRepository → WelcomeComponentRegistry → Error-Isolated Widgets
  ▼
DYNAMIC WELCOME SCREEN RENDERING
```

## 2. Normalized Database Schema & Rollback Plan

### Tables Added (100% Additive Migration)
1. **`welcome_screens` (`WelcomeScreen`)**:
   - `id` (UUID PK), `slug` (String, default `'default'`), `tenant_id` (UUID?, nullable for platform global default; non-null for tenant-scoped screens), `name_ar`, `name_en`, `active_version_id` (UUID?), `created_by_id`, `updated_by_id`, `created_at`, `updated_at`.
   - Unique `[slug, tenant_id]` (handled via unique index on `slug` when global + composite `[tenant_id, slug]`), index on `[tenant_id]`.
2. **`welcome_screen_versions` (`WelcomeScreenVersion`)**:
   - `id` (UUID PK), `screen_id` (FK → `welcome_screens`, `ON DELETE CASCADE`), `version` (Int), `status` (`AppConfigStatus`: `DRAFT | PUBLISHED | ARCHIVED | ROLLED_BACK`), `etag` (String), `change_note` (String?), `published_by_id` (UUID?), `published_at` (Timestamptz?), `rolled_back_from_id` (UUID?), `created_by_id` (UUID?), `created_at`, `updated_at`.
   - Unique `[screen_id, version]`, Index `[screen_id, status]`.
3. **`welcome_components` (`WelcomeComponent`)**:
   - `id` (UUID PK), `version_id` (FK → `welcome_screen_versions`, `ON DELETE CASCADE`), `stable_key` (String), `type` (`WelcomeComponentType` enum), `sort_order` (Int), `is_enabled` (Boolean), `is_visible` (Boolean), `title_ar`, `title_en`, `subtitle_ar`, `subtitle_en`, `body_ar`, `body_en`, `cta_label_ar`, `cta_label_en`, `navigation_target`, `navigation_type` (`'route' | 'url' | 'action' | 'none'`), `style_config` (JsonB), `content_config` (JsonB), `starts_at`, `ends_at`, `revision` (Int default 1, optimistic concurrency), `created_at`, `updated_at`.
   - Unique `[version_id, stable_key]`, Index `[version_id, sort_order]`, Index `[version_id, is_enabled, is_visible]`.
4. **`welcome_component_media` (`WelcomeComponentMedia`)**:
   - `id` (UUID PK), `component_id` (FK → `welcome_components`, `ON DELETE CASCADE`), `slot` (String default `'primary'`), `url` (String), `storage_key` (String?), `alt_ar`, `alt_en`, `content_type`, `size_bytes`, `sort_order` (Int default 0), `created_at`, `updated_at`.
   - Index `[component_id, sort_order]`.

### Rollback Plan (Migration Safety)
Because this migration is strictly additive (4 new tables + 1 new enum, zero alterations to existing tables), rolling back is safe and lossless:
```sql
DROP TABLE IF EXISTS "welcome_component_media";
DROP TABLE IF EXISTS "welcome_components";
DROP TABLE IF EXISTS "welcome_screen_versions";
DROP TABLE IF EXISTS "welcome_screens";
DROP TYPE IF EXISTS "WelcomeComponentType";
```

## 3. Atomic Publishing & Multi-Tenant Isolation

- **Draft Isolation:** All admin edits (`POST/PATCH/DELETE` components, `reorder`, `media`) mutate ONLY the screen's `DRAFT` version. The `PUBLISHED` version is immutable until publish or rollback.
- **Atomic Publishing:** `publish()` executes inside a single `prisma.$transaction()`:
  1. Verifies draft exists and has at least one enabled, visible component.
  2. Archives any currently `PUBLISHED` version of the same `screenId` (`status = ARCHIVED`).
  3. Computes deterministic SHA-256 ETag from the serialized published payload.
  4. Transitions the `DRAFT` version to `PUBLISHED`, sets `publishedAt`, `publishedById`, `etag`, and updates `WelcomeScreen.activeVersionId`.
  5. After commit, invalidates Redis cache key `cms:welcome:published:<tenantId|global>:<slug>` and records an audit event (`WELCOME_SCREEN_PUBLISHED`).
- **Tenant Isolation:** Every screen is scoped by `(slug, tenantId)`. Public requests filter by `tenantId ?? null` and `slug`. Admin requests explicitly scope queries by `screenId` / `tenantId` so a tenant-scoped screen cannot modify or read another tenant's components (IDOR protection).
