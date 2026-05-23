---
tags: [lesson, skills, claude-code, evaluation, project-scoped]
date: 2026-05-21
source: "Ben Burtenshaw / Hugging Face — 'Your Coding Agent Should Do AI Systems Engineering' (https://youtu.be/JomVvNDjGb8, 2026-05-21)"
---

# Skill Management — Scoping + Evaluation

Two patterns for managing Claude Code skills better:

1. **Project-scoped skills** — keep them in the repo they apply to, not in `~/.claude/skills/`. Reduces session context bloat and makes the maintainer obvious.
2. **upskill eval** — measure whether a skill actually triggers correctly and adds value, vs being dead weight.

## Project-scoped skills

### Discovery (verified against docs.claude.com 2026-05-21)

Claude Code discovers skills at four scopes:

| Location | Path | When loaded |
|---|---|---|
| Enterprise | Managed settings | Always for org |
| Personal | `~/.claude/skills/<name>/SKILL.md` | Every session |
| **Project** | `<repo>/.claude/skills/<name>/SKILL.md` | When cwd is in repo |
| Plugin | `<plugin>/skills/<name>/SKILL.md` | When plugin enabled |

Project skills are discovered from `.claude/skills/` in the cwd AND every parent up to the repo root. Monorepos can nest skills per package.

### When to put a skill at project scope vs personal

- **Project**: the skill is meaningful only inside this codebase (debugging primitives, scaffolding for project-specific patterns, project-specific workflows). Example: `<my-app>/.claude/skills/event-trace/` debugs a project's event store.
- **Personal**: the skill is cross-project (workflow tools like `/handoff`, `/self-improving-loop`, web-scraping helpers, the agent fleet).
- **Plugin**: the skill ships as part of a plugin you'd publish to others.

Default to project scope when in doubt. Less context pollution per session, clearer ownership.

## upskill evaluation

### What it does

`upskill` (HF, OSS, `uv pip install upskill`) generates and evaluates Claude Code skills. The `eval` subcommand:
- Loads `SKILL.md` and an optional `tests.json` from the skill directory
- Runs each test case with and without the skill loaded (baseline comparison)
- Scores via `expected.contains` string match
- Compares across multiple models (Haiku / Sonnet / Opus, OpenAI, local Ollama)

### Test schema

Each test in `tests.json` is:
```json
{
  "input": "<prompt to give the agent>",
  "expected": { "contains": ["<must-have substring>", "..."] },
  "context": { "files": { "path": "content" } }  // optional
}
```

`expected.contains` is a list of strings the output must contain. Low-bar assertion but useful for testing trigger + structure.

### Wired through a local secret store

upskill bills against your Anthropic API account (NOT the Claude Code subscription). To run without leaking the API key:

1. Add the key to your secret store once (Windows DPAPI shown; substitute your platform's equivalent):
   ```powershell
   & "$env:USERPROFILE\.claude\secrets\Set-Secret.ps1" -Name ANTHROPIC_API_KEY
   ```
2. Run eval via the wrapper:
   ```powershell
   & "<repo>/scripts/run-upskill-eval.ps1" `
     -SkillPath ~\.claude\skills\handoff `
     -Models haiku
   ```

The wrapper injects the key as an env var only inside the upskill child process. Never plaintext in args, never persisted to env. See [`../patterns/dpapi-secret-roundtrip.md`](../patterns/dpapi-secret-roundtrip.md) for the secret-store pattern.

### What costs

Each eval run is ~5-30k tokens against the eval model. Haiku is the cheap default. Compare to Sonnet only when a skill's behavior is complex enough that Haiku's reasoning fails.

### When to eval

- **After authoring a new skill**: run once with Haiku + 3 runs for variance. Verify the WITH-skill output passes and the WITHOUT-skill baseline fails (otherwise the skill is adding nothing).
- **Before disabling/removing a skill**: if eval shows it's not improving baseline, kill it.
- **When choosing model per skill**: compare Haiku vs Sonnet for skills you invoke often. If Haiku passes, save the money.

## Skillify lifecycle

From [[agentic-primitives]] (Stanford CS153, Tan).

**Skillify** is the act of promoting a successful one-off into a permanent, tested capability. The trigger is: *you just did the thing manually, the output was good, you don't want to do it that way again.*

The 10-item checklist for a complete skillification:

```
[ ]  1. SKILL.md            — the contract (name, triggers, rules, params, steps)
[ ]  2. Deterministic code  — scripts/*.ps1 / *.mjs (no LLM for what code can do)
[ ]  3. Unit tests          — for the deterministic code
[ ]  4. Integration tests   — live endpoints, real I/O
[ ]  5. LLM evals           — quality + correctness (upskill eval / tests.json)
[ ]  6. Resolver trigger    — entry in AGENTS.md or equivalent index
[ ]  7. Resolver eval       — verify the trigger actually routes to this skill
[ ]  8. Check resolvable    — DRY audit (no two skills overlap)
[ ]  9. E2E smoke test      — invoke from a clean session, confirm it works
[ ] 10. Brain filing rules  — where outputs of this skill get stored in the brain repo
```

Tan's framing: *"Every failure becomes a skill. Every skill has tests. The bug becomes structurally impossible to repeat."*

**Half a skill is worse than none.** If items 5-9 are skipped, the skill hallucinates capability the agent doesn't actually have, the trigger fires for the wrong work, and CheckResolvable can't detect the overlap. Either complete the lifecycle or don't promote it.

### Skillify-from-failure pattern

The highest-leverage path: when something fails in a session — wrong tool fired, output was garbage, a step was missed — treat the failure as a candidate for skillification.

1. **Manually fix the failure** in the current session.
2. **Diagnose**: was the failure because there was no skill, or because the wrong skill fired?
   - No skill → write one.
   - Wrong skill → tighten the trigger on the right skill, run CheckResolvable.
3. **Run the 10-item checklist** before declaring the failure resolved.

This is the agentic-system parallel to layer 5 (*Learning*) of [[self-improving-loops#The 5-layer loop]] — promoting a failure into a permanent fix is exactly what closes the loop.

### Common skillification candidates

Patterns that often emerge as pre-skillify (one-off worked, no permanent skill yet):

- **News-aggregator worker pattern** — RSS pull / classify / KV cache / serve. Candidate for a `/build-rss-feed` skill that scaffolds a new feed-aggregator worker for any future site. See [`../patterns/rss-aggregator-worker.md`](../patterns/rss-aggregator-worker.md).
- **Secret rotation through a local secret store** — generate, encrypt, push to worker secret, confirm round-trip. Candidate for `/rotate-cloudflare-secret`. See [`../patterns/dpapi-secret-roundtrip.md`](../patterns/dpapi-secret-roundtrip.md).
- **YouTube lesson import** — fetch metadata, pull transcript, extract scene-change frames, synthesize lesson.

A candidate is not a commitment. Skillify when the manual cost of repetition exceeds the cost of the 10-item lifecycle.

## CheckResolvable — the DRY audit

When the skill fleet grows past ~10, trigger overlap kills routing. CheckResolvable is the periodic audit that catches:

- Two skills bound to overlapping triggers (e.g. both `firecrawl-scrape` and `firecrawl-build-scrape` claim "scrape this page").
- A documented trigger that doesn't route to anything.
- Skills referenced by no resolver entry (orphans).
- Skills duplicating another's intent under a different name.

The audit script lives at [`../scripts/check-resolvable.ps1`](../scripts/check-resolvable.ps1) — run it after any skill add/edit, and during periodic vault-health passes.

## Anti-patterns

- **Putting cross-project skills at project scope** — defeats the point. `/handoff` is global; don't copy it into every repo.
- **Skipping the secret-store wrapper and pasting `ANTHROPIC_API_KEY` into env vars** — defeats the secret-store discipline. Use the eval wrapper.
- **Evaluating with `--no-baseline`** — you lose the with-vs-without comparison, which is the whole point.
- **Writing tests with vague `contains` assertions** — "should mention handoff" matches false positives. Use specific structural strings (frontmatter fields, section headers, marker syntax).

## Related

- [`../skills/handoff/SKILL.md`](../skills/handoff/SKILL.md) — example of a well-structured skill with tests
- [[self-improving-loops]] — framework-level thinking about which skills are worth measuring
- Hugging Face upskill repo: https://github.com/huggingface/upskill
- Ben Burtenshaw's talk: https://youtu.be/JomVvNDjGb8
