# Backend Module Mapping — Structure Only (Plan)

## Method & Evidence Labels
- Source: terminal `tree -L 3 src/modules|src/core|src/workers` + `ls src/modules` in `backend/`. No source contents read, nothing moved/modified.
- OBS = observed filename/dir. HYP = inferred from naming only, unverified. REC = proposed target, not current state.
- Counts (tree, depth≤3): modules 104 dirs/363 files; core 16/40; workers 1/14. Spec files exist beside most services/controllers (omitted below unless distinctive).

## Per-Module Inventory (41)
Legend: C=controller, S=service, DTO=`dto/<name>.dto.ts` stems, M=`<mod>.module.ts` (OBS present in every module), R=repository-named files.

- **accounts** — dirs: controllers,decorators,dto,guards,services. C: accounts,+controllers/{admin-seller-applications,admin-seller-category-permissions,seller-application}. S: accounts,+services/{private-document-storage,seller-application,seller-category-permissions,seller-verification-requirements,sensitive-data-crypto}. DTO(8): create-account,create-branch,invite-member,seller-application,seller-category-permission,submit-verification,update-branch,upsert-service-area. Other: seller-application-state-machine,verification-tier.helper,guards/seller-authorization,decorators/require-seller-capability. HYP deps: categories, moderation (verification), core storage/crypto.
- **activity-hub** — dto/. C/S activity-hub. DTO: get-activity-hub-query. HYP: cross-domain aggregator.
- **admin-auth** — constants,decorators,dto,guards,services,types. C/S admin-auth; S+staff-session,totp. DTO: admin-auth. Guards: admin-jwt-auth,permissions,user-or-admin-jwt-auth. Other: constants/admin-permissions,types/authenticated-staff. HYP deps: staff, auth(JWT).
- **admin-operations** — controllers,dto,services. C: 10 in controllers/{admin-analytics,admin-cms,admin-dashboard,admin-feature-flags,admin-listings,admin-messaging,admin-notifications,admin-system,admin-users,admin-viewings}; no root C. S: 0 root; services/{admin-dashboard-analytics,admin-growth-platform,admin-marketplace,admin-viewings}. DTO: admin-operations. HYP deps: nearly all feature domains.
- **ad-placements** — dto/. C/S ad-placements. DTO: ad-placements. HYP dep: listings/home ranking.
- **app-update** — dto,utils. C/S app-update. DTO: app-update-policy. Util: semver. HYP deps: ota-updates, mobile-config.
- **auth** — adapters,decorators,dto,guards,services,strategies. C auth. S: auth,+services/{auth-password,otp,session}. DTO(10): change-password,forgot-password,login-password,refresh-token,resend-otp,reset-password,send-otp,session-response,set-password,verify-otp. Adapters: mock-sms,sms-gateway.interface,sms-misr,whatsapp-cloud. Guards: account-tenant,jwt-auth,roles. Strategies: jwt. HYP deps: core/identity phone-normalization, accounts(tenant), external SMS/WhatsApp.
- **auth-policy** — dto/. C/S auth-policy. DTO: update-auth-policy. HYP dep: auth.
- **bookings** — dto/. C/S bookings. DTO: cancel-booking,create-booking,get-bookings-query,update-booking-status. Other: bookings.enums,bookings-state-machine. HYP dep: viewings/listings.
- **business-center** — dto,services. C business-center; OBS no root `business-center.service.ts` (only spec). S in services/: business-activities,business-analytics,business-conversations,business-inquiries,business-listings,business-overview,+business-context.helper. DTO: business-center. HYP deps: listings,chat/notifications,accounts.
- **cart** — dto/. C/S cart. DTO: add-cart-item,get-cart-query,update-cart-item. HYP dep: payments/listings.
- **categories** — dto/. C/S categories. DTO: category-products-query,create-category,create-category-field,update-category. HYP deps: listings,search,filters; core/utils/category-hierarchy.
- **chat** — dto/. C/S chat. DTO: send-message,start-conversation. HYP dep: business-center conversations, admin-messaging.
- **email** — dto,templates(8). C: email-verification. S: email,email-verification. DTO: request-email-verification,verify-email. Templates: layout,verification/verified,welcome,security-notification,listing-approved/rejected,payment-receipt. Other: email.constants/types. HYP deps: auth,payments,listings events.
- **enterprise-ops** — OBS only C/S/M, no dto/subdir. HYP: opaque catch-all; verify contents before classifying.
- **favorites** — dto/. C/S favorites. DTO: add-favorite,get-favorites-query. HYP dep: listings/users.
- **filters** — dto/. C: filters,admin-filters. S: filters,filter-query-builder. DTO: filter-admin. Other: filters.types. HYP deps: listings,search,categories.
- **home** — dto/. C/S home. DTO: home-query. HYP deps: listings,ad-placements,home-cms.
- **home-cms** — dto/. C/S home-cms. DTO: home-cms. Other: home-widget-catalog.constant. HYP dep: home.
- **listings** — dto,services. C/S listings. S+services/listings-cache. DTO: batch-price-refresh,create-listing,filter-listings,update-availability,update-listing,update-listing-status. Other: listings-state-machine. HYP deps: categories,locations,media,search/filters,seller modules.
- **locations** — OBS only C/S/M, no dto. HYP dep: listings/categories.
- **media** — dto/. C: media,admin-media. S: media. DTO: confirm-upload,presigned-upload. Util: media-integrity. Spec named media-video-notifications (HYP link video/notifications). HYP dep: storage signing, core/utils/media-url.
- **mobile-config** — dto/. C/S mobile-config. DTO: mobile-config. Other: default-mobile-config.constant. HYP deps: app-update,ota-updates,home/onboarding.
- **moderation** — dto/. C/S moderation. DTO: adjudicate-listing,adjudicate-report,adjudicate-verification,create-report,moderation-query. HYP deps: listings,accounts(verification),admin-operations.
- **notifications** — dto/. C/S notifications. DTO: get-notifications-query,register-device-token. HYP deps: email,chat,workers/notification.processor, mobile push.
- **onboarding-cms** — dto/. C/S onboarding-cms. DTO: onboarding-cms. HYP deps: home-cms,mobile-config,auth-policy.
- **ota-updates** — dto,guards. C/S ota-updates. DTO: ota-updates. Guard: ota-cicd-webhook. HYP deps: app-update,mobile-config, CI/CD.
- **payments** — dto/. C/S payments. DTO: checkout only. HYP deps: cart,purchase-requests,quotas,ad-placements,email(receipt template).
- **platform-settings** — dto,pipes. C/S platform-settings. DTO: upsert-platform-setting. Pipe: setting-key. HYP dep: many modules (config).
- **purchase-requests** — dto/. C/S purchase-requests. DTO: purchase-requests. HYP deps: listings,rfq,payments,chat.
- **quotas** — OBS only C/S/M, no dto/spec. HYP dep: seller accounts/listings,payments.
- **rfq** — dto/. C/S rfq. DTO: cancel-rfq,create-quotation,create-rfq,get-rfq-quotations-query,get-rfqs-query,update-quotation-status,update-rfq. Other: rfq.enums,rfq-state-machine. HYP deps: purchase-requests,listings,chat.
- **search** — dto/. C/S search. DTO: search-query. Other: arabic-normalizer (no suffix). HYP deps: listings,categories,filters.
- **section-memberships** — decorators,dto,guards. C(4 root): admin-memberships,membership-applications,me-memberships,sections. S: section-memberships,section-membership-seed. DTO: section-membership. Other: membership-catalog.config,membership-state-machine,guards/section-permission,decorators/require-section-permission. HYP deps: accounts/users,auth guards.
- **seller-center** — dto/. C/S seller-center. DTO: seller-center. OBS: my-ads.service.spec with no my-ads.service.ts. HYP deps: listings,business-center,accounts.
- **seller-settings** — dto/. C/S seller-settings. DTO: seller-settings. HYP deps: accounts,seller-center,business-center.
- **staff** — dto/. C/S staff. DTO: create-staff-role,create-staff-user,staff-admin,update-staff-user. HYP dep: admin-auth.
- **support** — dto/. C: support,admin-support,legal. S support. DTO: create-support-ticket,get-support-tickets-query,support-ticket-actions. HYP deps: users,chat,notifications,admin-operations.
- **users** — dto/. C/S users. DTO: update-profile,user-settings. HYP deps: auth,accounts,favorites,viewings.
- **video** — OBS only C/S/M, no dto/spec. HYP deps: media,notifications.
- **viewings** — dto,guards. C(3): viewings,seller-viewings,user-viewings. S viewings. DTO: booking-actions,create-viewing,get-viewings-query,update-viewing. Guard: optional-jwt-auth. Other: viewings.enums. HYP deps: bookings,listings,users,seller modules.

**Repositories/Providers (OBS):** No `*.repository.*` files in any depth-3 listing. Every module has `<mod>.module.ts`; workers have `worker.module.ts`; core has prisma/redis/metrics modules. HYP: services act as providers and likely hit Prisma directly via core/database — repository layer apparently absent/embedded.

## Core & Workers (OBS)
- **core/** config/env.config; database/prisma.{module,service}; enums/domain.enums; errors/all-exceptions.filter; filters/http-exception.filter; guards/{index,rate-limit.guard}; health/health.controller; identity/phone-normalization.service; interceptors/{logging,transform}; metrics/{metrics-auth.guard,metrics.controller,metrics.interceptor,metrics.module,metrics.service}; middleware/request-id; observability/{request-context,structured-flow.logger}; redis/{redis.module,redis.service}; security/{http-security.config,security-audit.service}; utils/{category-hierarchy,media-url}.
- **workers/** worker.{module,service}; processors: listing-expiry,media-cleanup,notification,outbox-publisher,payment-reconciliation,rfq-expiry,seller-verification-maintenance,viewing-reminders. HYP deps: listings,media,notifications,payments,rfq,accounts,viewings respectively; outbox has no same-named module.

## Logical Domains (HYP grouping by name)
1. Identity: auth, admin-auth, auth-policy, staff, users (+email verification).
2. Seller/Tenancy: accounts, section-memberships, seller-center, seller-settings, business-center, quotas.
3. Catalog/Discovery: categories, listings, locations, filters, search, home, favorites, ad-placements.
4. Transactions: cart, bookings, viewings, purchase-requests, rfq, payments.
5. Engagement/Support: chat, notifications, activity-hub, support, email.
6. Media: media, video.
7. Admin/Ops: admin-operations, moderation, enterprise-ops, platform-settings.
8. CMS/Mobile Platform: home-cms, onboarding-cms, mobile-config, app-update, ota-updates.

## Overlap Hypotheses (verify, do NOT assume duplicates)
- Seller surface fragmented across accounts vs seller-center vs seller-settings vs business-center vs section-memberships: listings/analytics/conversations/inquiries/settings may overlap (business-center/services/* names vs seller-center/my-ads).
- Admin endpoints split: central admin-operations/controllers (10) vs feature-local admin controllers (media/admin-media, filters/admin-filters, support/admin-support, section-memberships/admin-memberships, accounts/admin-seller-*).
- bookings vs viewings vs rfq: all lifecycle/state-machine+enums shaped; viewings even has dto/booking-actions — genuine separate concepts or split concept, unresolved by names.
- Config fragmentation: platform-settings, auth-policy, home-cms, onboarding-cms, mobile-config (+default-mobile-config.constant).
- Mobile lifecycle trio: app-update(semver) vs ota-updates(webhook guard) vs mobile-config — adjacent, plausibly complementary.
- Query path split: listings/dto/filter-listings vs filters/filter-query-builder vs search/arabic-normalizer.
- Conversations split: chat vs business-center/business-conversations vs admin-operations/admin-messaging. Notifications split: notifications vs email vs workers/notification.
- enterprise-ops & activity-hub: opaque/aggregator names; contents must be checked before any move/merge decision.

## Shared Infrastructure → Core (REC; verify reuse first)
- Keep in core: config, database, redis, security, errors/filters, guards, interceptors, middleware, observability, metrics, health, identity/phone-normalization.
- Candidates: email service+templates → core/notifications/email (templates already reference payments/listings/security events); arabic-normalizer → core/search-text if filters/listings reuse; semver util → core/versioning if ota/app-update share; repeated *-state-machine (accounts,bookings,listings,rfq,section-memberships) → core helper only if logic identical; accounts private-document-storage/sensitive-data-crypto → core/storage+crypto only if moderation/support reuse. Do not pre-create repository layer everywhere.

## Cleaner Target Organization (REC)
- Keep Nest flat modules; group only logically/docs-first: identity/, seller/, catalog/, transactions/, engagement/, media/, admin/, cms-mobile/ as above — physical subfolders under src/modules/<domain>/ only after import/route audit.
- Standard template per module: `<m>.controller.ts`, `<m>.service.ts`, `<m>.module.ts`, `dto/`; subfolders (guards/decorators/services/controllers) only when count>1 or reuse proven.
- One admin rule: feature-local admin controllers stay with feature; admin-operations retains only dashboard/analytics/system/feature-flag aggregation.
- Split opaque enterprise-ops/activity-hub by actual responsibility after content audit.

## Next Implementation Steps (future agent)
1. Build import graph from `*.module.ts` files (content read authorized in that phase) to confirm HYP deps.
2. Inventory routes for admin-operations vs feature admin controllers; decide single admin placement rule.
3. Evidence table for bookings/viewings/rfq and seller-surface overlaps before any merge proposal.
4. Only then propose moves with route/DI impact list; no moves in mapping phase.

## Open Questions
- Are bookings and viewings intentionally distinct domains?
- Is enterprise-ops a bounded domain or a leftover catch-all?
