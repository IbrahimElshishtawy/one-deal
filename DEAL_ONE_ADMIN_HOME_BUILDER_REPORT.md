# Deal One — Admin Dashboard Home Builder & CMS Overhaul Report

## 1. What Existed Before
- `admin-web` had `MobileAppControlPage` (theme/limits/legacy layouts), `CmsPage` (generic text/URL CMS), `AdPlacementsPage`, `PlatformSettingsPage`, and `AuditLogsPage`.
- No binary image upload support existed in `apiClient`, no toast notification system existed, and there were no dedicated modules for Onboarding Management, Authentication & Security Policy, 3-pane Home Screen Builder, Shortcuts Management, Promotional Banners, Configuration History, or Native Branding & Splash documentation.

## 2. What Was Changed
- **Shared Admin Infrastructure**:
  - Extended `admin-web/src/core/api/client.ts` with `apiClient.uploadImage(file, folder)` supporting JPEG/PNG/WebP validation (≤ 5 MB), in-memory Bearer token, and automatic 401 refresh retry.
  - Added `/uploads` proxy rule in `admin-web/vite.config.ts`.
  - Created `ToastProvider` (`admin-web/src/components/ToastContext.tsx`) and `ImageUploadField` (`admin-web/src/components/ImageUploadField.tsx`) with live preview.
  - Added optional `confirmLabel` prop to `ConfirmDialog` (`admin-web/src/components/ui.tsx`).
- **Organized Admin CMS Modules (RBAC-protected via `PagePermissionGuard` & `PermissionGate`)**:
  1. **Home Screen Builder** (`/home-builder` — `HomeScreenBuilderPage.tsx`): 3-pane layout (**Available Widgets** | **Drag-and-Drop Home Screen Layout** | **Widget Configuration Panel**), mobile layout preview modal, save draft, publish with release note, and one-click rollback.
  2. **Home Shortcuts Management** (`/home-shortcuts` — `HomeShortcutsPage.tsx`): CRUD, destination presets, icon picker + image upload, custom colors, item sizes, drag-and-drop reordering, enable/disable.
  3. **Promotional Banners** (`/home-banners` — `HomeBannersPage.tsx`): CRUD, image upload, CTA route/category slug, scheduling, drag-and-drop reordering, enable/disable.
  4. **Onboarding Management** (`/onboarding-cms` — `OnboardingManagementPage.tsx`): CRUD slides, image upload, EN/AR fields, overlay color/opacity, drag-and-drop reordering, live EN/AR mobile phone preview, draft/publish/rollback.
  5. **Authentication & Security Policy** (`/auth-settings` — `AuthSecuritySettingsPage.tsx`): Registration/login toggles, password policy, token/session TTLs, lockout limits, auth maintenance mode, block-reason disclosure, and support contact settings.
  6. **Application Appearance** (`/mobile-app` — existing `MobileAppControlPage.tsx`, relabeled cleanly in sidebar).
  7. **Native Branding & Splash Info** (`/native-branding` — `NativeBrandingPage.tsx`): Explicitly documents compiled native splash assets that require a new mobile build vs. remotely configurable modules (zero fake remote splash controls).
  8. **Configuration History** (`/config-history` — `ConfigHistoryPage.tsx`): Unified Home & Onboarding version history with confirmation-gated rollback.
  9. **Admin Audit Logs** (`/audit-logs` — existing `AuditLogsPage.tsx`, automatically captures all new CMS & Auth Policy audit events).

## 3. Files Created & Modified
- **Created**:
  - `admin-web/src/components/ToastContext.tsx`
  - `admin-web/src/components/ImageUploadField.tsx`
  - `admin-web/src/features/cms-builder/HomeScreenBuilderPage.tsx`
  - `admin-web/src/features/cms-builder/HomeShortcutsPage.tsx`
  - `admin-web/src/features/cms-builder/HomeBannersPage.tsx`
  - `admin-web/src/features/cms-builder/OnboardingManagementPage.tsx`
  - `admin-web/src/features/cms-builder/AuthSecuritySettingsPage.tsx`
  - `admin-web/src/features/cms-builder/ConfigHistoryPage.tsx`
  - `admin-web/src/features/cms-builder/NativeBrandingPage.tsx`
  - `admin-web/src/tests/cms-builder.test.tsx`
- **Modified**:
  - `admin-web/vite.config.ts`
  - `admin-web/src/core/api/client.ts`
  - `admin-web/src/components/ui.tsx`
  - `admin-web/src/App.tsx`
  - `admin-web/src/components/AppShell.tsx`

## 4. Tests Executed & Results
- `npm run build` (`tsc -b && vite build`): **Passed** (0 TypeScript errors, production bundle built in 3.25s).
- `npm test` (`vitest run`): **7/7 test files, 15/15 tests passed** (including 3 new tests in `cms-builder.test.tsx` verifying 3-pane Home Builder, Auth Policy load/save, and Native Branding limitation notice).

## 5. Remaining Limitations & Known Risks
- Drag-and-drop sorting uses native HTML5 drag events (zero extra npm dependencies); on touch-only tablets, adding explicit move-up/move-down buttons alongside drag handles can further improve ergonomics.
