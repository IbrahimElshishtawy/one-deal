# Deal One — Shorebird Code Push Setup Guide

## 1. Prerequisites
- Shorebird account (`https://console.shorebird.dev`)
- Flutter SDK `3.47.9` / Dart `3.13.7` (already configured in `deal one app/`)
- Android applicationId: `com.example.market_space` (update to final production ID before release)
- iOS bundle identifier: `com.example.marketSpace` (update to final production ID before release)

## 2. Install Shorebird CLI & Initialize
```bash
# Linux / macOS
curl --proto '=https' --tlsv1.2 https://raw.githubusercontent.com/shorebirdtech/install/main/install.sh -sSf | bash

# Authenticate locally (interactive)
shorebird login

# Initialize in the Flutter app directory
cd "deal one app"
shorebird init
```
`shorebird init` will populate the real `app_id` in `deal one app/shorebird.yaml` (replacing `00000000-0000-0000-0000-000000000000`).

## 3. Android & iOS Configuration
- **Android**: `INTERNET` permission is already enabled in `deal one app/android/app/src/main/AndroidManifest.xml`.
- **iOS**: No extra Info.plist keys are required beyond standard HTTPS network access.
- **Flutter**: `shorebird_code_push: ^2.0.7` is installed in `pubspec.yaml`, and `shorebird.yaml` is registered under `flutter.assets`.

## 4. Required Environment Variables & GitHub Secrets

### Backend (`backend/.env`)
- `GITHUB_TOKEN`: GitHub Personal Access Token (or fine-grained token) with `actions:write` scope on the repository.
- `GITHUB_REPOSITORY`: `owner/repo` (e.g., `IbrahimElshishtawy/one-deal`).
- `OTA_GITHUB_WORKFLOW_ID`: `shorebird-ota-deploy.yml` (default).
- `OTA_CICD_WEBHOOK_SECRET`: Strong random secret (>= 32 chars) used to sign/verify CI/CD callbacks.

### GitHub Actions Secrets
- `SHOREBIRD_TOKEN`: Service Account API Key created in Shorebird Console (`https://console.shorebird.dev` -> Service Accounts / API Keys; never store in client code or `shorebird.yaml`).
- `OTA_CICD_WEBHOOK_SECRET`: Must match the backend `OTA_CICD_WEBHOOK_SECRET`.
- `OTA_BACKEND_CALLBACK_URL`: Public HTTPS URL of the backend callback endpoint (`https://<api-domain>/api/v1/ota/cicd/callback`).

## 5. Creating Initial Shorebird Store Releases
Before any OTA patch can be deployed, you must build and publish the base release binaries to Google Play and App Store:
```bash
cd "deal one app"
shorebird release android --release-version=1.0.0+1
shorebird release ios --release-version=1.0.0+1
```
Then register each release in the Admin Dashboard under **OTA Patches (Shorebird) -> Releases -> Register Release** so administrators can target them for patches.
