---
name: self-improving-loop
description: |
  Design or audit a self-improving AI loop for any workflow, business process, or company function. Use this skill when the user says "design a loop for X", "make X self-improving", "audit this process for AI", "is this AI-native?", "how do I automate X end-to-end?", or references the YC / Tom Blomfield self-improving company framework. Applies the 5-layer loop (sensor / policy / tools / quality gate / learning) and the 6 operating principles. Distinguishes a real self-improving loop (closes overnight without humans) from a sidekick (humans still file tickets when it fails).
---

# Self-improving AI loop

Apply the YC self-improving-company framework to design or audit a workflow.

**Framework**: [`../../lessons/self-improving-loops.md`](../../lessons/self-improving-loops.md)
**Source**: YC Root Access — Tom Blomfield, "How to Build a Self-Improving Company with AI" (https://youtu.be/t-G67yKAHBQ)

## Modes

Pick one based on what the user is asking for. If ambiguous, ask which.

### Mode A — Audit
Given a workflow the user already runs, score it against the 5 layers and report what's missing. Triggers: "audit X", "is this self-improving?", "what's wrong with my X process?"

### Mode B — Design
Given a workflow the user wants to make self-improving, design each layer concretely with named artifacts. Triggers: "design a loop for X", "make X self-improving", "how would I automate X?"

## The 5 layers

1. **Sensor** — what signals from the world enter the loop? (emails, telemetry, tickets, code changes, cancellations, recordings)
2. **Policy** — what's autonomous, what needs approval, what gets logged?
3. **Tools** — deterministic APIs the AI can call (query DB, deploy, send email, post PR)
4. **Quality gate** — evals, safety filters, human review for high-risk actions
5. **Learning** — when the gate fails, what gets patched (which file/index/skill/spec), where, and by what mechanism? **This is the layer most workflows fail.**

## The kill question

After designing or auditing, ask:

> **"When this fails, does anything change automatically — or does a human file a ticket?"**

If the answer is "human files a ticket," the loop isn't done. It's a sidekick.

## Operating principles checklist

Score 6 principles alongside the 5 layers:

- [ ] **Recorded** — every signal in the process is captured machine-readably. If not, fix this first; nothing else works without legibility.
- [ ] **No middle management** — no human-as-router step. AI does coordination.
- [ ] **Regenerable software** — dashboards/UIs treated as disposable, not curated.
- [ ] **Humans at the edges** — humans only at high-stakes, novel, ethical, or high-emotion moments.
- [ ] **Token-aware** — token usage is observed (not used as a leaderboard).
- [ ] **Self-regenerating artifact** — at least one durable artifact (manual, doc, dashboard, skills file) regenerates from underlying recorded data.

## Output template

```markdown
## [Process name] — Loop [audit|design]

| Layer | Detail | Status |
|-------|--------|--------|
| Sensor | [signals + capture mechanism] | ✅ / ⚠️ / ❌ |
| Policy | [autonomy rules, approval gates, logging] | |
| Tools | [deterministic APIs available] | |
| Quality gate | [eval criteria + reviewer] | |
| Learning | [failure → patch target → deploy mechanism] | |

### Principles
- Recorded: [Y/N + gap]
- Middle-mgmt removed: [Y/N]
- Regenerable software: [Y/N]
- Humans at edges only: [Y/N]
- Token-aware: [Y/N]
- Self-regenerating artifact: [Y/N + which artifact]

### Kill question
Does this close without a human? **[Y/N]** — [what breaks if not]

### Recommended first iteration
[The smallest end-to-end loop that closes layer 5 autonomously. Ship this before adding scope.]
```

## How to apply (rules of thumb)

- **Start with layer 1.** If signals aren't recorded, no other layer matters. The standing line: "if it wasn't recorded, it didn't happen."
- **Layer 5 is usually the gap.** Most "AI-powered" workflows have sensors, tools, and gates — but no auto-patch mechanism. Be blunt about this; don't grade on a curve.
- **The first iteration must close end-to-end, even if narrow.** A loop that handles 1 failure mode autonomously beats a loop that handles 20 failure modes but always pages a human.
- **Name the patch target concretely.** "Updates the system" is not a learning step. "Appends a row to `skills/db-queries.md` and re-indexes" is.
- **Prefer regenerating over editing.** When the manual is wrong, regenerate it from raw recordings; don't patch it in place.

## See also
- Framework note (full version with examples): [`../../lessons/self-improving-loops.md`](../../lessons/self-improving-loops.md)
- Related: [[mcp-building]], [[brain-repo-ops]] — both are candidate processes for first-loop conversion.
