---
name: scaffold-skill
description: |
  Scaffold a new Claude Code skill following Tan's 10-item Skillify lifecycle. Use this skill when the user says "skillify this", "scaffold a skill for X", "promote this to a skill", "I just did X manually and don't want to do it again", or notices they've done the same multi-step process twice and want to make it permanent. Also fires when the agent itself recognizes it's repeating a multi-step task in-session and proposes capturing it. Produces a complete skill directory: SKILL.md with frontmatter + triggers + steps, tests.json with 2-3 eval cases, an optional deterministic helper script stub, and a post-creation checklist for the items that need human review (resolver entry, smoke test, brain-filing rules). Does NOT register the trigger globally — that step is surfaced for the human to approve.
---

# /scaffold-skill

Promote a one-off into a permanent, tested, registered skill. The production shape of Tan's Skillify primitive ([[agentic-primitives]] §3) and Garg's "coding sub-agent that builds tools" ([[self-extending-agents]] component 4) — adapted to Claude Code's skill system.

## When to use

- **Human-triggered**: user says "skillify this" / "scaffold a skill for X" / "promote this to a skill" / "make this permanent"
- **Agent-triggered**: in the current session, you notice you've performed the same multi-step process twice (e.g. fetched a YouTube transcript twice, sanitized a repo twice, audited the same kind of artifact twice). Surface the candidate: *"I just did this twice — want me to scaffold a skill so this is one command next time?"*
- **Failure-triggered**: a skill misfired and the right move was a different multi-step recipe — scaffold the recipe as a new skill, tighten the misfiring trigger ([[skill-management#skillify-from-failure-pattern]]).

## When NOT to use

- The work was a true one-off (data exploration, debugging a specific bug, a one-time migration). Don't make a skill out of "investigate why the deploy failed today."
- The work fits an existing skill — load that skill and use it instead. Run [`../../scripts/check-resolvable.ps1`](../../scripts/check-resolvable.ps1) afterward to confirm no overlap.
- The work needs more than markdown + a deterministic helper script — if it needs a daemon, a queue, a cron, a long-running service, that's not a skill, that's infrastructure.

## What this skill produces

A complete skill directory at `~/.claude/skills/<name>/` (personal) or `<project>/.claude/skills/<name>/` (project-scoped) with:

```
<name>/
├── SKILL.md          ← contract: name, description, triggers, steps, output template
├── tests.json        ← 2-3 eval cases with `expected.contains` assertions
└── scripts/          ← optional, only if the skill has deterministic work
    └── <helper>.ps1  ← stub with .SYNOPSIS + param block + TODO
```

Plus a printed **post-creation checklist** for the human review items (steps 6, 7, 9, 10 of the 10-item lifecycle).

## Inputs to collect

Before scaffolding, gather these. If the user said "skillify this" without details, ask:

1. **Skill name** (kebab-case, ≤30 chars). E.g. `import-youtube-lesson`, `audit-agent-fleet`, `rotate-cloudflare-secret`.
2. **One-sentence purpose**. What the skill does. Goes in `description:` frontmatter.
3. **Trigger phrases** (3-5). What the user typically says when they want this. E.g. "import this video as a lesson", "pull the transcript and synthesize", "fetch this YouTube and lesson it".
4. **Scope**: project (cwd-bound) or personal (cross-project)? Default to personal unless the work is meaningless outside a specific repo. See [[skill-management#when-to-put-a-skill-at-project-scope-vs-personal]].
5. **Steps** (numbered). The 4-8 named steps the skill performs. If the user is invoking this from a just-completed manual one-off, re-read the conversation and extract the steps.
6. **Deterministic work?** Y/N. If Y, what should be in the helper script (parsing, fetching, sorting, file ops, etc.). If N, the skill is pure orchestration.
7. **Output shape**. What the skill produces (a file, a report, a PR, a list of findings). Include a markdown template if the output is structured.

If any of 1-7 is missing and the user is impatient, default sensibly and surface the assumption in the post-creation checklist.

## Steps the skill performs

1. **Confirm name + scope.** If a skill with this name already exists at either scope, abort and surface the conflict. The human picks rename or replace.

2. **Write SKILL.md.** Frontmatter (`name`, `description` with triggers embedded — Claude Code uses description for matching), body with sections in this order:
   - `# /<name>` heading
   - "When to use" + "When NOT to use"
   - "Arguments" (if any)
   - "What this skill produces"
   - "Steps the skill performs" (numbered)
   - "Output template" (markdown code fence, if structured output)
   - "After running" (post-action steps for human)
   - "Related" (cross-links to lessons / other skills)
   - The description must be long enough to drive resolver triggering (≥100 chars). Pack the trigger phrases into it as comma-delimited examples.

3. **Write tests.json.** 2-3 cases. Each case:
   - `input`: a natural-language prompt that should trigger the skill
   - `expected.contains`: list of specific structural strings the skill's output must include (e.g. frontmatter fields, section headers, file-path patterns, marker syntax). NOT vague phrases.
   - Vary the cases: one "happy path", one with a less obvious trigger phrasing, one with edge-case inputs (missing arg, ambiguous scope, etc.).

4. **Write deterministic helper(s) if needed.** Per [[design-principles#4-latent-vs-deterministic-pick-one-per-primitive]] — extract anything mechanical (date math, parsing, sorting, file ops, vendor API calls, regex transforms) into a script the skill calls. Don't make the LLM compute dates. Stub at `<name>/scripts/<helper>.ps1` with `.SYNOPSIS`, param block, and a clear `# TODO:` for the implementation.

5. **Run CheckResolvable.** Call [`../../scripts/check-resolvable.ps1`](../../scripts/check-resolvable.ps1) to verify the new skill doesn't overlap with existing triggers. If `WARN` or `ERROR` findings reference the new skill, surface them — tighten the trigger or rename.

6. **Print the post-creation checklist.** Items 6, 7, 9, 10 of the 10-item lifecycle that this skill can't automate:
   - [ ] **Resolver entry** — add a one-liner to global CLAUDE.md or project AGENTS.md if the trigger phrases are non-obvious
   - [ ] **Resolver eval** — manually invoke a fresh Claude Code session with one of the test prompts; confirm the skill fires (not a different one)
   - [ ] **E2E smoke test** — invoke the skill in a real session end-to-end; verify output matches the template
   - [ ] **Brain filing rules** — decide where outputs of this skill get stored (e.g. `Memory/_video-imports/`, `Sessions/_handoffs/`, a project subdir)
   - [ ] **`upskill eval`** — once the skill is invoked a couple times, run [`../../scripts/run-upskill-eval.ps1`](../../scripts/run-upskill-eval.ps1) `-SkillPath ~/.claude/skills/<name> -Models haiku` for variance testing

## Output template (the printout after the skill runs)

```markdown
## Skill scaffolded: `<name>`

**Location**: `~/.claude/skills/<name>/` (or project path)
**Files created**:
- `SKILL.md` (N lines)
- `tests.json` (N cases)
- `scripts/<helper>.ps1` (if applicable, stub — needs implementation)

**CheckResolvable result**: <Clean / N findings>
<findings detail if any>

**Post-creation checklist** (human action required):
- [ ] Resolver entry in CLAUDE.md / AGENTS.md if trigger phrases are non-obvious
- [ ] Resolver eval — fresh CC session, invoke with: "<one of the test prompts>"
- [ ] E2E smoke test — run the skill end-to-end, verify output template
- [ ] Brain filing rules — outputs land in: <suggested path>
- [ ] After 2-3 invocations, run upskill eval for variance

**Next session check**: in a fresh CC session, type the trigger phrase. If the skill doesn't fire, the description needs more specific trigger keywords or the resolver entry is missing.
```

## Anti-patterns this skill prevents

- **Half-skill ship**: the skill stops you from declaring "done" before items 1, 2, 5, 8 are complete. The checklist surfaces 6, 7, 9, 10 so they don't get forgotten.
- **Vague triggers**: tests.json forces you to write specific structural assertions. Vague triggers produce skills that compete with each other for the wrong work.
- **LLM doing code work**: step 4 forces extraction of deterministic work into scripts. Catches latent-vs-deterministic violations at creation time.
- **Trigger collisions**: step 5 (CheckResolvable) catches overlapping triggers before the new skill goes live.

## How this implements the Garg pattern

[[self-extending-agents]] component 4: "a coding sub-agent (also a CLI), which can edit the agent code itself. Whenever we ask it to do a task it cannot do yet, it is simply able to just code that tool into existence." This skill is the Claude Code analog: when the main agent hits a task it would benefit from having a permanent recipe for, it invokes /scaffold-skill to author the recipe. The result lives in the skill dir and is available to every future session.

The difference: Garg's setup edits and authors arbitrary CLIs the agent then calls. Claude Code's skill system is more constrained (markdown + optional scripts + tests.json) but more legible to humans and other agents. Trade-off accepted in [[design-principles#1-markdown-is-the-dashboard]].

## Related

- [[skill-management]] — Skillify 10-item lifecycle, CheckResolvable, project-vs-personal scope
- [[agentic-primitives]] — the Skill primitive, the Resolver primitive
- [[self-extending-agents]] — the Garg pattern this implements
- [[self-improving-loops]] — Layer 5 (Learning) — scaffold-skill IS the file-edit that closes Layer 5 in Claude Code

## See also

- [`../handoff/SKILL.md`](../handoff/SKILL.md) — example of a well-structured skill (with tests.json) you can use as a template
- [`../self-improving-loop/SKILL.md`](../self-improving-loop/SKILL.md) — another well-structured skill example
- [`../../scripts/check-resolvable.ps1`](../../scripts/check-resolvable.ps1) — the audit script step 5 calls
