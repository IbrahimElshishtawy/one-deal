# Deal One — OTA Troubleshooting Guide

## 1. `OtaPhase.unavailable` in Flutter
- **Cause**: Running in `debug` mode or built with `flutter build` instead of `shorebird release`.
- **Fix**: Shorebird Code Push only activates in release builds created via `shorebird release android` / `shorebird release ios`.

## 2. Deployment Fails Immediately with `GITHUB_TOKEN and GITHUB_REPOSITORY must be configured`
- **Cause**: Backend `.env` is missing `GITHUB_TOKEN` or `GITHUB_REPOSITORY`.
- **Fix**: Set both variables in the backend environment and restart the NestJS service. The patch is automatically marked `FAILED` and the Redis lock is released.

## 3. `409 Conflict: A deployment is already in progress`
- **Cause**: A CI/CD job is currently running for that `platform` and `environment`, or a previous job crashed before sending a terminal callback.
- **Fix**: Wait for the active GitHub Actions run to finish (lock TTL is 15 minutes), or cancel a `QUEUED` patch from the Admin Dashboard to release the lock.

## 4. `401 Unauthorized` on CI/CD Callback
- **Cause**: `OTA_CICD_WEBHOOK_SECRET` mismatch between GitHub Actions Secrets and Backend `.env`.
- **Fix**: Ensure both secrets match exactly with no trailing whitespace.

## 5. Patch Downloaded but Not Applied Yet
- **Expected Behavior**: Shorebird applies downloaded patches on the **next** app launch. `OtaRestartBanner` informs the user and offers a non-intrusive restart option.
