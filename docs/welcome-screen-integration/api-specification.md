# Welcome Screen Integration — API Specification

Base URL: `/api/v1`  
Envelope: `{ "success": true, "data": ..., "meta"?: ... }` or `{ "success": false, "error": { "code", "message", "details", "trace_id" } }`.

---

## 1. Public Endpoints (No Authentication Required)

### `GET /api/v1/welcome-screen`
- **Auth:** Public (rate-limited: 120 req/min).
- **Query Params:** `slug` (optional, default `'default'`), `tenantId` (optional UUID).
- **Headers:** Supports `If-None-Match` → returns `304 Not Modified` when ETag matches.
- **Response Headers:** `ETag: "<etag>"`, `Cache-Control: public, max-age=60`.
- **Behavior:** Returns only the active `PUBLISHED` version's enabled, visible, in-schedule components ordered by `sortOrder ASC`. Never exposes `DRAFT`, `ARCHIVED`, or staff metadata.

### `GET /api/v1/welcome-screen/components/:componentId`
- **Auth:** Public (rate-limited: 120 req/min).
- **Path Param:** `:componentId` (component UUID or `stableKey`).
- **Query Params:** `slug` (optional, default `'default'`), `tenantId` (optional UUID).
- **Behavior:** Returns a single component from the active `PUBLISHED` version only if it is enabled, visible, and currently within its schedule window; otherwise `404 Not Found`.

---

## 2. Admin Endpoints (Authenticated Staff + RBAC)

All admin endpoints require:
- Valid Admin JWT (`Authorization: Bearer <token>`) via `AdminJwtAuthGuard`
- Explicit permission via `PermissionsGuard` (`@Permissions(...)`)
- Audit trail via `SecurityAuditService`

| Method | Path | Permission | Description |
| --- | --- | --- | --- |
| `GET` | `/api/v1/admin/welcome-screen` | `mobile_config.read` | Get screen metadata, current `DRAFT` version + components (supports `?slug=&tenantId=&page=&limit=`), and `publishedSummary`. |
| `GET` | `/api/v1/admin/welcome-screen/preview` | `mobile_config.read` | Preview current `DRAFT` in exact public response format (`isPreview: true`). |
| `GET` | `/api/v1/admin/welcome-screen/versions` | `mobile_config.read` | List version history (`DRAFT`, `PUBLISHED`, `ARCHIVED`, `ROLLED_BACK`). |
| `POST` | `/api/v1/admin/welcome-screen/publish` | `mobile_config.publish` | Atomically validate & publish current `DRAFT`, archive previous `PUBLISHED`, invalidate Redis cache. |
| `POST` | `/api/v1/admin/welcome-screen/versions/:versionId/rollback` | `mobile_config.publish` | Atomically clone & publish a prior version. |
| `POST` | `/api/v1/admin/welcome-screen/components` | `mobile_config.update` | Create a new component inside the current `DRAFT` version. |
| `GET` | `/api/v1/admin/welcome-screen/components/:componentId` | `mobile_config.read` | Retrieve a single component (with media) for independent editing. |
| `PATCH` | `/api/v1/admin/welcome-screen/components/:componentId` | `mobile_config.update` | Update component fields, status, visibility, style/content config, schedule, or navigation. Supports optional `expectedRevision` for optimistic concurrency. |
| `DELETE` | `/api/v1/admin/welcome-screen/components/:componentId` | `mobile_config.update` | Safely delete a component from the current `DRAFT` version and normalize sort order. |
| `PATCH` | `/api/v1/admin/welcome-screen/components/reorder` | `mobile_config.update` | Atomically reorder components in the current `DRAFT` via `{ componentIds: string[] }`. |
| `POST` | `/api/v1/admin/welcome-screen/components/:componentId/media` | `mobile_config.update` | Attach or replace media on a draft component (referencing uploaded media URL/storageKey). |
| `DELETE` | `/api/v1/admin/welcome-screen/components/:componentId/media/:mediaId` | `mobile_config.update` | Remove a media item from a draft component. |
| `POST` | `/api/v1/admin/media/upload?folder=welcome` | `mobile_config.update` \| `cms.manage` \| `ad_placements.manage` | Existing binary upload endpoint extended with `folder=welcome` + magic-byte validation. |
