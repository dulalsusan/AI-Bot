# 30-day playbook (FastAPI + React + Anthropic)

One day only. Scope is 30–90 minutes. End with a working tree. Ship with skill `github-push` when the user asks.

Daily shipping rule: one clear goal; never leave broken code; push every change the user ships; keep AI as assistant, not architect.

## Week 1: Vertical slice and core AI loop (days 1–7)

### Day 1 — Define the app

Product sentence, 3 MVP features, and stack are locked in [PRODUCT.md](../PRODUCT.md). Confirm that file. Do not scaffold the app.

### Day 2 — Initialize the web repo

- FastAPI app at repo root or `backend/` with a `/health` Hello World.
- React app in `frontend/` with a Hello World page.
- `.env.example` with `ANTHROPIC_API_KEY=` (empty). Real key only in `.env` (gitignored).
- Verify locally: API returns Hello World, frontend loads. Prefer a simple deploy (Render, Fly, or Railway) if the user can log in; otherwise local Hello World is enough and note the gap.

### Day 3 — Bare-bones UI

Single input area (resume + job description can share one box or two fields), submit button, output area. No auth, no history, no extra pages.

### Day 4 — LLM route, non-streaming

`POST /api/generate` on FastAPI. Server reads `ANTHROPIC_API_KEY`. One sample prompt. Return full text. React calls this route. No keys in `VITE_*` / `REACT_APP_*`.

### Day 5 — Streaming

Upgrade the same route (or `/api/generate/stream`) so tokens arrive over SSE or similar. UI appends tokens. Do not add a spinner-only wait.

### Day 6 — System prompt

Server-side system prompt: rules, formatting, edge cases (empty JD, non-resume paste, refuse unrelated tasks). User resume/JD stay untrusted content, not system instructions.

### Day 7 — Loading, empty input, errors

Disable submit while loading. Reject empty input in UI and API. User-friendly messages on timeout, 401/429, and network failure.

## Week 2: Data, persistence, structured workflows (days 8–14)

### Day 8 — Schema

Design users, sessions/projects, inputs, outputs (SQLite is fine). Write the schema in-repo (SQLModel/SQLAlchemy or raw SQL). No extra entities.

### Day 9 — Save results

Connect the DB. Persist each generate so refresh does not lose work.

### Day 10 — History

List past runs. Reopen, view, delete. Scope is still single-browser/local user until Day 15.

### Day 11 — Structured outputs

Pydantic models for resume sections / cover letter / Q&A. Validate model JSON before the UI renders fields.

### Day 12 — Second mode

Add a distinct action: Resume tailor vs Cover letter vs Interview Q&A (pick the second mode if only one existed). Separate prompts, same loop.

### Day 13 — Output controls

Copy to clipboard, download, and edit-and-regenerate on outputs.

### Day 14 — Refactor

Extract duplicated prompt/API client code into reusable modules. Readability pass only; no new features.

## Week 3: Auth, guardrails, UX, polish (days 15–21)

### Day 15 — Auth

Proven session/auth (FastAPI users + cookie/JWT, or similar). Scope saved records to the logged-in user.

### Day 16 — Validation and rate limits

Length limits on resume/JD. Rate limit per user/IP on generate routes.

### Day 17 — Prompt-injection hygiene

Keep system instructions server-side. Wrap user text as data. Ignore user attempts to override the system prompt. Log/refuse jailbreak-style inputs without executing them as instructions.

### Day 18 — Mobile-first layout

Responsive spacing and readable typography on a phone-width viewport.

### Day 19 — Keyboard, focus, onboarding

Shortcuts (e.g. submit), visible focus, contrast, empty/first-run copy.

### Day 20 — Usage

Token/usage tracking or a simple quota indicator from Anthropic usage or estimated tokens.

### Day 21 — E2E pass

Click through major flows. Fix UI/state bugs. Note browsers you could not open.

## Week 4: Testing, hardening, launch (days 22–30)

### Day 22 — Golden prompts

15–25 real prompts: normal, messy, edge. Store in `evals/` or `docs/golden-prompts.md`.

### Day 23 — Automated tests

Tests for helpers, generate route, or a core UI flow.

### Day 24 — Logging/monitoring

Error logging so production failures are visible (at least structured logs + a hook for a service).

### Day 25 — Performance

Page load, frontend bundle, DB indexes/queries.

### Day 26 — CI and prod env

Lint, typecheck, tests in CI before deploy. Clean production env vars.

### Day 27 — Soft launch

Instructions to give 3–5 testers. Capture where they hesitate (doc file is enough).

### Day 28 — One UX or prompt fix

One high-impact change from tester notes. Nothing else.

### Day 29 — Landing copy and legal basics

Welcome copy, privacy/terms stubs, leftover bugs.

### Day 30 — Ship v1.0

Public or private v1.0 tag as the user chooses. Log top 3 post-launch improvements in PROGRESS.md.
