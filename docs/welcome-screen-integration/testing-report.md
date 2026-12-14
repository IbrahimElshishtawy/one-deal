# Welcome Screen Integration — Testing Report

All tests and builds below were executed directly with fresh command output.

## Summary of Executed Checks

| Suite | Command | Result | Details |
| --- | --- | --- | --- |
| **Backend Prisma Migration** | `npx prisma migrate deploy && npx prisma generate` | PASS | Applied `20261214180000_add_welcome_screen_system`, regenerated Prisma Client v5.22.0 |
| **Backend Unit Tests** | `npx jest src/modules/welcome-screen/welcome-screen.service.spec.ts` | PASS (11/11) | Public filtering, scheduling, atomic publish, Zod validation, hex/URL validation, optimistic concurrency (409), tenant isolation, reorder validation |
| **Backend Real E2E** | `npx jest --config ./test/jest-e2e.json test/welcome-screen.e2e-spec.ts` | PASS (2/2) | Full NestJS + Fastify + PostgreSQL lifecycle: public access, 401/403 RBAC, draft isolation, real PNG upload (`/admin/media/upload?folder=welcome`), attach media, edit, reorder, preview, atomic publish, ETag 304, disable & republish |
| **Backend Build** | `npm run build` (`nest build`) | PASS | Clean TypeScript compilation |
| **Admin Web Unit/Component Tests** | `npx vitest run src/tests/welcome-screen.test.tsx` | PASS (6/6) | Loading, component rendering, reorder, enable/disable toggle, publish confirmation, read-only permission gating, API error handling |
| **Admin Web Typecheck & Build** | `npm run build` (`tsc -b && vite build`) | PASS | Zero TypeScript errors, production bundle built cleanly |
| **Flutter Static Analysis** | `flutter analyze lib/features/welcome test/features/welcome` | PASS | `No issues found!` |
| **Flutter Unit & Widget Tests** | `flutter test test/features/welcome/welcome_screen_test.dart` | PASS (7/7) | Public API fetch, ETag 304 cache hit, offline cache fallback, independent widget rendering, unknown component type graceful skip, missing image fallback, error state, concurrent 401 single-flight refresh & revoked refresh logout |

**Total Automated Tests Executed & Passed:** 26 / 26.
