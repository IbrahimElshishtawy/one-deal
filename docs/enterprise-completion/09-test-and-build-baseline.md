# 09 — Test & Build Baseline

**Date:** 2026-12-15

| Target | Command | Result | Notes |
| --- | --- | --- | --- |
| Backend Auth & Admin-Auth | `cd backend && npx jest src/modules/auth/ src/modules/admin-auth/ --no-coverage` | **PASS** (10 suites, 111 tests, 0 failed) | Exit code 0 |
| Admin Web | `cd admin-web && npm test` | **PASS** (10 files, 26 tests, 0 failed) | Exit code 0 |
| Flutter Auth Tests | `cd "deal one app" && flutter test test/features/auth/ --no-pub` | **37 passed, 7 failed** | Existing baseline UI/locale widget test failures in `auth_widgets_test.dart`, `auth_ui_redesign_test.dart`, `auth_integration_test.dart` (to be addressed in Phase 9). |
