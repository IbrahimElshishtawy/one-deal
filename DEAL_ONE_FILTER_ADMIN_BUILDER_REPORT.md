# DEAL ONE — ADMIN DASHBOARD FILTER BUILDER REPORT

## 1. Module Location & Navigation

- **Route**: `/filters` (`admin-web/src/App.tsx`), protected by `<PagePermissionGuard permission="categories.read">`.
- **Sidebar**: Added under the **Marketplace** group in `admin-web/src/components/AppShell.tsx` (`Filter Builder` / `إدارة الفلاتر`).
- **Source Files**:
  - `admin-web/src/features/filters/FilterBuilderPage.tsx`
  - `admin-web/src/features/filters/filterBuilderTypes.ts`
  - `admin-web/src/tests/filter-builder.test.tsx`

## 2. Capabilities Implemented

1. **Category & Subcategory Tree Selector**: Select any active main vertical or nested subcategory (supports deep-linking via `?categoryId=...`).
2. **Filter Groups**: Create bilingual filter groups (`key`, `labelAr`, `labelEn`) to organize controls into sections.
3. **Full Filter CRUD**: Create, edit, deactivate, or delete filter definitions with RBAC gating (`categories.update`, `categories.delete`).
4. **All 15 Control Types Supported**: `text`, `number`, `number_range`, `price_range`, `slider`, `boolean`, `single_select`, `multi_select`, `searchable_select`, `date_range`, `color_selector`, `size_selector`, `location_selector`, `tags`, `dependent_select`.
5. **Operator & Validation Configuration**: Per-filter allowed operators (`eq`, `neq`, `gt`, `lt`, `gte`, `lte`, `between`, `in`, `not_in`, `contains`, `bool`, `exists`), min/max/step bounds, required/multi-select/searchable/visible/sortable flags.
6. **Options & Dependent Options Editor**: Bilingual options with optional `parentOptionValue` (e.g., Car Brand → Model) and `#hex` swatch color.
7. **Conditional Visibility Rules Builder**: Configure `dependsOnKey`, `operator`, `expectedValue`, and `action` (`show`/`hide`/`require`) directly in the UI without touching Flutter or Backend code.
8. **Drag-and-Drop Reordering**: Native HTML5 Drag-and-Drop plus Up/Down arrows calling `PATCH /api/v1/admin/filters/categories/:categoryId/reorder`.
9. **Live Interactive Preview**: Real-time preview tab where administrators can toggle filter values and observe conditional visibility rules hiding/showing dependent fields immediately.
10. **Versioned Publishing & Rollback**: `POST /api/v1/admin/filters/categories/:categoryId/publish` creates an immutable version snapshot and invalidates Redis cache; `POST .../rollback/:versionNumber` restores any prior version.

## 3. Verification

- TypeScript & Vite production build: `npm run build` (`tsc -b && vite build`) — **Passed (0 errors)**.
- Vitest suite (`src/tests/filter-builder.test.tsx`, `src/tests/categories.test.tsx`): **2/2 files passed, 3/3 tests passed**.
