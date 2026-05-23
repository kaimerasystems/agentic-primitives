---
tags: [lesson, framework, design-principles, architecture]
date: 2026-05-21
source: "Synthesized from Ben Burtenshaw (HF) 'Your Coding Agent Should Do AI Systems Engineering' (https://youtu.be/JomVvNDjGb8) + working patterns"
---

# Brain-Repo Design Principles

The north star for brain-repo + agent + skill + automation decisions. Read this before building anything that *looks* like infrastructure. Re-read it when you're tempted to wrap a thing in a UI.

## The single principle

> **Expose well. Don't abstract.**

Everything else falls out of this.

## Why

You and N AI satellites (Claude Code, Codex, other agent stacks) read and write the same brain. A human reads it on weekends; an agent reads it at 2am; a scheduled task reads it daily. None of them can read a custom UI. All of them can read markdown, JSON, and plain text.

The instinct of an engineer (LLM or human) is to wrap things — build a dashboard, add an API layer, hide the storage behind an abstraction. That instinct is wrong for this brain. **Every layer of abstraction is a wall some reader can't see through.** Bad outcome: agents stop reading the canonical state and start hallucinating from cached summaries.

The Hugging Face team makes the same argument for AI tooling generally: agents work best with open primitives (parquet for Trackio, plain repos for kernels). Abstracted APIs are a ceiling.

## The five sub-principles

### 1. Markdown is the dashboard

If you can read it with `cat` and edit it with `Edit`, agents can use it too. The instant you wrap state in a SQLite DB or a SaaS dashboard, you've forked the consumer set: humans use the UI, agents fight to find the underlying data.

**Patterns that follow this**:
- `_briefing.md` + AUTO-* marker blocks (regenerator writes, humans read, agents both)
- A `_handoffs/` directory of plain markdown (cross-satellite consumable)
- Operator reports like `_health-latest.md`, `_agent-audit-latest.md`, `_thread-ages.md` (frontmatter + body, scriptable + readable)
- `_log.md` append-only with `[YYYY-MM-DD] [satellite] VERB - detail` grammar

**Things that don't follow this and should be killed if proposed**:
- A "vault dashboard" web UI rendering briefing state (the briefing IS the dashboard)
- A SQLite catalog of session files (the file tree IS the catalog)
- A "handoff manager" CRUD app (the `_handoffs/` dir IS the manager)

### 2. Open primitives over closed APIs

When a tool exposes its data layer (parquet, JSON, markdown, git history), agents can use the raw layer to do things the tool's UI never imagined (Gantt charts, custom rollups, weird filters). When a tool only exposes a UI or a curated API, you're capped at what the vendor built.

**Apply this when picking tools**:
- Trackio (parquet-backed) > opaque SaaS analytics — agents can dig into parquet
- Plain Postgres event log > a hosted event-bus SaaS — agents can run SQL directly
- File-system MCP > a wrapped "secure-files" abstraction — file paths are universal
- Git repos > a hosted "skill marketplace" — agents clone, read, contribute via PRs

**Anti-pattern check**: if your shiny new tool requires its own UI to be useful, an LLM agent can't drive it. Ceiling.

### 3. Sensor + write-back via files, not events

The self-improving-loops framework's layer 5 (Learning) wants the loop to close without humans. The temptation: build an event bus, processors, hooks-of-hooks. The simpler shape: **a file changes → another script reads the file → writes a different file**.

A working brain-repo loop:
- `_log.md` is the sensor (appended by agents and a commit hook)
- A regenerator script is the processor (reads log, writes briefing AUTO-* blocks)
- `_health-latest.md` is the sensor for repo rot
- A `SessionStart` hook is the processor (reads health, emits warnings)

A bigger system MIGHT eventually have a real event bus. But for brain-repo curation, files are sufficient and don't require Postgres/Docker/processors. Use the simplest substrate that works.

### 4. Latent vs deterministic — pick one per primitive

From [[agentic-primitives]] (Stanford CS153, Tan).

Every skill, agent, or workflow does some mix of LLM judgement and mechanical computation. The failure mode that breaks every agentic system is asking the LLM to do something deterministic, OR asking code to do something requiring synthesis.

| **Latent** — LLM territory | **Deterministic** — code territory |
|---|---|
| Reading and interpreting | SQL queries |
| Synthesis across documents | Compiled code |
| Pattern recognition | Arithmetic, timestamps, math |
| Calls of judgment | Combinatorial optimization |
| Holding contradictions in mind | Same input → same output |

Tan's diagnostic: *"An LLM can seat 8 people at a dinner. Ask it to seat 800 and it hallucinates a chart that looks plausible and is completely wrong."*

**Practical rule**: a skill is the orchestrator. When the work inside a skill is deterministic (dates, sorting, parsing, format conversion, math, web requests, file ops), the skill calls a script. The script is owned, tested, and re-used across skills. The LLM never re-implements what code can already do.

**Examples that follow this**:
- A regenerator script (deterministic — concatenation, frontmatter parsing, marker-block updates) called by a vault-curator agent (latent — picks what's important, writes prose).
- `Get-Secret.ps1` / `Set-Secret.ps1` (deterministic — DPAPI ops) called by a secret-handler agent (latent — decides which secret, where to wire it).
- News-feed worker — `rss.ts` + `news.ts` are deterministic (parse, dedupe, classify by keyword). The LLM does not parse XML in this pipeline.

**Anti-pattern check**: any prompt that says "now compute the date 3 days ago" or "sort these by timestamp" is a latent-vs-deterministic violation. Extract to code.

### 5. Side-by-side, not stacked

Multiple agents/processes/scripts should read from and write to the SAME files, side by side. Don't stack: don't make agent B read agent A's output through an API agent A exposes. They both read the file. They both write the file (different sections, ideally marker-delimited).

**The AUTO-* pattern verifies this**: AUTO-REGEN, AUTO-CLOSER, AUTO-STALE, AUTO-HANDOFFS blocks can all live in `_briefing.md`. Different code paths in the regenerator manage different blocks. Humans edit the prose between them. All four "writers" coexist because the markers carve out their territory clearly.

## The kill questions (apply before building any new brain-repo thing)

1. **Can a human `cat` this and understand it?** If no — wrong shape.
2. **Can an agent `Read` this and reason about it without prompting?** If no — wrong shape.
3. **Does it need its own UI to be useful?** If yes — wrong shape, find the file underneath.
4. **Does it require a process to be running for the data to be accessible?** If yes — wrong shape, persist to disk.
5. **Is the data layer compressed, encoded, or otherwise opaque?** If yes — flatten or convert at write time.

If you pass all five, build it. If you fail any, simplify.

## What this rules OUT (be honest about it)

- Real-time live-updating dashboards (the regenerator-on-SessionEnd cadence is fine; daily-scheduled is fine; live-streaming is over-engineering)
- Per-agent query languages or DSLs (markdown + grep + Read is enough)
- Authentication layers between agents (they're all you — use OS-level secret store for secrets, full read on everything else)
- Pretty visualizations of brain state (the data IS the visualization; Obsidian can render markdown if you want eye candy)
- Conventional CRUD apps for any brain-repo data (the file IS the CRUD)

## What this rules IN

- Plain markdown for everything that's not secrets
- JSON or YAML frontmatter when structure matters
- Marker-delimited AUTO-* blocks for auto-managed sections
- Sidecar files (`.md`) for tracked state agents need to query
- Scheduled tasks that write reports to disk (consumed by SessionStart hook)
- Skills that read files directly (no API wrappers)
- Agents that delegate to other agents (same file substrate)

## Where this principle is already at work

- **Self-improving-loops framework** ([[self-improving-loops]]) — the "Tools" layer of any loop should always include file-based primitives
- **AI session management** ([[ai-session-management]]) — handoffs are markdown, not events
- **Skill management** ([[skill-management]]) — skills are files in directories, period
- **Agent fleet** — agents are markdown with frontmatter, lessons are markdown files

This principle is not a new lesson — it's the rationalization of what a working agentic system is already doing right. Document it so the next AI satellite doesn't accidentally propose a "Vault Studio" web app.

## Citations

- Ben Burtenshaw, HF — "Your Coding Agent Should Do AI Systems Engineering" (https://youtu.be/JomVvNDjGb8, 2026-05-21): "Even though abstracted APIs are really useful, if we have a layer that we can't necessarily get behind, that that is a ceiling. So, we don't always need to extract. It's more about exposing well."
- Tom Blomfield, YC — self-improving-loops framework (https://youtu.be/t-G67yKAHBQ): "Software is ephemeral, context is valuable." Same principle from a different angle: the valuable layer is the underlying data + skills, not the UI on top.
