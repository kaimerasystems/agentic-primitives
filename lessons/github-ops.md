---
tags: [lesson, github, git, deployment]
date: 2026-04-13
---

# GitHub Operations — Lessons Learned

## gh repo create + push

- **`gh repo create --source=. --push` can fail** if the repo creation succeeds but the push doesn't authenticate properly. The error looks like `remote: Repository not found. fatal: repository not found` even though the repo was just created.
- **Fix:** Create the repo first (`gh repo create`), then add remote and push separately:
  ```bash
  gh repo create your-org/repo-name --private --description "..."
  git remote add origin https://github.com/your-org/repo-name.git
  git push -u origin main
  ```
- **If `gh repo create` says "Name already exists"** — the repo was created on the first attempt, the push just failed. Skip creation and just push.

## Working from temp directories

- When building a new repo in `/tmp/`, always `git init` first, then build the structure, then `git add -A && git commit` before creating the remote.
- **Don't use `--source=.` with `gh repo create` from temp dirs** — it sometimes fails to resolve the path correctly. Use the two-step approach above.

## CRLF Warnings

- On Windows, git will warn about LF→CRLF conversion for every file. These are harmless warnings, not errors. They don't affect functionality.
- If you want to suppress them: `git config core.autocrlf true`

## Auth

- `gh auth status` shows current auth.
- Token scopes needed for repo creation: `repo`, `workflow`
- If you have multiple GitHub accounts (e.g. personal + company), keep them distinct in `gh` — `gh auth switch` between them. Don't mix.

## Repo Naming

- Use kebab-case for repo names
- Pick `--private` or `--public` deliberately, not by default
- Always include `--description`
