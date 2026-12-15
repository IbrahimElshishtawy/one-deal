# Deal One — Enterprise System Completion & Production Refactoring Plan

**Purpose:** A controlled, evidence-based implementation program for completing the existing Deal One platform across Admin Dashboard, Buyer/Seller Flutter applications, NestJS backend, database, commerce, payments, security, and operations.

**Execution environment:** Antigravity IDE  
**Repository:** Use the currently opened Deal One workspace. Do not assume paths; discover and verify them.  
**Primary design reference:** The user's downloaded System Design file in the workspace. The latest-added section containing database tables, relationships, permissions/RBAC, and diagrams is especially important.

---

# 1. Mission and non-negotiable principles

You are acting as a Principal Software Architect, Senior Backend Engineer, Senior Flutter Engineer, Admin Dashboard Engineer, Application Security Engineer, Database Engineer, QA Engineer, and DevOps/Performance Engineer.

Your mission is to **complete and production-harden the existing Deal One system**. This is not a greenfield project.

## 1.1 Existing stack — verify before relying on it

Known project context suggests:

- Backend: NestJS + Fastify + Prisma + PostgreSQL/PostGIS + Redis/BullMQ.
- Mobile: Flutter + Riverpod + Dio + GoRouter.
- Admin: an existing web dashboard; identify its actual framework, structure, authentication, routes, and API integration.
- Existing modules may include authentication, accounts, seller applications/verification, listings, favorites, chat, bookings, RFQ/quotations, cart, activity hub, notifications, admin operations, admin authentication, and security audit.
- Existing seller authorization and admin authorization mechanisms may already exist.

These are discovery hints, **not permission to assume that every item is complete or current**. Verify all of them in the checked-out code and current database schema.

## 1.2 Absolute rules

1. Do not rebuild the platform from scratch.
2. Do not replace the existing architecture merely because another architecture is fashionable.
3. Preserve working modules, existing user data, API compatibility, UI patterns, and migration history unless a verified defect requires a controlled change.
4. Do not create duplicate User, Account, Seller, Listing, Product, Inventory, Address, Payment, Role, Permission, Session, or Audit entities when an equivalent already exists. Extend/reuse existing domain models.
5. Do not invent endpoints, models, permissions, UI screens, business rules, or successful test results.
6. Never trust the client for identity, role, ownership, price, discount, shipping cost, payment status, seller approval, stock, or order state.
7. Authorization must be enforced on the backend for every protected operation. Hiding a button in the UI is not authorization.
8. Never log access tokens, refresh tokens, passwords, OTPs, payment secrets, private documents, or full sensitive payment proofs.
9. Do not store money using floating-point types. Use the existing currency/decimal strategy after verifying it; document precision and rounding rules.
10. Do not silently delete data, tables, migrations, endpoints, or features.
11. Do not disable tests, weaken validation, bypass guards, or mark failing tests as passed.
12. Do not introduce microservices, Kafka, Kubernetes, or additional infrastructure without evidence that the current architecture needs them.
13. Do not run destructive production commands, production migrations, or real-money transactions.
14. Keep buyer, seller, and admin trust boundaries separate, even if one human account can have multiple capabilities.
15. Do not claim “production-ready” based only on compilation. Require security, integration, concurrency, migration, and operational evidence.
16. Maintain a clear implementation log and update documentation as the code changes.
17. Preserve the six marketplace sections already used by Deal One, verifying their actual identifiers and mappings in the code:
   - real_estate
   - services_engineering
   - construction_electrical
   - appliances_decor
   - cars_maintenance
   - fashion_accessories
18. Respect existing business decisions documented by the user and the design file. If two requirements conflict, stop and document the conflict instead of silently choosing one.

---

# 2. First action: locate and understand the design reference

Before changing code:

1. Inspect the entire workspace and identify:
   - Backend repository/root.
   - Flutter application root.
   - Admin dashboard root.
   - Shared packages, generated clients, infrastructure, scripts, tests, and documentation.
2. Locate the user's downloaded System Design document. Search workspace documentation and files for likely names such as:
   - `Deal_One_System_Design`
   - `System_Design`
   - `Database_Design`
   - `RBAC`
   - `Permissions`
   - `ERD`
   - `Architecture`
3. Search all relevant Markdown, PDF, DOCX, image/diagram, Mermaid, SQL, Prisma, and spreadsheet references.
4. Identify the **latest-added section** of the design file. Pay special attention to:
   - Database tables and columns.
   - Primary/foreign keys and relationships.
   - Role definitions.
   - Permission catalog and role-permission matrix.
   - Scope/ownership rules.
   - Admin dashboard navigation and access visibility.
   - Buyer and seller workflows.
   - Commerce, checkout, payment, shipping, cancellation, refund, and audit diagrams.
5. Read the whole document, not just the last section. The newest section may depend on earlier definitions.
6. If multiple candidate design files exist, compare names, timestamps, versions, and contents. Do not arbitrarily choose one. Record which one is authoritative and list conflicting/older documents.
7. If the file cannot be found, do not pretend it was read. Report the exact search locations and ask the user to place it in the workspace or provide its path. Continue only with a clearly marked preliminary repository inventory if useful.
8. Treat the design file as the user's intended product/system specification, but validate it against the real code and data. It is not permission to copy every proposed table or endpoint literally.

Create:
- `docs/enterprise-completion/00-design-reference-index.md`
- `docs/enterprise-completion/01-requirements-traceability.md`

The traceability document must map each requirement to its source section/page/diagram, affected application, backend module, database model, permission, API, UI screen, test, and implementation phase.

For each statement label it:
- `CONFIRMED` — directly supported by code/schema/tests or explicit requirement.
- `INFERRED` — reasonable interpretation, not yet verified.
- `UNKNOWN` — evidence is missing.
- `CONFLICT` — sources disagree.

Do not start feature implementation until this discovery and traceability work is complete.

---

# 3. Phase 0 — Baseline repository and runtime audit

## Objective
Understand what already exists and establish a trustworthy baseline before refactoring.

## Required inspection

### Backend
- `package.json`, lockfile, NestJS modules, controllers, services, guards, decorators, DTOs, interceptors, filters, workers, queues, event/outbox infrastructure.
- Prisma schema, migrations, seeders, indexes, constraints, generated client configuration.
- Auth and admin-auth modules separately.
- Redis usage, BullMQ queues, cache policies, rate limiting, configuration validation.
- Payment modules and feature flags.
- API versioning, OpenAPI/Swagger, error response conventions.
- Deployment files, Dockerfiles, Railway/Hostinger/other hosting configuration, reverse proxy and trust-proxy settings.

### Flutter
- `pubspec.yaml`, router, app shell, feature modules, repositories, DTOs/entities, Riverpod providers/notifiers, Dio client/interceptors, secure storage, deep links, localization, themes, tests.
- Buyer navigation and seller navigation.
- Existing cart, checkout, bookings, RFQ, quotations, activity hub, orders, payments, notifications, chat, seller center, profile, and account switching.
- Identify mock/local-only repositories and fake/demo data.
- Verify all API paths against the backend.

### Admin dashboard
- Framework and build system.
- Route tree, layouts, navigation, forms, tables, filters, charts, data fetching, auth/session storage, permission gates, API client, error handling, and tests.
- Every visible navigation item and its actual route.
- Every route and its backend endpoint.
- Existing role/permission checks and whether they are only client-side.

### Database and runtime
- Compare Prisma schema with migrations and the connected development database only when safe and explicitly configured.
- Determine whether the current database is local, staging, or production before any DB command.
- Inspect table/row estimates, indexes, foreign keys, constraints, migration status, and connection pooling.
- Never print secrets or `.env` values. Report only variable names, presence/absence, and safe configuration findings.

## Baseline outputs
Create:
- `02-repository-map.md`
- `03-existing-capabilities-matrix.md`
- `04-api-contract-inventory.md`
- `05-database-current-state.md`
- `06-auth-token-session-audit.md`
- `07-admin-route-permission-audit.md`
- `08-mobile-screen-workflow-audit.md`
- `09-test-and-build-baseline.md`
- `10-risk-register.md`

For each feature classify:
`EXISTS_AND_VERIFIED`, `EXISTS_BUT_BROKEN`, `PARTIAL`, `MISSING`, `MOCK_ONLY`, `UNKNOWN`.

Record exact file paths and line ranges wherever possible.

## Gate 0
Do not begin broad implementation until:
- All three application roots are identified.
- Design reference is indexed.
- Existing modules and APIs are inventoried.
- Baseline build/test results are recorded.
- Critical data-loss/security risks are identified.
- The user can see what will be reused and what actually needs work.

---

# 4. Phase 1 — Target architecture and refactoring blueprint

## Objective
Create an incremental architecture that organizes the existing code without replacing working parts.

## Required work
1. Map the current request flow:
   `Mobile/Admin → API Client → AuthN → AuthZ → DTO Validation → Controller → Domain Service → Prisma/DB → Events/Outbox → Response/Notification`.
2. Define bounded domains based on existing modules and the design reference:
   - Identity and authentication.
   - Accounts and seller membership/verification.
   - Marketplace sections and listings.
   - Buyer activity.
   - Seller operations.
   - Cart and checkout.
   - Orders and fulfillment.
   - Payments and financial records.
   - Shipping.
   - Cancellations, returns, refunds, and disputes.
   - Notifications and messaging.
   - Admin operations and governance.
   - Audit and observability.
3. Keep a modular monolith unless measured evidence supports a different deployment boundary.
4. Keep business rules in domain/application services, not controllers or UI widgets.
5. Define module ownership and allowed dependencies. Avoid circular imports and cross-module database writes that bypass domain services.
6. Define common API response/error conventions and pagination standards without breaking clients.
7. Define consistent state machines and transition services.
8. Define event/outbox conventions for reliable asynchronous side effects.
9. Define a folder refactor plan that can be applied incrementally. Do not move every file in one giant change.
10. For every proposed refactor document:
    - Current structure.
    - Problem evidenced.
    - Target structure.
    - Files affected.
    - API/data compatibility impact.
    - Migration/rollback plan.
    - Tests required.

Create:
- `11-target-architecture.md`
- `12-module-ownership-and-dependencies.md`
- `13-refactoring-sequence.md`
- `14-api-and-event-conventions.md`

## Gate 1
No large-scale file moves or rewrites until the blueprint is documented and current API compatibility is understood.

---

# 5. Phase 2 — Identity, token lifecycle, and session security

## Objective
Make authentication reliable across buyer mobile, seller mobile, and admin dashboard while preventing token confusion and session abuse.

## Token architecture requirements

First inspect the actual authentication design and token implementation. Reuse and improve it; do not create a parallel auth system without a proven need.

### Access and refresh tokens
- Short-lived access tokens.
- Longer-lived refresh credentials with rotation.
- Refresh token reuse detection where supported by the existing architecture.
- Server-side revocation/denylist/session state where required.
- Refresh token stored only in platform-appropriate secure storage:
  - Flutter: secure OS-backed storage, not plain preferences.
  - Browser admin: prefer secure, HttpOnly, Secure, SameSite cookies for refresh credentials where architecture supports it.
- Access token kept in memory where practical; never place tokens in URLs.
- Never persist secrets in logs, crash reports, analytics, or debug output.
- Use single-flight refresh so simultaneous expired requests do not trigger multiple refresh operations.
- Queue/replay eligible requests safely after refresh; never replay non-idempotent payment/checkout operations without idempotency protection.
- Handle refresh failure by clearing the local authenticated state, revoking/ending the session where possible, and returning the user to a safe login state.
- Prevent infinite refresh loops.
- Handle app restart, browser reload, expired sessions, logout, password change, account suspension, and admin staff deactivation.
- Ensure token `iss`, `aud`, `sub`, `exp`, `iat`, `jti`, token type, and relevant session claims are validated consistently.
- Use distinct audiences/issuers or equivalent strict separation for customer and admin authentication if both token types exist. Never allow a customer token to pass an admin guard or vice versa.
- Verify signing algorithm and key management. Never accept an algorithm selected by an untrusted token header.
- Rotate signing keys safely with a documented overlap strategy if key rotation is supported.
- Apply rate limits and abuse protection to login, OTP, password reset, refresh, and sensitive session endpoints.

### Session model
A session must represent a specific authenticated device/browser session. Reuse the current session model if it exists.

Track only necessary metadata, for example:
- Session UUID.
- User/staff subject.
- Token/session identifier (`jti` or equivalent).
- Device/app/browser label where available.
- Created, last-used, expiry, and revoked timestamps.
- Revocation reason.
- Safe IP/device metadata only when justified by security and privacy requirements.

Provide secure session lifecycle:
- Login creates/establishes a session.
- Refresh rotates credentials and updates the session atomically.
- Logout revokes the current session.
- Logout-all revokes all eligible sessions.
- Admin can revoke sessions only with explicit permission and audit logging.
- Password/security changes may revoke sessions according to policy.
- Suspended/deactivated accounts cannot continue using old sessions.

### Buyer/seller role context
A user may be a buyer and may also hold approved seller capabilities/accounts. Do not create unrelated duplicate identities for buyer and seller.
- The backend determines active account membership and approved seller capabilities.
- UI role switching changes the operational context, not the user's trusted identity or backend privileges.
- Pending seller applications must not grant seller operations.
- Multiple seller accounts/branches must be scoped by verified membership and permissions.
- Every seller request must verify ownership/membership at object level.

### Admin authentication
- Preserve the actual separate admin authentication boundary if present.
- Enforce MFA/TOTP or the security policy defined in the design.
- Use secure refresh cookie handling if browser-based.
- Apply session revocation, staff status checks, permission checks, and audit logs.
- Do not reuse mobile customer JWT validation as a shortcut for admin access.

## Required tests
- Expired access token.
- Valid refresh.
- Invalid/revoked refresh.
- Refresh-token reuse.
- Two or more simultaneous refresh attempts.
- Logout current session.
- Logout all sessions.
- User suspension after token issuance.
- Buyer token against admin endpoint.
- Admin token against buyer endpoint.
- Seller pending/approved/revoked capability.
- Cross-account seller access.
- XSS/CSRF considerations for browser cookie design.
- No token leakage in logs or crash reports.

Create:
- `15-authentication-and-token-design.md`
- `16-session-lifecycle-and-revocation.md`
- `17-auth-security-test-matrix.md`

---

# 6. Phase 3 — RBAC, permissions, ownership, and Admin Dashboard foundation

## Objective
Implement the exact permission model from the design reference, reconciled with existing backend authorization.

## Permission source of truth
- Extract the complete roles, permissions, role-permission links, user overrides, account/branch scopes, and admin staff roles from the design file and current code/database.
- The database/backend is authoritative.
- The dashboard consumes a safe permission/capability representation from the API.
- Never trust a permission list sent by the browser/mobile client.

## Permission matrix
For every role and resource, document actions such as:
- view/list/detail.
- create.
- update.
- delete/archive.
- publish/unpublish.
- approve/reject.
- assign/unassign.
- export.
- refund/revoke payment approval.
- manage settings.
- manage staff/roles/permissions.

Do not blindly create these permissions if the design uses different names. Normalize only with a documented mapping.

## Scope rules
Implement and test:
- Platform-wide scope.
- Admin team/department scope if present.
- Seller account scope.
- Seller branch scope.
- Own resource scope.
- Assigned resource scope.
- Section/category scope.
- Explicit exceptions from the design.

Every object-level query and mutation must enforce ownership/scope in the service or a centralized policy layer. Do not fetch a record globally and rely only on the frontend to hide it.

## Admin dashboard
Build on the existing dashboard:
- Preserve its design system and existing working pages.
- Make navigation items reflect actual permissions.
- Guard routes and actions, but keep backend authorization authoritative.
- Use clear loading, empty, error, unauthorized, and retry states.
- Add server-driven pagination/filtering/sorting for large datasets.
- Avoid loading all records into the browser.
- Ensure dangerous actions require confirmation and appropriate permission.
- Record administrative actions in an immutable/append-only audit trail where appropriate.

Map the design file's navigation and permission matrix to actual dashboard routes. Do not invent menu sections merely to make the sidebar look complete.

Create:
- `18-rbac-permission-catalog.md`
- `19-role-scope-matrix.md`
- `20-admin-navigation-route-map.md`
- `21-admin-authorization-tests.md`

---

# 7. Phase 4 — Database integrity and safe schema evolution

## Objective
Align the existing schema with the design without duplicating entities or destroying data.

## Required audit
For every table/model:
- Domain ownership and purpose.
- Primary key.
- Foreign keys.
- Unique constraints.
- Nullability/defaults.
- Check constraints.
- Indexes and query paths.
- Delete/update behavior.
- Tenant/account/branch ownership.
- Sensitive data classification.
- Lifecycle/status.
- Migration history.
- Existing application consumers.

Classify every proposed design table:
- Already exists and matches.
- Exists but needs extension.
- Exists under a different name.
- Partially exists across multiple models.
- Truly missing.
- Not required / conflicts with current design.

## Migration rules
- Preserve historical migrations.
- Use additive migrations where possible.
- Backfill in controlled batches for large tables.
- Avoid long blocking locks on hot tables.
- Use expand-and-contract for breaking schema changes.
- Include rollback or forward-recovery strategy.
- Test migrations against a production-like PostgreSQL environment.
- Verify foreign keys and data integrity after backfills.
- Do not use `db push` as a production migration strategy.
- Verify PgBouncer/connection-pool compatibility and migration locking strategy.
- Do not run migration commands against production without explicit user authorization.

## Data and finance
- Never use float/double for currency.
- Document currency, precision, rounding, tax, discount, fee, shipping, commission, and refund rules.
- Distinguish current values from immutable historical snapshots.
- Do not overwrite financial history to represent a new state.
- Use append-only financial/audit events where appropriate.
- Prevent orphaned payment/order/ledger records.
- Add constraints where they can enforce real invariants.

Create:
- `22-database-gap-analysis.md`
- `23-schema-change-plan.md`
- `24-data-backfill-and-rollback-plan.md`
- `25-financial-data-integrity.md`

---

# 8. Phase 5 — Complete buyer and seller commerce workflows

## Objective
Connect real mobile UI, backend contracts, and database behavior for each workflow. Do not leave fake or local-only operations presented as successful server operations.

## Buyer journey
Implement/verify the complete flow:
1. Browse/search/filter listings.
2. Open listing details.
3. Check availability/stock/variants where applicable.
4. Contact seller or use the relevant section workflow.
5. Add/remove/update cart items.
6. See server-calculated cart summary.
7. Select address.
8. Request/validate shipping quote where applicable.
9. Choose an available payment method.
10. Confirm checkout.
11. Receive an order/operation reference.
12. Complete payment or follow the payment instructions.
13. Track seller confirmation, processing, shipping, delivery, and completion.
14. Request cancellation/return/refund/dispute according to the state and policy.
15. Receive reliable notifications and see operation history.

## Seller journey
1. Seller application and verification.
2. Admin approval per section/capability as defined by the design.
3. Seller center access only when approved and active.
4. Manage listings, variants, stock, availability, and prices.
5. Receive incoming orders/RFQs/bookings in a seller-scoped operations center.
6. Accept/reject/prepare orders according to allowed transitions.
7. Add shipment/tracking details if seller-managed shipping.
8. Review eligible bank-transfer/wallet-transfer proofs when policy allows.
9. See payment and settlement state without being able to forge paid status.
10. Manage cancellation/return requests within permission and policy.
11. View analytics derived from real records, not fabricated values.

## Multi-vendor rules
Honor the approved design decisions:
- Payment methods: mixed (support the actual configured methods).
- Shipping responsibility: both seller and platform.
- Multi-vendor checkout: separate seller orders/checkouts.
- Transfer review: seller and admin may review according to permissions; this does not mean both must approve every transaction.
- Cancellation: policy depends on order state.
- Shipping calculation: mixed policy (fixed, zone, weight, or provider quote where configured).

Do not assume all these workflows are already implemented. Compare the design, actual schema, backend, and UI first.

## Cart and checkout invariants
- The server recalculates prices, discounts, stock, shipping, and totals.
- Client-provided prices are never authoritative.
- Cart addition does not reserve stock unless the documented business rule explicitly says so.
- Checkout validates that each selected item belongs to the authenticated buyer's cart and the intended seller.
- Multi-vendor orders must be separated by seller according to the design.
- Use database transactions for atomic order creation and stock reservation.
- Protect against concurrent stock overselling.
- Use idempotency keys for checkout creation.
- Store a request hash so the same idempotency key cannot be reused with a different payload.
- Remove only successfully checked-out cart items.
- Persist immutable order-item snapshots for title/variant/price/quantity and other legally/business relevant facts.
- Never trust a cart summary calculated only from the currently loaded page.

## State machines
Create explicit transition maps for:
- Cart/checkout.
- Order.
- Payment.
- Shipment.
- Cancellation.
- Return.
- Refund.
- Dispute, if included in the approved scope.

All transitions must be validated server-side, atomic where needed, authorized, and auditable. Invalid or repeated transitions must return consistent errors.

Create:
- `26-buyer-journey-contract.md`
- `27-seller-journey-contract.md`
- `28-commerce-state-machines.md`
- `29-commerce-api-contracts.md`
- `30-commerce-concurrency-and-idempotency.md`

---

# 9. Phase 6 — Payments, payment sessions, fraud controls, and financial safety

## Objective
Build a secure payment lifecycle. Do not mark payments as paid based on a client redirect, screenshot upload, or unverified request.

## Important UUID/session design

Use cryptographically secure UUIDs (UUIDv4 or UUIDv7 where supported and appropriate) as opaque identifiers for the relevant records, such as:
- Checkout attempt.
- Payment attempt.
- Payment session.
- Idempotency record.
- Provider event correlation where applicable.

A UUID is an identifier, **not an authorization mechanism and not fraud prevention by itself**.

Every payment/session operation must also verify:
- Authenticated principal.
- Ownership of the checkout/order/payment.
- Session-to-payment relationship.
- Expected payment method and provider.
- Amount and currency.
- Current state and expiry.
- Idempotency key/request hash.
- Provider signature/reference where applicable.
- Whether the session has already been consumed, completed, expired, or revoked.

Never accept a UUID from the client as proof that the caller owns the payment.

## Payment attempt/session lifecycle
Define a state machine appropriate to each real payment method, for example:
`CREATED → PENDING/REQUIRES_ACTION → PROCESSING → SUCCEEDED | FAILED | EXPIRED | CANCELLED`
and separate refund states:
`REFUND_REQUESTED → REFUND_PROCESSING → REFUNDED | PARTIALLY_REFUNDED | REFUND_FAILED`.

Do not force these exact labels if existing provider/domain states differ; document the mapping.

A payment session should:
- Be created server-side.
- Be linked to exactly the intended checkout/order/payment attempt.
- Have a limited expiry.
- Be bound to the authenticated buyer and expected amount/currency.
- Be single-use where the provider/workflow supports it.
- Be invalidated after success, cancellation, expiry, or risk-triggered revocation.
- Reject replay and cross-user/session reuse.
- Be idempotent under safe retry.
- Not be regenerated blindly when an existing valid attempt should be resumed.

## Payment methods
Implement only methods actually approved/configured:
- Cash on delivery, if supported.
- Bank transfer.
- Wallet transfer.
- Online payment gateway.

### Manual transfer
- Buyer uploads proof to private storage.
- Uploading proof means `AWAITING_REVIEW`, never `PAID`.
- Validate file size, type, magic bytes, malware scanning strategy, access policy, and storage privacy.
- Seller/admin review is permission-controlled.
- Record reviewer, decision, timestamp, reason, evidence reference, and previous state.
- Preserve append-only review history.
- Prevent conflicting concurrent decisions with optimistic locking/version checks or equivalent atomic transition.
- Admin intervention must be auditable.
- Do not let a seller approve a transfer belonging to another seller/account.

### Online gateway
- Verify webhook signature using provider-specific documented verification.
- Validate event identity, provider account, amount, currency, payment reference, and order/attempt mapping.
- Deduplicate webhook events using a unique provider event ID.
- Handle out-of-order, duplicated, delayed, and retried webhooks.
- Never trust browser return/redirect parameters as proof of payment.
- Reconcile provider status for ambiguous outcomes.
- Use timeouts and bounded retries; do not blindly create a second charge after timeout.

### COD
- Order payment due and actual collection are distinct.
- Record collection evidence and actor at the appropriate fulfillment stage.
- Do not mark COD as collected merely because an order is delivered in a client request.

## Financial ledger and refunds
- Keep payment attempts, successful captures/collections, refunds, fees, discounts, commissions, shipping charges, and settlements distinguishable.
- Use immutable transaction records or a ledger pattern appropriate to the existing system.
- Refund must reference the original successful payment/collection.
- Enforce amount limits and currency equality.
- Prevent duplicate refunds and over-refunds.
- Partial refunds must be explicitly modeled if supported.
- Reconcile internal records with provider statements/events.
- Admin refund permissions must be separate from read permissions.
- Seller must never be able to fabricate provider confirmation or silently edit financial history.

## Abuse and fraud controls
Use layered, explainable controls:
- Rate limiting per account/session/IP where appropriate.
- Checkout/payment velocity checks.
- Repeated failed attempt detection.
- Amount/currency mismatch detection.
- Duplicate order/payment detection.
- Session replay detection.
- Risk flags and manual review where needed.
- Device/IP metadata only as permitted and necessary.
- Audit trail for risk decisions.
- Avoid automatically accusing or permanently blocking users based on a single weak signal.

Create:
- `31-payment-domain-and-state-machine.md`
- `32-payment-session-and-uuid-design.md`
- `33-gateway-webhook-and-reconciliation.md`
- `34-manual-transfer-review.md`
- `35-refund-ledger-and-cod.md`
- `36-payment-threat-model-and-tests.md`

---

# 10. Phase 7 — Shipping, cancellation, returns, and fulfillment

## Shipping
Support the approved mixed responsibility:
- Seller-managed shipping.
- Platform-managed shipping.

Support configured pricing strategies where required:
- Fixed.
- Zone-based.
- Weight-based.
- Provider quote/API.

Requirements:
- Quote must be calculated or validated by the backend.
- Quote expiry and price snapshot.
- Address/zone validation.
- Shipping provider timeouts and safe retries.
- No invented shipping quote when provider lookup fails.
- Fallback only if the active policy explicitly allows it.
- Tracking events must be authenticated and auditable.
- Seller must not modify platform-controlled shipping policy.
- Buyer sees accurate fulfillment state and estimated dates only when supported by evidence.

## Cancellation/return/refund separation
Do not treat these as synonyms:
- Cancellation before fulfillment.
- Return after dispatch/delivery.
- Refund as a financial operation.
- Dispute as a contested case.

The policy must depend on order state and the approved design. Enforce state transitions and inventory effects exactly once. Preserve history.

Create:
- `37-shipping-domain-and-api.md`
- `38-fulfillment-cancellation-return.md`

---

# 11. Phase 8 — Admin dashboard completion

## Objective
Complete the existing admin experience as an operational control plane, backed by real APIs and server-side permissions.

## Required process
1. Map every design-file admin module to existing dashboard pages/routes and backend endpoints.
2. Mark missing, partial, broken, and complete items.
3. Reuse existing components/design tokens and preserve consistent UX.
4. Implement real API integration; remove fake metrics/demo data from production paths.
5. Ensure all tables use server-side pagination, sorting, filtering, and search.
6. Ensure detail screens expose only data allowed by the current permission/scope.
7. Add clear states for loading, empty, failure, forbidden, stale data, and retry.
8. Use confirmation and reason capture for sensitive actions.
9. Display immutable history for important operational/financial actions.
10. Do not let admin UI bypass business state machines.

## Admin modules to map against the design
Include only modules actually required by the design and supported by the platform:
- Dashboard and operational metrics.
- Users/accounts.
- Seller applications and section-level approvals.
- Listings/moderation.
- Marketplace sections/categories.
- Orders and fulfillment.
- Payments, transfer reviews, refunds, and reconciliation.
- Shipping policies/providers.
- Bookings/RFQs/quotations where applicable.
- Chat/reports/support where applicable.
- Notifications and content management.
- Staff, roles, permissions, scopes.
- Audit/security logs.
- Platform settings and feature flags.

For each page document:
`Route | Menu item | Required permission | API | Data scope | Actions | Audit event | Tests`.

Create:
- `39-admin-dashboard-gap-matrix.md`
- `40-admin-screen-api-permission-map.md`
- `41-admin-operations-acceptance-tests.md`

---

# 12. Phase 9 — Flutter buyer and seller app completion

## Buyer app
- Preserve current visual language and navigation unless a documented usability defect requires change.
- Connect every production screen to a real repository/API.
- Use Riverpod consistently with the existing project conventions.
- Use typed entities/DTOs and explicit loading/error/empty states.
- Keep token handling centralized in the existing Dio client/interceptors.
- Avoid duplicating refresh logic in feature repositories.
- Ensure checkout/payment calls have idempotency and safe retry semantics.
- Do not retry a charge or checkout blindly after a timeout.
- Display authoritative order/payment state from the server.
- Ensure deep links cannot bypass authentication or ownership checks.
- Add accessibility, localization, responsive layout, and form validation consistent with the current design.

## Seller app
- Respect seller approval and section-level capabilities.
- Keep buyer and seller operations clearly separated.
- Seller mode must not grant permissions merely because the user toggles the UI.
- Use seller/account/branch context selected from server-authorized memberships.
- Ensure incoming requests, RFQs, bookings, orders, messages, and payment reviews are scoped.
- Provide accurate inventory, listing, order, shipping, and payment states.
- Do not display fabricated analytics or sales numbers.

## Shared mobile foundations
- Centralized API client.
- Single-flight token refresh.
- Secure storage.
- Consistent API error mapping.
- Request cancellation and timeouts.
- Pagination and debounced search.
- Offline/cache policy that never treats stale financial state as authoritative.
- Observability without sensitive data leakage.
- Unit, widget, integration, and regression tests.

Create:
- `42-buyer-mobile-completion.md`
- `43-seller-mobile-completion.md`
- `44-mobile-auth-and-api-integration.md`
- `45-mobile-acceptance-tests.md`

---

# 13. Phase 10 — Notifications, background jobs, and reliable events

## Objective
Ensure important state changes reliably reach the right users and operational systems.

- Use transactional outbox for events that must not be lost after DB commit.
- Avoid sending notifications inside a DB transaction before commit.
- Implement bounded retry with exponential backoff and jitter.
- Recover stuck processing records safely.
- Make consumers idempotent.
- Track attempt count, last error safely, next retry time, and terminal failure.
- Avoid duplicate push/email/SMS where idempotency is possible.
- Do not treat a provider response indicating failure as success.
- Cache provider auth tokens where appropriate and use request timeouts.
- Add notification preferences only if required by the design and product rules.
- Ensure private RFQ/order/payment data is never sent to unauthorized recipients.
- Add dead-letter/failed-event operational visibility and safe replay controls.

Create:
- `46-outbox-worker-reliability.md`
- `47-notification-delivery-and-privacy.md`

---

# 14. Phase 11 — Performance, scale, and resilience

## Objective
Prepare for real concurrent usage and growth without premature infrastructure complexity.

## Measure first
Establish realistic workload assumptions and load-test scenarios. Do not claim capacity without measurements.

## Backend/database
- Inspect slow queries and query plans.
- Add indexes only for demonstrated query paths.
- Avoid N+1 queries and unbounded includes.
- Use cursor pagination for large/high-volume feeds.
- Bound page sizes and validate every query parameter.
- Use connection pooling correctly.
- Set request, DB, Redis, and provider timeouts.
- Use transactions and row locks/optimistic concurrency only where needed.
- Protect hot counters and stock updates against races.
- Keep Redis as cache/coordination where appropriate, not the source of truth for money or inventory.
- Apply cache invalidation/versioning deliberately.
- Add backpressure and queue concurrency limits.
- Ensure worker retries cannot duplicate business effects.
- Review memory and CPU behavior under load.

## Mobile and dashboard
- Avoid loading large collections into memory.
- Use paginated APIs and image caching.
- Avoid unnecessary rebuilds and repeated requests.
- Debounce search and cancel obsolete requests.
- Keep dashboard analytics aggregation server-side.
- Avoid polling at excessive frequency; use existing realtime mechanisms only where justified.

## Reliability
- Health/readiness endpoints.
- Graceful shutdown.
- Worker health and queue lag.
- Database/Redis connection monitoring.
- Structured logs with correlation IDs.
- Metrics for latency, errors, queue depth, payment outcomes, and checkout failures.
- Alerting thresholds based on measured baselines.
- Backup/restore and disaster recovery validation.

Create:
- `48-performance-baseline-and-load-plan.md`
- `49-query-and-index-review.md`
- `50-observability-and-reliability.md`
- `51-backup-restore-and-disaster-recovery.md`

---

# 15. Phase 12 — Security verification and production readiness

## Security checklist
- OWASP API risks including BOLA/IDOR, broken authentication, property-level authorization, resource exhaustion, function-level authorization, SSRF, injection, and unsafe consumption of third-party APIs.
- DTO validation and strict parsing.
- Rate limits and abuse protection.
- CORS/CSRF/cookie policy.
- Secure headers and TLS termination assumptions.
- Secret management and environment validation.
- File upload and private object storage controls.
- PII encryption/masking/retention.
- Admin MFA and session revocation.
- Audit logging for sensitive operations.
- Webhook signature verification and replay protection.
- Dependency and container vulnerability scans.
- No secrets in Git history or build artifacts.
- No debug endpoints or verbose production errors.
- Least-privilege DB and infrastructure credentials.

## Required test layers
- Unit tests.
- Integration tests with PostgreSQL and Redis as appropriate.
- API E2E tests.
- Flutter unit/widget/integration tests.
- Dashboard component/route tests.
- Migration tests.
- Authorization matrix tests.
- Concurrency/race tests.
- Payment/webhook idempotency tests.
- Load and soak tests.
- Backup restore test.
- Regression suite across all existing modules.

## Production readiness gate
Do not call the system production-ready until:
- Critical/high security issues are closed or explicitly accepted with mitigations.
- All critical buyer/seller/admin journeys pass.
- Payment and financial invariants are tested.
- Migration and rollback/forward-recovery plans are verified.
- No cross-user/cross-seller/cross-admin-scope data leakage is found.
- Observability, backups, alerting, and incident procedures exist.
- Load tests meet agreed targets.
- Secrets and production configuration are validated.
- Deployment and rollback are rehearsed in staging.

Create:
- `52-security-verification-report.md`
- `53-release-readiness-checklist.md`
- `54-production-runbook.md`

---

# 16. Implementation execution protocol — how Antigravity must work

This section governs every implementation phase.

## 16.1 Do not attempt the entire platform in one giant task
Work in small, reviewable vertical slices. Each slice should connect:
`UI → API contract → authentication → authorization → domain logic → DB → event/notification → tests`.

## 16.2 Before each slice
Write a short implementation plan:
1. User/business outcome.
2. Existing files/modules to reuse.
3. Exact files expected to change.
4. API/database changes.
5. Permission and ownership requirements.
6. Token/session implications.
7. Failure and concurrency cases.
8. Tests to add/run.
9. Rollback or recovery plan.

## 16.3 During implementation
- Make the smallest coherent change.
- Do not mix unrelated refactors with feature work.
- Keep controllers thin.
- Keep domain rules in services/state machines.
- Validate every external input.
- Enforce permissions and ownership server-side.
- Use transactions for multi-record invariants.
- Use idempotency for retriable side effects.
- Use outbox for reliable async events.
- Update API clients and documentation in the same slice.
- Preserve backwards compatibility or document a coordinated versioned change.
- Never silently change response shapes consumed by Flutter or dashboard.

## 16.4 After each slice
Run the relevant:
- Formatter.
- Linter/static analysis.
- Type checks/build.
- Unit tests.
- Integration/E2E tests.
- Migration validation.
- Security/authorization tests.
- Client tests.

Report exact commands and actual exit codes. If a command was not run, state `NOT RUN`. If a test fails, do not hide it or change the test to make the implementation appear successful.

## 16.5 Git discipline
- Inspect `git status` before work.
- Never overwrite user changes.
- Do not reset, clean, force checkout, or discard files.
- Keep changes logically grouped.
- Do not create commits unless the user asks.
- Summarize changed files and migrations at each checkpoint.

## 16.6 User approval gates
Stop and request approval before:
- Destructive data/schema changes.
- Removing or renaming public API contracts.
- Changing authentication/token claims or signing-key strategy in a way that invalidates active sessions.
- Enabling real payment providers or real-money flows.
- Running migrations against staging/production.
- Changing production infrastructure or secrets.
- Deploying to production.
- Any action with irreversible external side effects.

---

# 17. Recommended implementation order

After Phase 0 discovery and Phase 1 architecture are complete, prioritize based on actual risk and dependencies. The default order is:

1. Critical security and authentication/token defects.
2. Admin/customer authentication boundary and session lifecycle.
3. RBAC and object-level ownership/scope.
4. Database integrity and safe migrations.
5. Core backend state machines and API contracts.
6. Buyer cart/checkout/order flow.
7. Payment attempts/sessions, idempotency, webhook/reconciliation, and manual review.
8. Seller order/fulfillment workflows.
9. Shipping, cancellation, return, refund.
10. Admin operational dashboard integration.
11. Buyer Flutter integration.
12. Seller Flutter integration.
13. Notifications/outbox reliability.
14. Performance/load/resilience.
15. Final security and production-readiness audit.

This is a dependency-aware default, not a rigid sequence. If the audit proves another order is safer, explain the evidence and propose the change before proceeding.

---

# 18. Final deliverables and progress tracking

Maintain:
- `docs/enterprise-completion/README.md`
- All numbered documents listed above.
- `PROGRESS.md` with phase status.
- `DECISIONS.md` with decisions and rationale.
- `RISKS.md` with severity, impact, owner, mitigation, and status.
- `API_COMPATIBILITY.md`.
- `MIGRATION_LOG.md`.
- `TEST_EVIDENCE.md`.

For every phase use:
- `NOT_STARTED`
- `AUDITING`
- `READY_FOR_APPROVAL`
- `IN_PROGRESS`
- `BLOCKED`
- `VERIFICATION_FAILED`
- `VERIFIED`
- `ACCEPTED_WITH_RISK`

A phase is `VERIFIED` only when its acceptance criteria and evidence are recorded.

## Required progress report format

### Phase
Name and status.

### What existed before
Verified files/modules/contracts.

### What changed
Exact files and behavior.

### Database
Models/migrations/constraints/indexes and data safety.

### APIs
Routes/methods/request/response/auth requirements.

### Token/session impact
Refresh, revocation, session binding, retry behavior.

### Permissions
Required permissions and object-level scope.

### UI
Buyer, seller, and admin screens affected.

### Tests
Commands, counts, pass/fail, and anything not run.

### Risks/blockers
Known remaining issues.

### Next smallest slice
One clearly scoped next task.

---

# 19. Initial task to execute now

**Start with Phase 0 only.**

1. Locate and read the complete System Design reference in the workspace, including the latest database/permissions/diagram section.
2. Inspect the existing backend, Flutter app, and admin dashboard.
3. Inspect the current Prisma schema/migrations and auth/token/session implementation.
4. Map the real buyer, seller, and admin workflows.
5. Produce the Phase 0 documents and a prioritized risk register.
6. Compare the design requirements against existing implementation.
7. Identify what can be reused, what is broken, what is partial, and what is genuinely missing.
8. Highlight all conflicts and unknowns, especially around checkout, payment, UUID/session behavior, seller approvals, admin roles, and token boundaries.
9. Present the recommended Phase 1–12 implementation sequence with dependencies and acceptance criteria.

**Do not implement features, edit source code, alter schemas, create migrations, install packages, or change configuration during this initial task.** Documentation outputs for the audit are allowed. Preserve all user changes.

At the end, provide a concise executive report and wait for explicit user approval before starting implementation.

---

# 20. Final quality standard

The target is not “the app builds.” The target is a coherent marketplace where:

- Buyer, seller, and admin experiences work end-to-end.
- All clients use real, versioned, documented backend contracts.
- Authentication and token/session lifecycle are secure and predictable.
- Every action is authorized server-side and scoped to the correct user/account/branch.
- Checkout and payment are idempotent, auditable, and concurrency-safe.
- UUIDs identify operations but never replace authorization or fraud controls.
- Financial records cannot be silently forged, duplicated, or overwritten.
- Orders, shipping, cancellation, returns, and refunds follow explicit state machines.
- Existing data and working features are preserved.
- The system remains observable, testable, maintainable, and scalable under measured load.
- No module is declared complete without evidence.
