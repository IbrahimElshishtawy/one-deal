# Deal One — Master System Design & Architecture Discovery
## Part 3: Security, Reliability, Roadmap, Risk Register & Owner Decisions

---

## 1. Security & Reliability Assessment (#17)

1. **RBAC & Guard Enforcement**: All admin endpoints guarded by `AdminJwtAuthGuard` + `PermissionsGuard` + `@Permissions(...)`; never rely on hiding UI buttons in Flutter or Admin Web.
2. **Seller Ownership (BOLA/IDOR Protection)**: Always derive `accountId` from JWT `user.id` (`resolveSellerAccountId(userId)`) — never accept `sellerId` from client query/body.
3. **User & Location Privacy**:
   - Listing owner phone numbers remain hidden until `POST /listings/:id/contact` (daily quota + auth).
   - `SectionDetailConfig.locationConfig.maskExactLocation` allows hiding exact coordinates for sensitive sections (e.g., Fashion) while allowing Google Maps navigation for Real Estate/Cars/Maintenance.
4. **Idempotency & Concurrency**:
   - Emergency requests enforce `@unique idempotencyKey` to prevent duplicate dispatches on network retry.
   - Provider assignment uses atomic status transition checks to prevent race conditions.
5. **Audit Logging**: Every admin mutation writes to `AuditLog` (`actorType='staff'`, `action`, `targetEntity`, `targetId`, `diffPayload`). No PII/secrets in logs.
6. **Background Jobs & Notifications**: Timeout reassignments and push notifications leverage existing BullMQ (`workers/`) + `NotificationsModule`.

---

## 2. Phased Implementation Roadmap (#18)

| Phase | Scope | Dependencies | Risk |
|---|---|---|---|
| **Phase 1** | Fix Price & Inventory listing (Backend pagination/filters + Flutter Empty/Error/Retry) | None | Low |
| **Phase 2** | Unified `DealOneListingCard` for Services + Organic Most Requested + Admin Featured Services | Additive `FeaturedServicePlacement` | Low |
| **Phase 3** | Automotive Buyer Experience: 3-tile SOS row + Emergency Request Flow + Dynamic Categories + Maintenance Discovery | Additive `EmergencyServiceType`/`Request` | Medium |
| **Phase 4** | Dynamic Listing Details across 6 Sections (Owner-aware bar + Google Maps + `SectionDetailConfig`) | Additive `SectionDetailConfig` | Medium |
| **Phase 5** | Unified Seller Automotive Dashboard (activity-gated tabs via `SectionMembership`) | Owner Approval on Business Model | Medium |
| **Phase 6** | Full Admin Dashboard Control (`/automotive-ops` + RBAC + Audit) | Backend Admin APIs | Low |
| **Phase 7** | Provider Emergency Dispatch App Flow (Online/Offline, Auto-Dispatch, Geo-Radius, WebSocket/Polling) | Owner Decision on Dispatch Policy | High |

---

## 3. Risk Register (#19)

| Risk | Severity | Mitigation |
|---|---|---|
| Legacy `SellerCategoryPermission` vs `SectionMembership` divergence | High | Keep `SectionMembership` as primary source of truth for new dashboards; maintain backwards-compatible read fallback |
| No WebSocket gateway for real-time SOS tracking | Medium | Launch with authenticated polling + push notifications; add WebSocket/SSE in Phase 7 |
| Hardcoded fallback categories in Flutter masking backend misconfiguration | Medium | Load `/automotive/categories` from backend; show clear empty/retry state instead of stale mocks |
| Admin disabling critical actions or misconfiguring section fields | Low | Enforce backend allowlist of supported actions; Admin toggles only validated keys |

---

## 4. Decisions Requiring Owner Approval (#20)

1. **Seller Business Model**: Confirm adopting **Multi-Activity via existing `SectionMembership` + `BusinessActivityType`** (supporting both single-activity and multi-activity sellers without changing registration schema).
2. **Emergency Dispatch Strategy**:
   - *Option A (Recommended for MVP)*: Manual Admin Dispatch + Provider Notification (polling-based tracking).
   - *Option B (Phase 2)*: Automated Geo-Radius Dispatch + Acceptance Timeout + Auto-Reassignment + WebSocket live tracking.
3. **Emergency Financial Link**: Should `EmergencyServiceRequest` convert into a `CommerceTransaction` (for in-app payment/commission) or remain an operational dispatch request with cash/off-platform settlement initially?
4. **Prisma Additive Migrations**: Confirm applying the additive tables (`EmergencyServiceType`, `EmergencyServiceRequest`, `FeaturedServicePlacement`, `SectionDetailConfig`) in PostgreSQL.
