---
tags: [lesson, framework, ai-loops, company-design]
date: 2026-05-21
source: "YC Root Access — Tom Blomfield, 'How to Build a Self-Improving Company with AI' (https://youtu.be/t-G67yKAHBQ, 2026-05-19)"
---

# Self-Improving AI Loops — Framework

## Core thesis

Companies organized as Roman legions (nested hierarchies, humans as info conduits) are obsolete with AI. The unit of work isn't an org chart cell — it's a **recursive, self-improving loop**. A correctly designed loop improves overnight, without human intervention.

Bolting copilots onto an existing hierarchy is the wrong mental model. AI isn't an engine you strap to the old org; it replaces the org's coordination layer.

## The 5-layer loop

Every self-improving process has these layers. Miss one and the loop dies.

1. **Sensor** — signals from the world: emails, support tickets, code changes, cancellations, product telemetry.
2. **Policy** — what the AI can act on alone, what needs human approval, what must be logged.
3. **Tools** — deterministic APIs the AI can call: query DB, look at calendar, deploy, send email. The "skills layer."
4. **Quality gate** — evals, safety filters, human review for high-risk actions.
5. **Learning** — when something fails, root-cause it, patch the upstream layer (tools/skills/policy/index), redeploy. **Closing this step autonomously is what makes the loop self-improving.**

## The "holy shit" test (YC example)

Tom's loop at YC:

- **Sensor**: every YC employee query against the founder database.
- **Tools**: deterministic DB queries + RAG over company records.
- **Quality gate**: monitoring agent watches every query, classifies success/failure.
- **Learning**: failed query → agent asks "new tools? different DB view? update skills file? new index?" → writes code → opens PR → AI reviews → merges → deploys overnight.
- **Result**: next day, the same query succeeds.

If your "AI workflow" doesn't have step 5 closing without a human, it's a sidekick, not a self-improving loop.

## Operating principles

### 1. Burn tokens, not headcount
Directionally, token usage tells you who's exploring the frontier. Don't make it a leaderboard (gameable), but know who's "token maxing."

### 2. Middle management is done
Two roles only: ICs (builders/operators) and DRIs (directly responsible individuals — named humans, not committees). AI does the coordination middle management used to do.

### 3. Make everything legible to AI
**If it wasn't recorded, it didn't happen.** Record emails, Slack, DMs, office hours, meetings, calls. Then **diarize** — synthesize down into breadcrumbs. You can't dump 100k hours of audio into a context window.

### 4. Regenerate artifacts, don't curate them
The YC user manual was 5–10 years old. Hajj fed 2000 hours of recorded office hours into a regenerator → 150-page replacement in a weekend → self-updates monthly. Every new piece of advice is compared to the manual and incorporated or discarded.

### 5. Software is ephemeral, context is valuable
Store data preciously (markdown forever). Treat dashboards/internal tools as disposable — Codex one-shots most of them. When models improve, throw the software away and regenerate from the original intent. The asset is the comprehension layer, not the UI.

### 6. Humans live at the edges
Where intelligence meets reality: high-stakes/high-emotion (co-founder breakups), novel situations, ethical judgment, sales conversations. Not in the middle as message routers.

## Diagnostic — auditing an existing workflow

For any business process, ask in order:

1. **Sensor**: what signals tell us this is happening? Are they captured machine-readably?
2. **Tools**: is there a deterministic API, or only humans clicking UIs?
3. **Policy**: which steps can run unattended? Which require approval? Are the rules written down anywhere?
4. **Quality gate**: how do we know the output was correct? Eval, or human spot-check?
5. **Learning**: when this process fails, does anything change automatically — or does a human file a ticket?

If #5 is "human files a ticket," it's not self-improving. It's a sidekick.

## Design — building a new loop

For a workflow you want to make self-improving:

1. List every input signal. Each must become a recorded artifact.
2. List every action. Build/wrap each as a deterministic tool.
3. Write the policy explicitly: who acts, what needs approval, what gets logged.
4. Define the quality gate: success criteria + eval.
5. Design the learning step: on gate-fail, what gets patched, where, and by what mechanism (PR-merge-deploy, skills-file edit, index rebuild)?

If you can't answer #5 cleanly, the loop isn't done.

## Founder question

> "If you were building your company today, would you start it in this shape?"

Candidate first loops for a small team or solo operator:
- **Brain-repo curation** — sensor: session logs → gate: health-check script → learning: schema/briefing auto-patches.
- **MCP server quality** — sensor: tool failures across MCPs → learning: tool/spec updates auto-PR'd.
- **Customer signal ingestion** — sensor: emails/calls/meeting recordings → triage agent → DRI assignment.
- **Infrastructure drift detection** — sensor: config diffs → gate: policy lint → learning: skills file updates.

## Skill

See [`../skills/self-improving-loop/SKILL.md`](../skills/self-improving-loop/SKILL.md) for the invokable version of this framework (audit / design modes + output template).
