# Deal One — OTA Rollback Guide

## 1. When to Roll Back
- Elevated crash rates or runtime exceptions after publishing a patch.
- Broken checkout, listing, chat, or authentication behavior introduced by a Dart patch.

## 2. Rollback Procedure via Admin Dashboard
1. Open **Admin Dashboard -> OTA Patches (Shorebird) -> Patches & Rollback**.
2. Locate the active `PUBLISHED` patch and click **Rollback**.
3. Enter a clear **Reason for rollback** and confirm.
4. The backend:
   - Acquires the platform/environment Redis deployment lock.
   - Marks `deploymentStatus = ROLLING_BACK` and records an `AuditLog`.
   - Dispatches `.github/workflows/shorebird-ota-deploy.yml` with `action=rollback` and the exact `patch_number`.
5. GitHub Actions runs `shorebird patches unpublish` against Shorebird's servers and reports the result via signed callback.
6. Only after Shorebird confirms success does the backend transition the patch to `ROLLED_BACK`.

## 3. Client Behavior After Rollback
- On the next `checkForUpdate()`, `ShorebirdUpdater` detects that the patch was unpublished/rolled back, automatically uninstalls the rolled-back patch, and reverts to the previous stable patch or base release on next launch.
- If a critical issue prevents the app from even reaching Shorebird, use **App Updates (Store Policy)** in the Admin Dashboard to enforce a **Mandatory Store Update** (`minimumRequiredVersion`) or **Maintenance Mode**.
