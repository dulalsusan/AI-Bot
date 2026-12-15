---
name: daily-ship
description: Implements exactly one day of the 30-day job-coach plan (FastAPI, React, Anthropic). Use when the user says today, do today, day N, daily ship, continue the 30-day plan, or start the next day.
---

# Daily ship

## Steps

1. Read [PRODUCT.md](../../../PRODUCT.md) and [PROGRESS.md](../../../PROGRESS.md). Day number is **Current day** unless the user named a day.
2. Read only that day’s section in [docs/day-playbook.md](../../../docs/day-playbook.md) (skill `day-playbook`).
3. Implement that checklist only. Refuse extra features, other days, or stack changes.
4. Verify a working state for **this** day (install/run/health as applicable). Fix breakage before stopping.
5. If the user asked to ship, commit, push, or end the day, follow skill `github-push` and then set PROGRESS.md to the next day (or mark Day 30 shipped).

## Do not

- Scaffold future weeks.
- Commit unless the user asked to ship.
- Put Anthropic keys in `frontend/`.
