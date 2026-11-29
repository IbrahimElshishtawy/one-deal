# Deal One — Multi-Section Business Membership & Onboarding API Contract

**Base URL:** `/api/v1`

## 1. Public / Authenticated Section Endpoints

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| `GET` | `/sections` | Public | List all 6 active marketplace sections and their active business activity types. |
| `GET` | `/sections/:slug` | Public | Get section details + activity types + assigned permissions. |
| `GET` | `/sections/:slug/business-types` | Public | List active business activity types for a section. |
| `GET` | `/sections/:slug/onboarding-config` | Public | Get backend-configured dynamic onboarding fields, validation rules, document requirements, and join CTA. |

### Sample `GET /api/v1/sections/services/onboarding-config`
```json
{
  "section": {
    "id": "uuid",
    "slug": "services",
    "nameAr": "الخدمات والهندسة",
    "nameEn": "Services & Engineering",
    "joinCtaAr": "قدّم طلب للانضمام كمقدم خدمة",
    "joinCtaEn": "Apply to Join as a Service Provider",
    "onboardingEnabled": true,
    "resubmissionCooldownHrs": 24,
    "maxResubmissions": 5
  },
  "activityTypes": [
    {
      "id": "uuid",
      "slug": "individual_professional",
      "nameAr": "فني / متخصص فردي",
      "nameEn": "Individual Professional",
      "requiresCommercialRegister": false,
      "requiresTaxId": false,
      "requiresNationalId": true,
      "fields": [
        { "key": "businessName", "labelAr": "الاسم التجاري أو الشخصي", "type": "text", "required": true },
        { "key": "serviceAreas", "labelAr": "مناطق تقديم الخدمة", "type": "text", "required": true }
      ],
      "documents": [
        { "documentType": "NATIONAL_ID", "labelAr": "صورة بطاقة الرقم القومي / الهوية", "required": true }
      ],
      "permissions": [
        "service.create",
        "service.manage_own",
        "listing.create",
        "listing.update_own",
        "listing.delete_own",
        "listing.publish",
        "inquiry.manage_own",
        "chat.access",
        "analytics.view"
      ]
    }
  ]
}
```

## 2. User Membership & Permission Endpoints (`JwtAuthGuard`)

| Method | Path | Description |
|--------|------|-------------|
| `GET` | `/me/section-memberships` | Returns independent membership status across all 6 sections, approved slugs, permissions, and latest sanitized application (never includes `adminNotes`). |
| `GET` | `/me/section-memberships/:sectionSlug` | Returns membership status for a single section. |
| `GET` | `/me/membership-applications` | Lists all applications owned by the authenticated user. |
| `GET` | `/me/membership-applications/:id` | Gets one application owned by the authenticated user. |
| `GET` | `/me/permissions` | Returns authoritative section-scoped permission map. |
| `GET` | `/me/sections/:sectionSlug/permissions` | Returns authoritative permissions & dashboard tools for a section. |

## 3. User Application Lifecycle Endpoints (`JwtAuthGuard`)

| Method | Path | Description |
|--------|------|-------------|
| `POST` | `/sections/:slug/applications` | Creates a `DRAFT` application (enforces rate limit, idempotencyKey, and prevents duplicate active applications). |
| `PATCH` | `/membership-applications/:id` | Updates a `DRAFT` or `NEEDS_MORE_INFORMATION` application (owner only). |
| `POST` | `/membership-applications/:id/documents` | Attaches a verification document (validates MIME type & max size). |
| `POST` | `/membership-applications/:id/submit` | Validates all dynamic backend-configured fields & required documents and transitions `DRAFT -> PENDING`. |
| `POST` | `/membership-applications/:id/resubmit` | Resubmits `NEEDS_MORE_INFORMATION` or `REJECTED` applications respecting `maxResubmissions`. |

## 4. Admin Review & Configuration Endpoints (`AdminJwtAuthGuard` + `PermissionsGuard`)

| Method | Path | Required Permission | Description |
|--------|------|---------------------|-------------|
| `GET` | `/admin/membership-applications` | `verification.read` | Paginated, filterable (`sectionSlug`, `activityTypeId`, `status`, `search`, `sortBy`, `sortOrder`). |
| `GET` | `/admin/membership-applications/:id` | `verification.read` | Full details including documents, `adminNotes`, and `auditLogs`. |
| `POST` | `/admin/membership-applications/:id/review` | `verification.read` | Marks `PENDING -> UNDER_REVIEW`. |
| `POST` | `/admin/membership-applications/:id/approve` | `verification.approve` | Transactional approval: activates `SectionMembership`, syncs `Account` & `SellerCategoryPermission` for that section only, writes `MembershipAuditLog`. |
| `POST` | `/admin/membership-applications/:id/reject` | `verification.reject` | Rejects application with `rejectionReason` + optional `adminNotes`. |
| `POST` | `/admin/membership-applications/:id/request-information` | `verification.read` | Transitions to `NEEDS_MORE_INFORMATION` with `requestedInfoFields` and `requestedInfoMessage`. |
| `POST` | `/admin/membership-applications/:id/suspend` | `verification.reject` | Immediately suspends section membership and revokes that section's permissions without affecting other sections. |
| `POST` | `/admin/membership-applications/:id/restore` | `verification.approve` | Restores a suspended membership to `APPROVED`. |
| `PATCH` | `/admin/sections/:slug/config` | `verification.approve` | Admin-configurable section settings, join CTAs, and resubmission rules. |
| `PATCH` | `/admin/sections/:slug/business-types/:activityId` | `verification.approve` | Admin-configurable activity fields, documents, and assigned permissions. |

## 5. Section Permission Matrix

| Section | Activity Types | Core Permissions |
|---------|---------------|------------------|
| `real-estate` | Agent, Office, Property Owner, Developer, Land Seller | `listing.create`, `listing.update_own`, `listing.delete_own`, `listing.publish`, `inquiry.manage_own`, `chat.access`, `analytics.view` |
| `services` | Individual Professional, Engineering Office, Contracting Company, Maintenance Provider, Technical Services, Other | `service.create`, `service.manage_own`, `listing.*`, `inquiry.manage_own`, `chat.access`, `analytics.view` |
| `building-materials` | Building Materials Supplier, Electrical Supplier, Wholesale, Retail Store, Distributor | `product.create`, `product.manage_own`, `inventory.manage`, `listing.*`, `inquiry.manage_own`, `chat.access`, `analytics.view` |
| `home-appliances` | Electronics Store, Home Appliances Store, Furniture Store, Decoration Store, Interior Design | `product.create`, `product.manage_own`, `listing.*`, `inquiry.manage_own`, `chat.access`, `analytics.view` |
| `cars` | Car Dealer, Individual Car Seller, Car Showroom, Spare Parts Store | `listing.*`, `inquiry.manage_own`, `chat.access`, `analytics.view` (+ `product.*` for Spare Parts) |
| `cars` (Maintenance) | Maintenance Center, Automotive Service Provider | `service.create`, `service.manage_own`, `listing.*`, `inquiry.manage_own`, `chat.access`, `analytics.view` |
| `fashion` | Clothing Store, Fashion Brand, Shoes Store, Accessories Store, Individual Seller, Fashion Distributor | `product.create`, `product.manage_own`, `listing.*`, `inquiry.manage_own`, `chat.access`, `analytics.view` (+ `inventory.manage` for Distributor) |
