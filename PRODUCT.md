# Job Coach

A job-search coach for people applying to roles: paste a resume and a job description, and get a tailored resume rewrite, a cover letter, and interview Q&A you can save and reuse.

## Who it is for

People applying to jobs who already have a resume and a target posting, and need tailored application materials plus interview prep.

## What output the user gets

- A resume rewrite aligned to the posting
- A matching cover letter
- Interview questions with suggested answers drawn from that posting and resume

## 3 core MVP features

1. Tailor a resume to a job posting
2. Generate a matching cover letter
3. Generate interview questions and suggested answers from that posting

Do not add a fourth MVP feature unless the product owner explicitly updates this file.

## Stack

- API: FastAPI (Python)
- UI: React (`frontend/`)
- LLM: Anthropic Claude, called from the **server only**
- Git: private GitHub repo (suggested name `ai-job-coach`)

## Architecture the human owns

The product owner defines data flow, input validation, and the core user flow. Coding assistants speed up boilerplate and edge cases. Do not redesign the product, swap the stack, or expand MVP scope in a daily session.

### Intended data flow (Day 1 lock)

1. User pastes resume text and job-description text (later: pick a mode: resume / cover letter / interview).
2. React sends those fields to FastAPI. No Anthropic key in the browser.
3. FastAPI validates input, builds a server-side system prompt plus untrusted user content, calls Anthropic, returns text (later: stream, then structured fields).
4. UI shows the output. Later days persist users, sessions, inputs, and outputs.

### Core user flow

Paste resume + job description → submit → read generated output → copy or save (history comes in week 2).
