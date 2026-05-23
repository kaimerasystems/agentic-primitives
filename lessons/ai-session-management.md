---
tags: [lesson, ai-sessions, context-window, handoff, compact, claude-code]
date: 2026-05-21
source: "Matt Pocock — '/handoff is my new favourite skill' (https://youtu.be/dtAJ2dOd3ko, 2026-05-21)"
---

# AI Session Management — Smart Zone, Handoff, Compact

How to keep AI coding sessions productive instead of letting context dilute the agent into mush.

## Smart zone vs dumb zone

Even with a 1M-token context window, the practical "smart zone" is the first ~120k tokens. Past that, attention diffuses — the agent has too many tokens to compute attention relationships against and starts giving worse responses.

- **0 — ~120k**: smart zone. Tight attention, fast tool selection, accurate file edits.
- **~120k — ~400k**: dumb zone. Output quality degrades subtly. The agent starts hedging, missing details, repeating itself.
- **400k+**: forget about it. Tasks that need precision die here.

**Implication**: budget context like you budget money. Track session size mentally. When you're approaching 100k and the work is still going, you need a recovery strategy.

## Two recovery strategies — compact and handoff

These are different shapes of work. Don't confuse them.

| | `/compact` | `/handoff` |
|---|---|---|
| **Use when** | Same task, need fresh context window | Different task, want to keep parent session pure |
| **Result** | One session continues, history summarized | Two parallel sessions, each focused |
| **Persistence** | Summary nugget at top of new session | Markdown doc in a `_handoffs/` directory |
| **Best for** | Long single-thread work (iterative debugging, deep refactor) | Side tasks that shouldn't pollute the main thread |
| **Risk** | "Sediment" — layers of summarized history can drop critical detail | Orphan: child session never written, or never returns to parent |

## When to compact

- Deep debugging where you've tried 5 approaches and need to remember they failed but the file edits are getting muddled
- Long refactor that's still one logical unit of work
- The work itself is the only thing — there's no clean side task to split off

## When to handoff

- Mid-grilling/planning session, you notice a refactor opportunity → handoff so the planning thread stays focused
- Need a prototype to answer a question before continuing → handoff to a prototype session, get it back via return-to-parent
- Different satellite is better suited (e.g. Codex for big diffs)
- Context is at 110k+ and the current task is *almost* done — finish it, then handoff the next thing instead of compacting

## The DIY-subagent pattern

Handoffs make plain markdown files. That's by design. Pattern:

1. **Parent** session is mid-work, writes handoff with `return-to-parent: true`
2. **Child** session opens fresh in a new Claude Code window (or different agent stack), reads the handoff, does focused work in its own 120k smart zone
3. **Child** writes a return doc (`-return.md`) describing outcomes + decisions + next-parent-action
4. **Parent** resumes by reading the return doc — gets the *learnings* from the child without spending tokens on the child's intermediate work

This is the cheap version of native subagents. Use it when:
- The work needs its own large context (child can blow past 100k without affecting parent)
- You want cross-satellite verification (parent on one stack, child on another)
- The native subagent SDK doesn't expose what you need

Use **real subagents** when:
- The work is small enough to fit in the current session
- The specialist's persistent lessons file is load-bearing
- You don't want to lose result visibility (subagents return to the parent in the same conversation; handoff children don't unless you set `return-to-parent: true`)

## Cross-satellite conventions

Handoffs cross satellite boundaries via the brain repo. Things to consider:

- **claude-code** — default target. Reads handoff fluently, uses skills/subagent suggestions natively.
- **Codex** — reads `AGENTS.md` hooks; reference its conventions in the handoff Context section.
- **Other local agent stacks** — if they have their own state sync, the handoff doc must live in the shared brain repo (already does).
- **Web-only agents** — not local; handoff doc gets pasted into the conversation by the user.

## The kill questions (apply before writing a handoff)

1. **Can you state the out-of-scope explicitly?** If no, you don't have a real boundary — reconsider whether this is a fork or just the same work.
2. **Have you set return-to-parent?** Forgetting this orphans the parent. Pick a value.
3. **Is the goal a single concrete deliverable?** Multi-goal handoffs blur the child session and produce muddy returns.
4. **Are pointers used instead of copies?** Duplication bloats the doc and rots fast.
5. **Are secrets redacted?** Default to over-redact.

## What kills handoffs in practice

- **No purpose** — "let's hand this off" with no sentence stating *what for*. Useless.
- **Bloated context dump** — copying entire files into the handoff instead of pointing at them. Rots fast, blows the child's smart zone before it starts.
- **No out-of-scope** — child drifts, does adjacent work, returns with the wrong thing.
- **Forgetting return contract** — orphans accumulate, parent never resumes, work disappears.
- **Stale handoffs** — pending docs >7 days old usually mean abandoned work. Review them weekly or convert to GitHub issues / TODOs.

## Skill

`/handoff [<target-satellite>] <purpose>` — see [`../skills/handoff/SKILL.md`](../skills/handoff/SKILL.md). Writes to a `_handoffs/` directory in your brain repo. A periodic regenerator can manage lifecycle (surface pending, prune consumed >30d, flag orphans >7d).
