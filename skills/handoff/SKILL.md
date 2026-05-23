---
name: handoff
description: |
  Spawn a focused side session by writing a handoff document that lets a fresh agent pick up cold. Use this skill when the user says "handoff", "hand this off", "fork this off", "fork to a new session", "spawn a side session", "split this off into another session", "let's do this elsewhere", or notes a task that's clearly out of scope from the current work but worth doing. Also appropriate when the current Claude Code session is getting heavy (>=100k tokens) and the user wants to preserve smart-zone focus on the main thread. Distinct from /compact: handoff spawns a PARALLEL session for a DIFFERENT task; compact resets the context window for the SAME task. Optional first argument is the target satellite (claude-code default; codex and other agent-stack slugs accepted); rest is the purpose sentence.
---

# /handoff

Spawn a focused side session by writing a handoff document the next agent can pick up cold.

## When to use

- User says "handoff X" / "fork this off" / "spawn a side session" / "let's pick this up in another session"
- Current session is past ~100k tokens and the user wants the main thread to stay sharp
- A task is clearly out of scope from current work but worth doing
- Cross-satellite work needed (a different agent stack is better suited than current Claude Code)

## When NOT to use

- The task IS the current session's main thread — use `/compact` instead
- The task is a small subtask that fits a specialist subagent — just delegate inline
- The task fits a TODO list or GitHub issue — file it there, not a handoff doc

## Arguments

`/handoff [<target>] <purpose>`

- `<target>`: optional first token. Accepted values: `claude-code` (default), `codex`, plus any other satellite slug your setup uses.
- `<purpose>`: rest of the line — the one-sentence reason for the handoff

Examples:
- `/handoff add retry logic to the foobar MCP client`
- `/handoff codex refactor the migration engine for clarity`
- `/handoff set up nightly snapshots on the dev box`

If `<purpose>` is missing, ask the user for it. Never write a handoff without an explicit purpose — purposeless handoffs are noise.

## What to do

1. **Determine target satellite.** Parse the first arg token. If it matches a known satellite slug, treat as target; else default to `claude-code` and treat all args as purpose.

2. **Determine return contract.** Ask the user briefly: "should the child session write a handoff back to this parent when done, or run autonomously?" Default to **return-to-parent** for grilling/planning forks; **autonomous** for refactors/ops tasks. If unclear, ask.

3. **Identify out-of-scope explicitly.** Don't skip this. The whole point of handoff vs compact is a real boundary. If you can't articulate what NOT to touch in the child session, the handoff doesn't have a real boundary and you should reconsider.

4. **Pointer over duplication.** Reference files, brain-repo docs, GitHub issues, log entries by path. Don't copy their contents into the handoff. The child will read the pointers fresh.

5. **Redact secrets.** Scan the context for API keys, passwords, bearer tokens, AWS access keys (AKIA...), session tokens, PII. If any present, replace with `[REDACTED — see <secret-store-path>/<name>]` placeholders. When in doubt, over-redact. Cite the secret store path or env var name so the child can resolve.

6. **Write to the brain repo.** Save to `<brain-repo>/Sessions/_handoffs/YYYY-MM-DD-HHmm-<slug>.md`. The `_handoffs/` directory should be gitignored. A periodic regenerator can manage lifecycle (prune at 30d if consumed, flag as orphan at 7d if still pending).

7. **Tell the user where it is and how to consume.** Print the absolute path and a one-line snippet on how to open a fresh session against it (`claude-code "$(cat <path>)"`, paste into a new agent session, etc.).

## Output template

The handoff doc itself must follow this exact structure:

```markdown
---
status: pending
parent: <satellite> session on <date> — <brief parent-session id>
target: <target satellite>
return-to-parent: <true|false>
date: YYYY-MM-DD
tags: [handoff, <target>]
---

# Handoff: <one-sentence purpose>

## Why this is split from the parent
<2–4 sentences. What spawned this? Why isn't it part of the parent's thread? What changes if we don't fork?>

## Goal
<Concrete, single-paragraph next deliverable. What "done" looks like for this child session.>

## Out of scope (do NOT touch)
- <thing 1>
- <thing 2>
- <thing 3>

## Context (pointers, not copies)
- <file path>:<lines> — <why relevant>
- <brain-repo doc path> — <why relevant>
- <GitHub issue/PR URL> — <why relevant>
- <log entry from `_log.md` dated YYYY-MM-DD> — <why relevant>

## Suggested skills
- `/<skill-name>` — <why it'll help>
- `/<skill-name>` — <why>

## Suggested subagent
- `<agent-name>` — <when in this session to delegate>
(or "none — handle inline" if no specialist fits)

## Return contract
- **return-to-parent: true** → "When done, write `Sessions/_handoffs/YYYY-MM-DD-HHmm-<slug>-return.md` describing outcomes + decisions + next-parent-action. Parent will resume by reading this file."
- **return-to-parent: false** → "Autonomous. Mark this handoff `status: consumed` when done; no return write."

(use whichever applies — don't include both)

## Redacted secrets
<empty section if no secrets present; otherwise:>
- `[REDACTED — see <secret-store>/<name>]` for <what it is>
- `[REDACTED — env var <NAME>]` for <what it is>

## How to consume

Open a new Claude Code session in the appropriate directory, then paste:
> Read `Sessions/_handoffs/YYYY-MM-DD-HHmm-<slug>.md` and execute the goal. Honor the out-of-scope list. Invoke suggested skills. Follow the return contract.

For cross-satellite targets, prepend instructions specific to that satellite's conventions.
```

## After writing the file

Print to the user (under 60 words):
- Absolute path
- One-line copy-paste prompt for the next session
- If return-to-parent: remind the user to resume the parent session against the return doc when the child reports done

## Lifecycle (managed by a regenerator)

A SessionEnd regenerator script can maintain `_handoffs/`:
- **Pending handoffs** surface in `_briefing.md` under "Pending handoffs" so the user sees them across sessions
- **Pending handoffs ≥7 days old** get flagged as orphans (in an AUTO-STALE block)
- **Consumed/abandoned handoffs ≥30 days old** are pruned automatically
- Mark status as `consumed` (success) or `abandoned` (gave up) by editing the frontmatter; the regenerator handles the rest

## Related lesson

See [`../../lessons/ai-session-management.md`](../../lessons/ai-session-management.md) for the smart-zone vs dumb-zone mental model + compact-vs-handoff trade-offs + parent↔child round-trip pattern.

## See also

- [`/self-improving-loop`](../self-improving-loop/SKILL.md) — frame any process as a 5-layer recursive loop (different shape — design tool, not runtime tool)
