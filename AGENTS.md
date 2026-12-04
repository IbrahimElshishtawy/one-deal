# AGENTS.md — Deal One Project Instructions

This file defines mandatory workspace rules for AI agents operating in the **Deal One** repository and all of its subdirectories.

---

## 1. Architecture & Source of Truth

- **Codebase is the Source of Truth**: Follow existing patterns, conventions, and module boundaries found in the repository.
- **Preserve the Architecture & Stack** — do not introduce new frameworks, replace core libraries, or reorganize folders for cosmetic reasons:
  - `backend/` — NestJS 10 + Fastify + Prisma 5 + PostgreSQL + Redis + BullMQ (Modular Monolith, `/api/v1`).
  - `admin-web/` — **React 18 + Vite + TypeScript + Tailwind CSS + React Query + React Router + Vitest** (SPA — **NOT Next.js**).
  - `deal one app/` — Active **Flutter** mobile app (Riverpod, GoRouter, Dio, Shorebird).
  - `backend_tests/` — Independent Python **Pytest** (functional, integration, security) + Locust load test harness.
  - `scripts/` — Operational & audit scripts (DB backup/restore, dataset builders, E2E audit).
- **Strict Directory Separation**:
  - Never mix `deal one app/` (active mobile app) with the legacy `market_space/` subdirectory inside the repo.
  - Note: `../market_space` may exist as an OS symlink to this repo root; always verify paths before editing.
- **No Unrequested Restructuring**: Do not move files, rename directories, or refactor unrelated modules outside the requested task scope.

---

## 2. Smart Skill Routing

Select skills **on demand by task type**. Never load all skills on every request. Always read the chosen skill's `SKILL.md` before applying it.

| Scope / Task Type | Skills to Activate | Notes |
| --- | --- | --- |
| Complex / Large tasks, architecture, multi-module features | `brainstorming`, `writing-plans`, `test-driven-development`, `requesting-code-review` | Use `subagent-driven-development` or `executing-plans` for multi-step plans. |
| Bugs, test failures, unexpected behavior | `systematic-debugging`, `verification-before-completion` | Find root cause before patching; verify with fresh command output. |
| Mobile app (`deal one app/`) | `flutter-apply-architecture-best-practices`, `flutter-build-responsive-layout`, `flutter-fix-layout-issues`, `flutter-add-widget-test`, `dart-run-static-analysis`, `dart-add-unit-test`, `dart-fix-runtime-errors` | Pick only matching skill(s). Apply layering principles only — keep existing **Riverpod + GoRouter + Dio** stack & folder structure (do not introduce `provider`, `get_it`, or `freezed`). |
| NestJS Backend (`backend/`) | `test-driven-development`, `systematic-debugging`, `verification-before-completion`, `context7-mcp` | Follow existing Modular Monolith patterns; use `context7-mcp` for NestJS 10 / Fastify / Prisma 5 / BullMQ docs. |
| Admin Dashboard (`admin-web/`) | `vercel-react-best-practices`, `vercel-composition-patterns`, `web-design-guidelines` | **Exclude Next.js rules** (`server-*`, RSC, Server Actions, App Router, `next/*`), **React 19-only rules** (`react19-*`, app uses React 18), and **SWR** (app uses `@tanstack/react-query`). Apply React 18 + Vite SPA rules only. |
| PostgreSQL / Prisma schema, indexes, queries, migrations | `supabase-postgres-best-practices` (`~/.gemini/config/skills/supabase-postgres-best-practices/SKILL.md`) | Consult before writing migrations or optimizing queries (read by direct path if omitted from skill list by context budget). |
| Browser / UI E2E testing | `webapp-testing`, `chrome-devtools` | Use only when browser-level verification or UI debugging is needed. |
| Library / API docs lookup | `context7-mcp` | Use when verifying version-specific library APIs. |

---

## 3. Safety & Protection Rules (Hard Constraints)

- **No Automatic Deployment**: Never trigger deployments (Railway, Docker prod, Shorebird push, Vercel, app stores) automatically.
- **No Production Data Deletion**: Never drop tables, truncate data, or run destructive seed/reset scripts (`prisma:seed:clean-demo`, `prisma:seed:reset-demo`, `restore-db.sh`) against staging or production databases.
- **No Secret / Env Changes**: Never modify `.env`, secrets, API keys, or environment variables without explicit user approval, and never log or commit secrets.
- **Safe Migrations Only**: Never create or apply risky/destructive database migrations (column/table drops, type narrowing, lock-heavy alters) without a documented **rollback plan** and explicit user approval.
- **Preserve API Contracts**: Do not break `/api/v1` routes, DTO schemas, status codes, or OpenAPI contracts without explicit approval and coordinated client updates.
- **Preserve Auth & RBAC**: Never weaken or bypass authentication guards, admin RBAC permissions, rate limits, or resource-ownership checks (BOLA/IDOR protection).
- **No Destructive Git Operations**: Never run `git reset --hard`, `git push --force`, `git clean -fd`, `git branch -D`, or `git checkout -- .` without explicit user approval.

---

## 4. Verification & Test Commands

**Never claim a fix or feature passes without actually running the relevant verification commands and reading their output.**

- **Backend (Jest Unit & Build)** — from `backend/`:
  - Unit tests: `npm test` (single file: `npx jest <path/to/file.spec.ts>`)
  - Type-check / build: `npm run build`
  - Lint: `npm run lint`
  - Jest E2E (when needed): `npm run test:e2e` (single spec: `npx jest --config ./test/jest-e2e.json test/<name>.e2e-spec.ts`)
- **Backend Security & Pytest Suite** — from `backend_tests/` (requires running local backend):
  - All Pytest suites: `.venv/bin/pytest`
  - Security tests (BOLA/IDOR/auth/rate-limit): `.venv/bin/pytest security/`
  - Functional API tests: `.venv/bin/pytest functional/`
- **Admin Web (Vitest & Build)** — from `admin-web/`:
  - Unit / component tests: `npm test` (`vitest run`)
  - Type-check & production build: `npm run build` (`tsc -b && vite build`)
- **Flutter Mobile App** — from `deal one app/`:
  - Static analysis: `flutter analyze`
  - Unit & widget tests: `flutter test` (single file: `flutter test test/<path>`)
- **End-to-End Audits (when needed)**:
  - Marketplace API/DB audit (local dev only): `node scripts/e2e_marketplace_audit.mjs`
  - Admin browser E2E: Playwright via `webapp-testing` against local `admin-web` (`npm run dev`).

---

## 5. Task Execution Workflow

Classify every task before starting and scale ceremony accordingly:

- **Small Tasks** (minor bugfix, copy/style tweak, single-file edit):
  - Execute directly, keep diff minimal, run targeted verification.
- **Medium Tasks** (single feature slice, endpoint + UI wiring, moderate bug investigation):
  - Brief analysis → concise implementation plan → implement → run relevant tests & build checks.
- **Large Tasks** (cross-stack feature, schema/auth/RBAC changes, complex refactor):
  - Brainstorming → written plan → TDD (`test-driven-development`) → full verification (`verification-before-completion`) & code review.

**Approval Gate**: Always pause and ask for explicit user approval before:
1. Architectural changes or new dependencies.
2. Large cross-cutting refactors or API contract changes.
3. Database migrations, env/secret edits, or any production-risk action.
