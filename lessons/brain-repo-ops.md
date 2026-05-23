---
tags: [lesson, brain-repo, obsidian, git, protocol]
date: 2026-04-13
---

# Brain-Repo Operations — Lessons Learned

A "brain repo" is the L1 layer from [[agentic-primitives#5-three-layer-memory]] — a git-tracked directory of markdown files that multiple AI satellites read on every session and write to during work. The concrete example shape used below is built on Obsidian, but the protocol is substrate-agnostic.

## Session Protocol

Every Claude Code session working in the brain repo MUST:

1. **Start:** Read `_briefing.md`, `Identity/SOUL.md` (persona), `Identity/USER.md` (user profile), `Sessions/_recent.md`, last 20 lines of `_log.md`. A `session-start-preload` hook can auto-inject these when cwd is in the brain repo, **and** detect briefing staleness vs newest log entry — if `_briefing.md` is ≥7 days behind `_log.md`, emit a `<reconciliation-needed>` directive telling the agent to delegate to a curator agent before substantial work.
2. **During:** Append to `_log.md` for significant actions. Format: `[YYYY-MM-DD] [satellite] VERB - description`. A PostToolUse git-commit-logger hook can auto-append commits in tracked work areas.
3. **End:** A SessionEnd hook auto-runs a regenerator script. The script is idempotent — it collects log entries since the last manual cutoff (briefing's `date:` frontmatter or `AUTO-REGEN-START` marker date) and maintains a marker-delimited block in `_briefing.md` "Completed since prior briefing" section, plus prepends stub entries to `_recent.md` for new session files. Human reconciliation = update briefing prose and delete the AUTO-REGEN markers to reset the cutoff.

Skipping the protocol no longer makes other satellites fly blind — the hooks close the loop. But the auto-regenerator does NOT prune open threads, promote new STARTED items into Active Priorities, or synthesize prose; those still need human / curator-agent judgment.

## Claude Code hook events (verified 2026-05-21)

- `SessionStart`, `SessionEnd`, `Stop`, `SubagentStop`, `PreToolUse`, `PostToolUse`, `UserPromptSubmit`, and ~20 others — all real per docs.claude.com/en/docs/claude-code/hooks. Every payload includes `cwd`, `session_id`, `hook_event_name`, `transcript_path`.
- **Don't trust subagent recall on hook event names — verify against docs.** A subagent invocation in one session gave a wrong answer (claimed `SessionEnd` didn't exist); direct WebFetch on the official docs corrected it. Web-search-before-factual-claims rule applies to subagent output too.

## File Organization (example)

- **Discoveries/** — raw findings from sweeps and analysis (dated files)
- **Projects/** — active work with action plans
- **Memory/Lessons/** — knowledge base (topic files, never repeat mistakes)
- **Sessions/<satellite>/** — session logs (dated), per satellite
- **Identity/** — USER.md, SOUL.md, AGENTS.md (canonical user profile and agent index)
- **People/** — external personal documents (credit reports, pay stubs) — store originals + extracted PNGs here, gitignored

## USER.md / Identity Maintenance

- **USER.md is the canonical user profile.** All satellites read it.
- **Update it incrementally** — don't rewrite the whole file, edit specific sections.
- **Verify before writing** — read the file first, check what's already there, avoid duplicates.
- **Watch for encoding issues** — files synced across satellites can pick up UTF-8 artifacts (e.g. `â€"` instead of `—`). New edits should use proper UTF-8 without BOM. See [[windows-tools#powershell-5-1-file-encoding]].

## Git

- **Track the brain repo in a private GitHub repo** (or keep entirely local + backed up).
- **Don't auto-commit** — only commit on explicit instruction.
- **Don't push** — only push on explicit instruction.
- **Sensitive files** (credit reports, pay stubs, anything personal) live in the repo behind `.gitignore` — be mindful about what gets committed. Run a secret scan before each push (`gitleaks detect` or equivalent).

## Common Mistakes

- **Don't create new files when you can edit existing ones** — prevents file bloat.
- **Don't write raw data to `_log.md`** — keep it to one-line summaries.
- **Don't forget to update `_briefing.md`** — it's the first thing every satellite reads.
- **Don't put lesson content in the index** — `_index.md` is just pointers; content lives in topic files.
- **Check file exists before editing** — `Edit` tool fails if the string isn't found, often due to encoding differences from prior edits.
