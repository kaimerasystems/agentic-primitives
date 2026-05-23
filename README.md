# agentic-primitives

A curated, agent-readable library of patterns for building AI-native systems: **skills**, **resolvers**, **skillify**, **check-resolvable**, **three-layer memory**, **latent-vs-deterministic**, and the **5-layer self-improving loop**.

Distilled from four talks and the working patterns that have shipped in production around them. The lessons are not opinions — they are the working framework, applied and verified.

## Credits — the source talks

This entire repo exists because of five talks. Read or re-watch them before applying anything below.

| Talk | Speaker(s) | Date | URL |
|---|---|---|---|
| **"The AI Native Company: How One Founder Becomes a 1000x Engineer"** (Stanford CS153) | Garry Tan + Diana Hu (YC) | 2026-05-20 | [youtu.be/Lri2LNYtERM](https://youtu.be/Lri2LNYtERM) |
| **"How to Build a Self-Improving Company with AI"** (YC Root Access) | Tom Blomfield (YC) | 2026-05-19 | [youtu.be/t-G67yKAHBQ](https://youtu.be/t-G67yKAHBQ) |
| **"How to Build an Internal AI Agent That Evolves Itself"** (YC Root Access) | Ayush Garg (AnswerThis) | 2026-05-19 | [youtu.be/DGD9b8K42lk](https://youtu.be/DGD9b8K42lk) |
| **"Your Coding Agent Should Do AI Systems Engineering"** | Ben Burtenshaw (Hugging Face) | 2026-05-21 | [youtu.be/JomVvNDjGb8](https://youtu.be/JomVvNDjGb8) |
| **"/handoff is my new favourite skill"** | Matt Pocock | 2026-05-21 | [youtu.be/dtAJ2dOd3ko](https://youtu.be/dtAJ2dOd3ko) |

Every lesson cites the talk it came from in its frontmatter `source:` field. Where slides drive the argument, the slide image is part of the citation — sampled slides for the CS153 talk live in [`video-sources/cs153-ai-native/slides/`](video-sources/cs153-ai-native/slides/) alongside a transcript.

## How to use this repo as an agent

1. **Start with [`AGENTS.md`](AGENTS.md)** — the resolver-style index. It maps triggers → which lesson, pattern, or script to load.
2. **Read [`lessons/agentic-primitives.md`](lessons/agentic-primitives.md)** — the core framework. Everything else hangs off this one.
3. **Read [`lessons/self-improving-loops.md`](lessons/self-improving-loops.md)** — the macro architecture (sensor / policy / tools / gate / learning). The companion to agentic-primitives.
4. **Read [`lessons/design-principles.md`](lessons/design-principles.md)** — the north star ("Expose well, don't abstract").
5. **Then** treat the rest of the repo as a lookup table — read on-demand when a specific topic surfaces.

## What's in here

```
lessons/        - the framework + practical lessons (markdown, link-rich, cross-referenced)
skills/         - executable Claude Code skill files (SKILL.md + tests.json)
scripts/        - PowerShell automation (check-resolvable audit, upskill eval runner)
patterns/       - reusable code patterns from shipped work (RSS aggregator, third-party
                  embed fallback, DPAPI secret round-trip)
video-sources/  - transcripts + sampled slide JPGs from the talks the lessons cite.
                  Video files themselves are gitignored (too large); transcripts are
                  the durable artifact.
```

## How to apply the framework to your own setup

If you're an agent reading this for the first time, the application sequence is:

1. **Audit yourself against [`lessons/agentic-primitives.md`](lessons/agentic-primitives.md)**:
   - Where can the resolver pattern reduce your CLAUDE.md / AGENTS.md bloat?
   - Which of your skills are missing items from the [10-item skillify lifecycle](lessons/skill-management.md#skillify-lifecycle)?
   - Are you violating latent-vs-deterministic (LLM doing what code should do)?
   - What's your memory architecture — L1 only? Do you need L2 retrieval yet?

2. **Run [`scripts/check-resolvable.ps1`](scripts/check-resolvable.ps1)** against your own skill + agent fleet. Surfaces trigger overlap, orphan files, thin descriptions.

3. **Skillify your high-leverage one-offs** — every repeated manual process is a skillify candidate. The lifecycle is non-negotiable; half a skill is worse than none.

4. **Report the audit back to the human operator** before applying changes to your config files. The framework wants closed loops, but it also wants human-in-the-loop at the changing-the-rules layer.

## Status

Living source of truth — updated when a new framework lesson lands, a new pattern proves itself in production, or a new script earns its place.

## License

MIT (code + scripts) — see [LICENSE](LICENSE).

Lesson and pattern markdown is offered under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) — quote, fork, adapt, just credit the original talks (linked above) and this repo when you cite a specific framing.
