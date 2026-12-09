# Deal One — Splash Screen & Authentication Feedback Redesign Report

## 1. What Existed Before
- **Native Splash**:
  - Android `drawable-{mdpi..xxxhdpi}/splash_logo.png` and `android12splash.png`, plus iOS `LaunchImage{,@2x,@3x}.png`, still used the legacy artwork containing Arabic `"ديل ون"` + `"DEAL ONE"`.
  - Pre-Android 12 dark mode lacked `drawable-night/launch_background.xml`, causing a brief white flash on dark-mode devices below API 31.
  - `ios/Runner/Base.lproj/LaunchScreen.storyboard` referenced `width="168" height="185"` instead of the square `180×180` asset dimensions.
- **Auth Feedback & Blocked Accounts**:
  - `VerificationSuccessPage` displayed `DealOneLogo(height: 60)` above a static badge and required a manual tap to continue.
  - No dedicated blocked/suspended/banned account screen or animated X indicator existed.
  - Backend returned a generic `401 Unauthorized` for inactive/suspended/banned users, preventing Flutter from distinguishing suspended, banned, locked, pending verification, and invalid credential states.

## 2. What Was Changed
- **Phase 1 — Native Splash Overhaul**:
  - Regenerated all 5 Android pre-12 `splash_logo.png` densities (`168..672px`), all 5 Android 12+ `android12splash.png` densities (`288..1152px` with 54% circular safe-zone padding), and all 3 iOS `LaunchImage` scales (`180, 360, 540px`) directly from the newly approved `deal one app/assets/image/logo.png` using LANCZOS resampling.
  - Added `drawable-night/launch_background.xml` and `drawable-night-v21/launch_background.xml` backed by `@color/splash_background_dark` (`#0F172A`) to eliminate white flash in dark mode.
  - Updated `LaunchScreen.storyboard` resource dimensions to `180×180`.
  - Confirmed zero duplicate Flutter-side splash screen widget and zero API calls during splash.
- **Phase 2 — Reusable Auth Status Animations & Blocked Account UI**:
  - Created `AnimatedStatusBadge` (`AnimatedStatusBadge.success` and `AnimatedStatusBadge.blocked`) with a 4-stage `AnimationController` + `CustomPainter` sequence: circular outline fade-in → 360° circle stroke draw → progressive checkmark or X stroke draw → subtle glow and scale pulse.
  - Updated `VerificationSuccessPage`: removed `DealOneLogo`, mounted `AnimatedStatusBadge.success`, fixed a 7.3px `Row` overflow on narrow screens by wrapping the verified-account label in `Flexible`, and added safe auto-navigation (`2.2s` timer cancelled on tap/dispose) driven by actual `sessionProvider` state.
  - Created `AccountBlockedPage` (`/account-blocked`) displaying `AnimatedStatusBadge.blocked` instead of the app logo, distinct Suspended vs Permanently Banned badge, authorized block reason from backend, suspension expiry timestamp when applicable, and Support contact / Back to Login actions (never allowing navigation into authenticated routes).
  - Updated `AuthErrorMapper` and `OtpVerificationPage` to classify and route `ACCOUNT_BANNED`, `ACCOUNT_SUSPENDED`, `ACCOUNT_LOCKED`, `ACCOUNT_PENDING_VERIFICATION`, `INVALID_CREDENTIALS`, `AUTH_MAINTENANCE`, `REGISTRATION_DISABLED`, and `NetworkFailure` distinctly.

## 3. Files Created & Modified
- **Created**:
  - `deal one app/android/app/src/main/res/drawable-night/launch_background.xml`
  - `deal one app/android/app/src/main/res/drawable-night-v21/launch_background.xml`
  - `deal one app/lib/shared/widgets/animated_status_badge.dart`
  - `deal one app/lib/features/auth/presentation/pages/account_blocked/account_blocked_page.dart`
  - `deal one app/test/features/cms_auth_home_overhaul_test.dart`
- **Modified**:
  - `deal one app/android/app/src/main/res/drawable-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/{splash_logo,android12splash}.png`
  - `deal one app/ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage{,@2x,@3x}.png`
  - `deal one app/ios/Runner/Base.lproj/LaunchScreen.storyboard`
  - `deal one app/lib/features/auth/presentation/pages/verification_success/verification_success_page.dart`
  - `deal one app/lib/features/auth/data/mappers/auth_error_mapper.dart`
  - `deal one app/lib/features/auth/application/state/auth_states.dart`
  - `deal one app/lib/features/auth/application/controllers/otp_verification_controller.dart`
  - `deal one app/lib/features/auth/presentation/pages/otp_verification/otp_verification_page.dart`
  - `deal one app/lib/features/auth/presentation/l10n/auth_l10n_extension.dart`
  - `deal one app/lib/core/routing/route_names.dart`
  - `deal one app/lib/app/app_router.dart`

## 4. Database Migrations & API Endpoints
- Migration `20261209000001_add_onboarding_home_builder_auth_policy` added `auth_policy_configs` controlling `disclose_block_reason_to_user`, default suspension reasons, and support contact details.
- Auth endpoints (`/api/v1/auth/otp/verify`, `/api/v1/auth/login`) now return structured `ACCOUNT_BANNED` / `ACCOUNT_SUSPENDED` / `ACCOUNT_LOCKED` / `ACCOUNT_PENDING_VERIFICATION` / `INVALID_CREDENTIALS` / `AUTH_MAINTENANCE` / `REGISTRATION_DISABLED` responses.

## 5. Security Considerations
- In password login, account status (`ACCOUNT_BANNED` / `ACCOUNT_SUSPENDED`) is checked **only after** Argon2 password verification succeeds so attackers cannot enumerate banned/suspended accounts with invalid passwords.
- Block reasons are redacted (`reason: null`) when `discloseBlockReasonToUser` is disabled by Admin policy.

## 6. Tests Executed & Results
- `flutter analyze` on all modified/created Flutter files: **0 issues**.
- `flutter test test/features/cms_auth_home_overhaul_test.dart`: **8/8 passed** (including `AnimatedStatusBadge.success`, `AnimatedStatusBadge.blocked`, `VerificationSuccessPage` without `DealOneLogo`, `AccountBlockedPage`, and `AuthErrorMapper` state separation).

## 7. Remaining Limitations & Known Risks
- Native splash artwork changes are compiled into Android/iOS binaries and require a new mobile build/store release (documented transparently in Admin Web `NativeBrandingPage`).
- Physical device verification on Android 12+ and iOS simulators should be performed before store submission to confirm visual alignment across notches and dark/light system themes.
