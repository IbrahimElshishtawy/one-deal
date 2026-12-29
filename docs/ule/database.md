# ULE Database & Migration Guide

## 1. Additive ULE Prisma Models (`backend/prisma/schema.prisma`)
All ULE tables are **additive-only**; no existing models or columns were dropped or renamed:
- **Enums**: `UleAttributeDataType` (15 types), `UleTemplateStatus` (`DRAFT | PUBLISHED | ARCHIVED`), `UleActionType` (10 actions).
- **Models**:
  1. `UleListingType` (`ule_listing_types`) — unique `(section_slug, code)`.
  2. `UleAttributeGroup` (`ule_attribute_groups`) — unique `(section_slug, code)`.
  3. `UleAttributeDefinition` (`ule_attribute_definitions`) — unique `(section_slug, key)`, indexed on `(section_slug, is_active, sort_order)`, `group_id`, `listing_type_id`, `category_id`.
  4. `UlePageTemplate` (`ule_page_templates`) — unique `(section_slug, code)`.
  5. `UlePageTemplateVersion` (`ule_page_template_versions`) — unique `(template_id, version_number)`.
  6. `UleActionPolicy` (`ule_action_policies`) — unique `(section_slug, listing_type_id, action_type)`.

## 2. Reused Tables
- `Listing` (`listings.attributes` JSONB + GIN index) & `ListingAttribute` (`listing_attributes`, unique `uq_listing_attr_key`).
- `CommerceTransaction` (`commerce_transactions`) & `TransactionEvent`.
- `AuditLog` (`audit_logs`).

## 3. Migration Inventory & Status
- `npx prisma validate` and `npx prisma generate`: **Verified (Exit Code 0)**.
- **Pending Staging/Prod Action**: Generate SQL migration (`npx prisma migrate dev --name add_ule_models --create-only`), inspect SQL, and apply via `npx prisma migrate deploy` on Staging first.
- **Recommended Follow-up**: Add an additive partial unique index on `commerce_transactions(buyer_user_id, idempotency_key) WHERE idempotency_key IS NOT NULL`.
