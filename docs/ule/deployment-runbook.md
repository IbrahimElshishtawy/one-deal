# ULE Deployment & Migration Runbook

## Pre-Deployment Checklist
1. Take a full PostgreSQL backup (`scripts/` backup script) before running migrations.
2. Verify `.env` and Redis connectivity (`REDIS_CACHE_URL`, `REDIS_QUEUE_URL`).
3. Confirm `npx prisma validate` and `npm run build` pass on the release commit.

## Deployment Sequence
1. **Database (Additive-Only)**:
   - Generate/verify SQL migration for the 6 ULE tables (`ule_listing_types`, `ule_attribute_groups`, `ule_attribute_definitions`, `ule_page_templates`, `ule_page_template_versions`, `ule_action_policies`).
   - Run `npx prisma migrate deploy` on Staging → verify → run on Production.
2. **Backend**: Deploy NestJS build; verify `/api/v1/universal-listings/sections` returns 6 sections.
3. **Admin Web**: Deploy `admin-web` production bundle; grant ULE RBAC permissions to authorized admins via `/roles`.
4. **Flutter**: Roll out ULE screens gradually behind feature flag while keeping legacy `ListingDetailScreen` and `RealEstateDetailsPage` intact.

## Rollback Procedure
- **Templates**: Use Admin `/ule` → Version History → Rollback (immediate, invalidates Redis).
- **Backend/Admin**: Roll back container/deployment to previous release tag. Because all ULE DB changes are additive-only, previous application versions remain 100% compatible with the schema.
