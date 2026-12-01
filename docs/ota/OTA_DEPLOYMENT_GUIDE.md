# Deal One — OTA Patch Deployment Guide

## 1. When Can You Use an OTA Patch?
- **Supported**: Pure Dart code changes (UI fixes, business logic, API parsing, localization strings, Riverpod state fixes).
- **Not Supported (Requires Store Release)**: Native Android/iOS code changes (`Kotlin`/`Java`/`Swift`/`Obj-C`), `pubspec.yaml` native plugin additions/upgrades, `AndroidManifest.xml` / `Info.plist` edits, or Flutter/Shorebird engine upgrades.

## 2. Deployment Workflow (Admin Dashboard -> CI/CD -> Shorebird)
1. Merge the tested Dart-only change into `main` (or `release/*` for production; any branch for `staging`).
2. Copy the exact merged Git commit SHA.
3. Open **Admin Dashboard -> OTA Patches (Shorebird) -> Deploy Patch**.
4. Select:
   - **Platform**: `ANDROID` or `IOS`
   - **Target Release**: Published base release (e.g. `v1.0.0+1`)
   - **Track**: `STABLE` (production), `STAGING`, or `BETA`
   - **Environment**: `production` or `staging`
   - **Source Branch** & **Verified Git Commit SHA**
   - **Patch Description** & **Release Notes**
5. Click **Dispatch Shorebird Patch**.
   - Backend acquires a Redis deployment lock (`ota:deploy:lock:<platform>:<env>`), records the `OtaPatch` (`QUEUED`), logs an `AuditLog` entry, and dispatches `.github/workflows/shorebird-ota-deploy.yml`.
6. GitHub Actions checks out the exact `commit_sha`, runs `shorebird patch`, and sends signed HMAC-SHA256 callbacks (`BUILDING` -> `PUBLISHED` or `FAILED`) back to `/api/v1/ota/cicd/callback`.

## 3. End-User Experience
- On app startup (and throttled on resume), `OtaUpdateController` checks for updates in the background without blocking the home screen or disrupting active sessions/chats.
- When a patch finishes downloading, `OtaRestartBanner` notifies the user that the update will apply on next app restart.
