---
name: github-push
description: Commits a working daily snapshot and pushes to the private GitHub repo ai-job-coach. Use when the user asks to commit, push, ship, or end the daily session.
---

# GitHub push

Run from the repo root. Do not force-push `main`. Do not `--no-verify`.

## Steps

1. In parallel: `git status`, `git diff`, `git log -5 --oneline`, `git remote -v`.
2. Confirm the tree is not broken for today’s playbook day. If it is, fix first.
3. Stage tracked project files. **Never** stage `.env`, credentials, `venv/`, or `node_modules/`.
4. Commit message: `day-N: <why>` using N from [PROGRESS.md](../../../PROGRESS.md) (or the day just completed).
5. If `origin` is missing: `gh auth status`, then `gh repo create ai-job-coach --private --source=. --remote=origin` (do not pass `--push` until the commit exists).
6. `git push -u origin HEAD`.
7. Update [PROGRESS.md](../../../PROGRESS.md) last-ship + log. If this ship completed the current day, set **Current day** to N+1 (cap 30).

On PowerShell, pass the message as a simple `-m` string. Do not use bash heredoc.
