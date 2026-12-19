# Deal One — Real Estate Domain Acceptance Report

## Workflow Verification Matrix (Evidence-Backed)

| Workflow | UI Integrated? | API Integrated? | DB Persistence Verified? | Authorization Verified? | Integration Test Passed? | Status |
|---|---|---|---|---|---|---|
| Sale Offer (`POST /real-estate/workflows/offers`) | Yes (`RealEstateOfferSheet` in `real_estate_details_page.dart`) | Yes (`realEstateWorkflowRepositoryProvider.submitOffer`) | Not run (no local PostgreSQL) | Guarded (`JwtAuthGuard` + service ownership checks) | Unit only (`state-machine.spec.ts` 5/5) | `BUILD_VERIFIED` |
| Negotiation Counter-Offer / Transitions | Sheet built; counter-offer UI not wired yet | Backend route exists (`POST /real-estate/workflows/:id/counter-offer`, `POST /:id/transition`) | Not run | Guarded | Unit only (`state-machine.spec.ts`) | `IMPLEMENTED` |
| Viewing Request (`ON_SITE` / `LIVE_VIDEO`) | Toggle added in `request_inspection_page.dart`; overflow fixed | Existing `POST /bookings` used; `viewing_type` column added in migration | Not run | Guarded | Not run | `IMPLEMENTED` |
| Rental Request (`POST /real-estate/workflows/rentals`) | Repository method ready; no UI sheet yet | Backend route & DTO ready | Not run | Guarded | Unit only (`state-machine.spec.ts`) | `IMPLEMENTED` |
| Project Inquiry / Unit Reservation (`POST /real-estate/workflows/project-inquiries`) | Repository method ready; no UI sheet yet | Backend route & partial unique index SQL ready | Not run | Guarded | Unit only (`state-machine.spec.ts`) | `IMPLEMENTED` |
| Admin Real Estate Operations (`/admin/real-estate/workflows`) | Yes (`RealEstateOperationsPage.tsx` + route in `App.tsx`) | Yes (`apiClient.get` / `apiClient.post`) | Not run | Guarded (`AdminJwtAuthGuard` + `PagePermissionGuard`) | Build only (`admin-web npm run build`) | `BUILD_VERIFIED` |
| Metadata Leakage Fix (`RealEstateAttributeMapper`) | Yes (`real_estate_specs_grid.dart`) | N/A (presentation layer) | N/A | N/A | Yes (`real_estate_attribute_mapper_test.dart` 2/2) | `TESTED` |
| Financial Summary Card | Yes (`real_estate_details_page.dart`) | Uses real `item.price`, `item.currency`, `item.attributes` only | N/A | N/A | `flutter analyze` passed | `BUILD_VERIFIED` |

## Commands Actually Executed & Results
- `cd backend && npx prisma validate` → valid schema.
- `cd backend && npx prisma generate` → generated Prisma Client v5.22.0.
- `cd backend && npx jest src/modules/real-estate-workflows/real-estate-workflow.state-machine.spec.ts` → **5/5 passed**.
- `cd backend && npm run build` (`nest build`) → **Exit code 0**.
- `cd "deal one app" && flutter test test/features/real_estate/real_estate_attribute_mapper_test.dart` → **2/2 passed**.
- `cd "deal one app" && flutter analyze ...` (modified Real Estate files) → **No issues found!**.
- `cd admin-web && npm run build` (`tsc -b && vite build`) → **Exit code 0**.
- `pg_isready` / `redis-cli ping` → command not found in this environment.

## Known Limitations / Blockers
- **BLOCKED (Live Stack)**: Applying migration `20261219120000_add_real_estate_workflow_domain`, live HTTP integration tests, concurrency tests, and k6 load tests require running PostgreSQL + Redis + backend instances (not available in this container).
- **UI Remaining**: Rental request sheet, project inquiry sheet, and counter-offer UI are not yet mounted in Flutter screens.
- **k6 / Load Testing**: Not executed. No performance numbers are claimed.
