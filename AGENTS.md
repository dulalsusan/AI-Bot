# Agent brief

This repo is a 30-day job-coach web app. Follow [PRODUCT.md](PRODUCT.md). One clear goal per day. End every session in a working state.

## Stack

FastAPI + React + Anthropic on the server. Private GitHub. Never put API keys in frontend code.

## How to work

- Read [PROGRESS.md](PROGRESS.md) for the current day. Implement only that day from [docs/day-playbook.md](docs/day-playbook.md).
- You are an assistant, not the architect. Do not invent features, stack changes, or a new product.
- Use skill `daily-ship` when the user says today, day N, or continue the plan.
- Use skill `github-push` when the user says ship, commit, push, or done for today.
- Run `.\daily.ps1` to implement the current day with Copilot CLI and commit/push it after the required checks pass. Requires Copilot CLI authentication and GitHub push access.
- Do not commit unless the user asked to ship. Do not force-push `main`. Do not skip git hooks.

## Working tree

Never leave broken code at the end of a daily session. Verify install/run for that day’s scope before shipping.
