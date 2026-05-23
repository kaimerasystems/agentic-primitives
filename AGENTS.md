# AGENTS.md — the resolver index

The lazy-load directory for agents reading this repo. Don't preload everything — read this file first, then load the specific lesson, pattern, or script when its trigger fires.

This file IS the application of the resolver pattern (see `lessons/agentic-primitives.md` §2 Resolver) to this repo itself. A 200-line table of pointers, not a 20,000-line dump.

## Foundational reads (do these once, in order)

When an agent first ingests this repo:

1. Read **`lessons/agentic-primitives.md`** — the framework. Five primitives + two cross-cutting principles.
2. Read **`lessons/self-improving-loops.md`** — the macro architecture (sensor / policy / tools / gate / learning).
3. Read **`lessons/design-principles.md`** — the north star ("expose well, don't abstract", "latent vs deterministic").
4. Read **`lessons/skill-management.md`** — skill scoping, Skillify 10-item lifecycle, CheckResolvable.
5. Skim **this file** (`AGENTS.md`) — know what to load on-demand.

After that, read other files only when triggered.

## Triggers → file map

### Framework / methodology

| Trigger | Load |
|---|---|
| "what is a skill / resolver / skillify / check-resolvable" | `lessons/agentic-primitives.md` |
| "designing a new agent workflow" | `lessons/self-improving-loops.md` |
| "building an internal ops agent / agent that authors its own tools" | `lessons/self-extending-agents.md` |
| "three types of memory (factual / behavioral / procedural)" | `lessons/self-extending-agents.md` §The three memory types |
| "should I build a UI / dashboard / abstraction" | `lessons/design-principles.md` |
| "how do I scope a skill (project vs personal)" | `lessons/skill-management.md` §Project-scoped skills |
| "promoting a one-off into a permanent skill" | `lessons/skill-management.md` §Skillify lifecycle |
| "auditing my skill fleet for overlap" | `scripts/check-resolvable.ps1` + `lessons/skill-management.md` §CheckResolvable |

### Operational

| Trigger | Load |
|---|---|
| "session management / handoff between agents" | `lessons/ai-session-management.md`, `skills/handoff/` |
| "writing an MCP server" | `lessons/mcp-building.md` |
| "scraping a website / fetching docs" | `lessons/web-scraping.md` |
| "git workflow / repo creation / PR ops" | `lessons/github-ops.md` |
| "brain-repo / vault session protocol" | `lessons/brain-repo-ops.md` |
| "PDFs / images / data extraction from documents" | `lessons/file-processing.md` |
| "Windows tooling / PowerShell quirks" | `lessons/windows-tools.md` |

### Patterns (verified production code)

| Trigger | Load |
|---|---|
| "RSS news aggregator on a static site" | `patterns/rss-aggregator-worker.md` |
| "third-party embed (X/Twitter/etc.) might not paint" | `patterns/graceful-third-party-embed.md` |
| "Cloudflare worker secret + Windows DPAPI" | `patterns/dpapi-secret-roundtrip.md` |

### Skills (executable)

| Skill | Purpose | Path |
|---|---|---|
| `handoff` | Spawn a focused side session via handoff document | `skills/handoff/` |
| `self-improving-loop` | Audit or design any workflow as a self-improving loop | `skills/self-improving-loop/` |
| `scaffold-skill` | Promote a one-off into a permanent skill (Skillify 10-item lifecycle) | `skills/scaffold-skill/` |

### Scripts (run, don't read first)

| Script | Purpose |
|---|---|
| `scripts/check-resolvable.ps1` | DRY audit on the skill + agent fleet. Run after any new skill add. |
| `scripts/run-upskill-eval.ps1` | Eval-runner wrapper that pulls ANTHROPIC_API_KEY from a local secret store, never plaintext. |

### Source talks (cite when applying framework)

| Talk | Files |
|---|---|
| Stanford CS153 — Tan + Hu (YC), "The AI Native Company" | `video-sources/cs153-ai-native/transcript.txt`, `slides/slide_0**.jpg` |

## Applying the framework to your own setup

When asked to "apply the primitives" to your own config:

1. **Map your current state** to the five primitives:
   - Skills — what do you have at `<your skills dir>/*`?
   - Resolver — is there a master index that lazy-loads? Or is everything inline in a giant CLAUDE.md / AGENTS.md?
   - Memory — L1 only? Markdown grep? Or have you outgrown grep?
   - Evals — what's measured? What's spot-checked?
   - Loops — what closes overnight without humans?

2. **Run** `scripts/check-resolvable.ps1` (point `-BrainRepo` at your knowledge vault if you have one) to surface trigger overlap, orphans, thin descriptions.

3. **Diagnose latent-vs-deterministic violations** — for each skill, where does the LLM do something that code should do?

4. **Report back to the human operator** with a punch list before applying changes. The framework wants closed loops AND human approval at the changing-the-rules layer.

## Maintenance

This index updates when:
- A new lesson lands in `lessons/`
- A new pattern proves itself in production and gets added to `patterns/`
- A new skill or script earns inclusion

When you update this index, also update `README.md` if the high-level layout changed.
