---
tags: [lesson, framework, agents, memory, self-extending, skillify, yc]
date: 2026-05-23
source: "YC Root Access — Ayush Garg (AnswerThis), 'How to Build an Internal AI Agent That Evolves Itself' (https://youtu.be/DGD9b8K42lk, 2026-05-19, 5:34)"
related: [[self-improving-loops]], [[agentic-primitives]], [[skill-management]], [[design-principles]]
---

# Self-Extending Internal Agents — Architecture + Three Memory Types

The implementation companion to [[self-improving-loops]] (Blomfield, WHY loops self-correct) and [[agentic-primitives]] (Tan/Hu, WHAT the primitives look like). Garg shows HOW a 2-person company runs it end-to-end and ships a copyable 5-component recipe.

**The headline**: AnswerThis ($2M ARR, two founders, 200k+ researchers on platform) has an internal ops agent that started as a skeleton and has now authored **45+ CLIs for itself** because every time it hits a task it can't do, it calls a coding sub-agent to write the tool, and that tool persists into every future session.

This is the production shape of Tan's *Skillify* primitive — except it's the **agent itself** triggering the skillification, not the human.

## The 5-component recipe (copyable as a screenshot)

1. **Harness** — Claude Code CLI wrapped in Python, with a task queue. New messages from Slack, email, and other channels flow into the queue; the agent picks them up and works through them iteratively. (Garg: "Claude Code works exceptionally well because it already knows how to inspect files, run commands, and use CLIs.")
2. **Factual memory** — read-only copy of the database AND the codebase, refreshed via a cron job on every release. When a customer-support query comes in, the agent can grep the actual code to determine subscription logic, app layout, etc.
3. **Tool set (CLIs)** — every SaaS the startup uses (Intercom, Fathom, Stripe, …) is exposed to the main agent as a CLI. Not an SDK, not an API wrapper — a CLI the LLM can shell out to.
4. **Coding sub-agent — also a CLI** — a second agent that can edit the main agent's own code. Whenever the main agent is asked to do something it can't do yet, it invokes this sub-agent to author the missing tool.
5. **Behavioral memory** — an `instructions.md` file loaded on every agent turn, **which the agent itself can edit**. Feedback delivered in Slack becomes file edits become permanent behavior changes.

## The three memory types (the broader lesson)

This is Garg's most quotable framing. Every internal agent needs all three:

| Type | What it is | Where it lives | Who writes it |
|---|---|---|---|
| **Factual** | "How things work operationally" — codebase, DB schema, business state | Read-only mirror, cron-refreshed | Your engineers (via normal product work) |
| **Behavioral** | "How I want the agent to behave" — personality, instructions, feedback | `instructions.md` loaded each turn | The agent itself, on feedback |
| **Procedural** | "Tasks I do regularly" — operational skills | CLIs in the agent's tool dir | The coding sub-agent, on demand |

The pattern that breaks: skipping any one of these. An agent with only factual memory can answer questions but can't act. An agent with only procedural memory does the same thing forever with no improvement. An agent with only behavioral memory has good intentions but no leverage.

## How this maps to Tan's three-layer memory ([[agentic-primitives]])

Tan and Garg use the same word ("memory") for different axes. They're orthogonal, not competing:

| | Tan's axis: WHERE knowledge is stored | Garg's axis: WHAT KIND of knowledge |
|---|---|---|
| L1 / Factual | Markdown brain repo | Codebase + DB |
| L2 / Behavioral | Retrieval index (pgvector + BM25 + RRF) | `instructions.md` |
| L3 / Procedural | MCP server with typed tools | Auto-authored CLIs |

A complete agentic system has both axes. Tan tells you the layering of where data sits; Garg tells you the categories of data that need to sit somewhere.

## The Slack-feedback loop (the moment it "evolves")

This is the talk's "holy shit" moment. Verbatim from Garg:

> "When we had just rolled out this agent to start doing customer support, my co-founder Ryan, who's non-technical, noticed a class of support mistakes. Instead of opening the code base or telling me or filing a ticket, he just messaged the agent in Slack and told it what was wrong. The agent updated its own instruction set and tool linking and then that entire class of mistakes stopped happening again."

Anatomy of this loop:
1. **Sensor**: human notices a mistake (the only human-in-the-loop step)
2. **Channel**: feedback delivered through the lowest-friction medium possible (Slack DM, not a ticket / PR / commit)
3. **Policy**: agent has standing permission to edit its own `instructions.md`
4. **Tool**: the agent's own `Edit` capability against the instruction file
5. **Quality gate**: implicit — the human would notice next time if the fix was bad
6. **Learning**: encoded in the file diff, persists forever

This is Layer 5 of [[self-improving-loops]] closed in production. The closing mechanism is a single file edit.

## Build-it-yourself checklist

Garg's literal closer: *"If you want to copy this entire agent, just take a picture of this and give it to your Claude Code."* The picture in question:

```
[ ] 1. Wrap Claude Code in a Python harness fed by a task queue
[ ] 2. Give the agent read-only access to your codebase (and DB if you have one)
[ ] 3. Wrap your SaaS tools as CLIs the agent can shell out to
[ ] 4. Give the agent a coding-agent-as-CLI that can edit the agent's own tool dir
[ ] 5. Load an instructions.md file on every turn that the agent can self-edit
[ ] 6. Pipe Slack/email/etc into the task queue (SSH, webhooks, whatever's easiest)
```

## When to re-read this lesson

- Before declaring a new agent "done" — score it on the three-memory matrix.
- When tempted to build a static skill list — ask whether the agent could be authoring its own skills instead.
- When something is wrong with an agent's behavior — instead of opening config, try the Slack-feedback path first (file an issue / dictate a correction / let the agent fix its own instructions).
- When budgeting time on internal tooling — Garg ran a $2M ARR business with 2 people because the agent extended itself. Time spent on the meta (the self-extension mechanism) compounds.

## Citations

- Talk: https://youtu.be/DGD9b8K42lk (YC Root Access, 2026-05-19, 5:34)
- Speaker: Ayush Garg, founder of AnswerThis (YC F25)
- Description: "AnswerThis builds AI agents for evidence-based scientific workflows and has scaled past $2 million in ARR with just two full-time employees — largely because they built an internal AI ops agent that processes over 100 emails a day, closes support tickets, and updates their CRM automatically."
