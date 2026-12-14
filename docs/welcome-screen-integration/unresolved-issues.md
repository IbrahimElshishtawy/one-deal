# Welcome Screen Integration — Unresolved Issues & Follow-Ups

No critical blockers remain for the Welcome Screen integration. The following non-blocking items are documented for future product decisions:

1. **Initial Route Switch (`/onboarding` vs `/welcome`):**
   - To preserve 100% backward compatibility with existing Flutter onboarding tests and current app launch behavior, `/welcome` was registered as a dedicated public route while keeping `/onboarding` intact.
   - **Follow-up:** When ready to replace the legacy onboarding carousel as the default first-launch route, update `initialRoute` in `deal one app/lib/app/app.dart` from `RouteNames.onboarding` to `RouteNames.welcome`.
2. **Duplicate `DioApiClient` Instance in `bootstrap.dart`:**
   - `AppDependencies` still constructs a `DioApiClient` during `initializeDependencies`, though all Riverpod consumers and `sessionValidatorProvider` use `apiClientProvider` (which is wired with `onSessionExpired`). Removing the unused field from `AppDependencies` is a safe future cleanup.
3. **Structured Form Builders for Complex JSON Fields:**
   - `WelcomeComponentEditor.tsx` currently supports full type-specific editing with a validated JSON editor for `contentConfig` (e.g., `PROMO_CARDS.cards`, `CATEGORIES_PREVIEW.items`, `CTA_BUTTONS` labels). A visual repeater UI for card arrays can be layered on top without changing any API contracts.
