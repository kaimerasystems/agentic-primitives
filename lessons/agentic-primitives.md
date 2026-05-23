---
tags: [lesson, framework, agents, skills, resolvers, memory, evals, yc]
date: 2026-05-22
source: "Stanford CS153 Frontier Systems — Garry Tan + Diana Hu (YC), 'The AI Native Company: How One Founder Becomes a 1000x Engineer' (https://youtu.be/Lri2LNYtERM, 2026-05-20, 47:14)"
related: [[self-improving-loops]], [[design-principles]], [[skill-management]]
---

# Agentic Primitives — Skills, Resolvers, Skillify, CheckResolvable, Three-Layer Memory

The implementation-layer companion to [[self-improving-loops]]. Where that lesson covers WHY loops self-correct (sensor / policy / tools / gate / learning), this lesson covers HOW each building block is constructed: the named primitives Garry Tan distilled from building `gstack` (87k GitHub stars), `gbrain` (3-layer memory), and refining the agent harness at YC.

These primitives are not theoretical. They are the literal interfaces between you, your agent, and the work. If a piece of your setup doesn't fit cleanly into one of these, it's either ad-hoc state that should be promoted, or it's invented machinery that should be deleted.

## The five primitives

### 1. Skill — the recipe

A **skill** is a markdown runbook that teaches an agent how to do a thing. "You're throwing a wedding. What's the runbook?" Any agent — or any human — should be able to read it and execute.

Anatomy (from Tan's `/investigate` example):

```
# /investigate

params:
  TARGET   : entity to investigate
  QUESTION : what we want to know
  DATASET  : where to look

steps:
  1. scope the dataset
  2. build a timeline
  3. diarize every document
  4. synthesize
  5. argue both sides
  6. cite sources
  7. write the brief
```

Key property: a skill **can call deterministic code**. The markdown is the orchestrator; code is the trust layer. Tan's example: his `context-now.mjs` returns the current time so the agent stops hallucinating that it's 3am in Greenwich.

The rule of thumb from the talk: **if it's a process you'd hand to a new hire on day one, it's a skill candidate.**

### 2. Resolver — the lazy-loaded directory

The single biggest CLAUDE.md insight from the talk. **Before**: 20,000 lines crammed into `CLAUDE.md`. Slow responses, degraded attention — the model was drowning, not getting smarter. **After**: 200 lines. A decision tree of pointers.

A resolver is the master directory that maps a trigger → the skill or instruction file to load when that trigger fires. Instead of:

```
# CLAUDE.md (20k lines)
When writing the changelog, always include the issue ID, separate categories with --, ...
When deploying to staging, run the smoke test first, verify the canary, ...
When the cron fails, check the lock file, then the queue, ...
[hundreds more rules]
```

You write:

```
# AGENTS.md (200 lines — the resolver)
- "writing changelog"     → load Skills/changelog.md
- "deploying to staging"  → load Skills/deploy-staging.md
- "cron failure"          → load Skills/cron-recovery.md
```

The agent's loaded context stays clean. Knowledge becomes accessible **on demand**, not preloaded. This mirrors how Claude Code already works — it scans `~/.claude/skills/` and ALL the skill metadata is visible, but a skill's body is read only when triggered.

**Application rule**: when a new policy emerges, write it to a dedicated lesson file and add a one-line pointer in CLAUDE.md / AGENTS.md instead of inlining the rule. Don't let the resolver bloat.

### 3. Skillify — promoting a one-off into a permanent capability

The act of going up one level of abstraction. You did the thing once, manually, end-to-end. The output was good. **You don't want to do it that way ever again.** You say "skillify this."

Per the slide deck, the **10-item checklist** when promoting a failure or one-off into a permanent skill:

```
[ ]  1. SKILL.md            — the contract (name, triggers, rules)
[ ]  2. Deterministic code  — scripts/*.mjs (no LLM for what code can do)
[ ]  3. Unit tests          — vitest
[ ]  4. Integration tests   — live endpoints
[ ]  5. LLM evals           — quality + correctness
[ ]  6. Resolver trigger    — entry in AGENTS.md
[ ]  7. Resolver eval       — verify the trigger actually routes
[ ]  8. Check resolvable    — DRY audit (no two skills overlap)
[ ]  9. E2E smoke test
[ ] 10. Brain filing rules  — where this lives in memory
```

Tan's framing: *"Every failure becomes a skill. Every skill has tests. The bug becomes structurally impossible to repeat."*

The full lifecycle is captured in [[skill-management#skillify-lifecycle]]. The point: skillification is not optional polish. **Half a skill is worse than no skill** — it hallucinates capability the agent doesn't actually have, and the trigger may fire for the wrong work. Either complete the 10 steps or don't promote it.

### 4. CheckResolvable — the DRY audit

The trap that kills agent fleets at scale: trigger overlap. Two skills both claim to handle "deploy", and the resolver picks whichever loads first. Three lessons all say what to do during an audit. An agent's lessons.md contradicts a sibling agent's lessons.md.

**CheckResolvable** is the audit that walks every trigger across every skill + agent + lesson and confirms:

- No two skills bind to overlapping triggers
- Every documented trigger actually routes to something
- Every skill is referenced by at least one resolver entry (orphan detection)
- No skill duplicates another's intent under a different name

Tan's company-structure mapping calls this **audit and compliance** — the legal/ops function that prevents the org from contradicting itself. *"When I was sitting in your seat, I had no idea why so many people in so many human organizations had to spend so much time on audit and compliance. But now at age 45 building a lot of agentic systems and looking at Skillify and how much time I spend just trying to make the things like freaking work, you know? I actually understand now. Human systems are very messy and that's what CheckResolvable is."*

A working implementation lives at [`../scripts/check-resolvable.ps1`](../scripts/check-resolvable.ps1).

### 5. Three-layer memory

From `gbrain` (github.com/garrytan/gbrain), the architecture:

| Layer | What it is | Tech | Why |
|---|---|---|---|
| **L1 — Brain Repo** | Markdown files in git | Plain `.md` | Diffable. Greppable. Reviewable by humans. Karpathy-style knowledge wiki. **Source of truth.** |
| **L2 — Retrieval Layer** | Hybrid index over L1 | Postgres + pgvector. Vector + BM25 + Reciprocal Rank Fusion + backlink-boosted ranking + typed knowledge graph | Markdown grep doesn't scale past a few hundred files. Hybrid retrieval surfaces the right paragraph from thousands of notes. |
| **L3 — Agent Skills** | MCP server exposing typed tools over L1 + L2 | MCP, ~29 typed tools | Skills like `skillify`, `check-resolvable`, `book-mirror` are exposed as MCP tools so any agent (Claude Code, Codex, etc.) gets the same primitives. |

**Where to start**: L1 only. A vault of ~70+ markdown files across briefing, sessions, memory, identity, projects, system folders. Grep + Obsidian backlinks for retrieval. No L3 MCP exposing operations as typed tools yet — the closest is an agent specialized in vault maintenance, invoked by description rather than typed schema.

**Where to go next, if/when needed**:
- **L2** becomes necessary when grep stops returning the right paragraph and you're doing too many `Grep + Read` round-trips per session. The trigger is *retrieval pain*, not file count. Build it then, not before.
- **L3** is more interesting near-term — wrap the high-value brain-repo operations (regenerate briefing, append to log, query session by topic, find lesson by tag) as MCP tools so all satellites converge on the same interface.

## The two cross-cutting principles

### A. Latent vs deterministic — every primitive must pick one

This is the rule that prevents every agentic system from breaking. The slide deck:

| **LATENT** — where intelligence lives | **DETERMINISTIC** — where trust lives |
|---|---|
| Reading and interpreting | SQL queries |
| Synthesis across documents | Compiled code |
| Pattern recognition | Arithmetic, timestamps, math |
| Calls of judgment | Combinatorial optimization |
| Holding contradictions in mind | Same input → same output |

Tan's diagnostic: *"An LLM can seat 8 people at a dinner. Ask it to seat 800 and it hallucinates a chart that looks plausible and is completely wrong."* If the work is deterministic (combinatorial, arithmetic, dating, parsing, sorting), it goes in code that the skill calls. If it's judgment, synthesis, or interpretation, it stays in the LLM.

**Diagnostic for your existing setup**: list every skill. For each, ask — does the skill *itself* do any deterministic work that should be code? If yes, extract the determinism into a script the skill calls. The skill becomes the orchestrator.

This is sub-principle #4 in [[design-principles]] (see *Latent vs deterministic — pick one per primitive*).

### B. Markdown is code. You're the driver.

Tan's "Sprint Loop" maps the standard product-build sequence to commands:

| Step | Question | Command |
|---|---|---|
| 01 | What should we build? | `/office-hours` |
| 02 | How big could it be? | `/plan-ceo-review` |
| 03 | Make the user happy | `/plan-design-review` |
| 04 | Build it well | `/plan-eng-review` |
| 05 | Did we build it? | `/review` |
| 06 | Does it work? | `/qa` |
| 07 | Ship | `/ship` |
| 08 | Reflect | `/retro` |

*"Each command runs a different role. The output of one feeds the next."*

The point isn't to copy this exact sequence — your loops will look different — but the **shape** is reusable: every sustained workflow should decompose into ~8 named skills with explicit input → output contracts between them. The hand-off is what makes the loop legible to an agent.

## Company structure mapping (Tan's argument)

Each primitive has a one-to-one analog in a human org:

| Primitive | Org analog |
|---|---|
| **Skill** | Employee — a squishy human with a capability |
| **Resolver** | Org chart — who handles what |
| **Memory location** | Internal filing system — where the information lives |
| **CheckResolvable** | Audit & compliance — make sure the system doesn't contradict itself |
| **Trigger eval** | Performance review — does the person actually do the thing? |

This is why the AI-native company collapses the org chart: the resolver IS the org chart, and it lives in `AGENTS.md`. Middle management was a routing function — the resolver does the routing now, leaving only ICs (everyone ships) and DRIs (one person owns one outcome end-to-end). Tan and Hu add a third role: the **AI Founder** — lives at the edge of the frontier, can't delegate model strategy.

## Closed-loop company shape

From Diana Hu's section, refining the [[self-improving-loops]] framework:

| Open-loop (pre-AI) | Closed-loop (AI-native) |
|---|---|
| Information lives in human heads | Every workflow produces artifacts agents can read |
| DMs and side-channels | Linear tickets, GitHub commits |
| Unwritten meetings | Recorded sales calls |
| Memory and vibes | Customer feedback in Pylon, docs in Notion |
| Lossy human status updates | Agents read the full state |
| Agents see ~10% of company state | Agents see 100% of company state |

Result (per slide 12): **1/2 sprint time, 10x shipped output, same team, same week.**

The bet: a brain repo is the artifact substrate that makes a closed-loop company of one possible. Every session writes to a log and a sessions index. Every important decision lives in a lesson or session file. The agents read the full state on every session-start. The closed-loop is the foundation that makes the other primitives matter.

## Founders build evals (taste doesn't delegate)

Hu's most quoted line: *"Taste maps to evals. If you can't evaluate it, you can't scale it."*

The Production Eval Loop (slide 20):

1. **Capture traces** — every agent call gets logged with input, output, intermediate steps
2. **Convert failures to eval cases** — when output is wrong, write the assertion that would have caught it
3. **Replay regressions** — re-run the eval suite continuously
4. **Improve prompts and tools** — patch the skill, the resolver, or the underlying code
5. **Re-test before deploy** — never ship without the full suite green

Generic benchmarks (MMLU et al.) don't tell you if YOUR product works. The multi-dimensional grading per call:

1. Did it follow instructions?
2. Was the answer correct?
3. Did it preserve customer trust?
4. Did it hit the business goal?
5. Did it comply with domain rules?

The L1 eval discipline is `upskill eval` against per-skill `tests.json` (see [[skill-management]]). The next level is the **trace** layer: capture every skill invocation, label the failures, replay them.

## When to re-read this lesson

- Before introducing a new long-lived process (anything you'd otherwise paste into CLAUDE.md or AGENTS.md).
- When you find yourself writing the same prompt twice — that's the skillify trigger.
- When a skill triggers wrong, or two skills compete for the same trigger — that's the CheckResolvable trigger.
- When grep stops finding what you know is in your brain repo — that's the L2 retrieval trigger.
- When an agent confidently produces a plausible chart of nonsense — that's the latent-vs-deterministic violation.

## Citations

- Slide 8 (latent vs deterministic) — `../video-sources/cs153-ai-native/slides/slide_026.jpg`
- Slide 8 (sprint loop) — `slide_024.jpg`
- Slide 8 (resolver before/after) — `slide_028.jpg`
- Slide 8 (skillify checklist) — `slide_030.jpg` / `slide_032.jpg`
- Slide 11 (open-loop vs closed-loop) — `slide_040.jpg`
- Slide 12 (1/2 sprint, 10x output, IC/DRI/AI Founder) — `slide_042.jpg`
- Slide 15 (gbrain three-layer) — `slide_035.jpg` / `slide_036.jpg`
- Slide 19 (generic benchmarks won't tell you) — `slide_046.jpg`
- Slide 20 (production eval loop) — `slide_054.jpg`
- Slide 22 (Anthropic agent-deployment chart) — `slide_065.jpg`
- Slide 23 (the wedge in practice — Salient, HappyRobot, Reducto) — `slide_058.jpg`
- Full transcript: `../video-sources/cs153-ai-native/transcript.txt`
