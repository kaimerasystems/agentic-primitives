---
tags: [pattern, cloudflare-worker, rss, aggregator, kv, cron]
date: 2026-05-21
related: ../lessons/web-scraping.md
---

# RSS News Aggregator on Cloudflare Workers

A complete pattern for "I want a `/news` page on my static site that auto-pulls from N RSS feeds, classifies items by topic, dedupes, and serves a clean JSON API the page consumes."

Built and verified in production: ~115 items across 9 reputable sources, refreshed hourly, zero vendor dependency beyond Cloudflare.

## Shape

```
┌────────────────┐     hourly cron     ┌──────────────────┐
│  Source feeds  │ ◀──────────────────│ Worker scheduled │
│  (RSS / Atom)  │                     │     handler      │
└────────────────┘                     └──────────────────┘
                                                │
                                                ▼
                                       ┌──────────────────┐
                                       │  Cloudflare KV   │
                                       │  feed:v1 (JSON)  │
                                       └──────────────────┘
                                                │
              browser GET /api/news             ▼
        ┌──────────────────┐    JSON     ┌──────────────────┐
        │  Astro /news     │ ◀──────────│ Worker /api/news │
        │  page (static)   │             │ reads KV         │
        └──────────────────┘             └──────────────────┘
```

Three primitives:

1. **`worker/rss.ts`** — minimal RSS 2.0 + Atom parser, no deps. Handles CDATA, named + numeric entity decoding (mdash/hellip/rsquo all the common ones), 2MB cap to guard CPU.
2. **`worker/news.ts`** — sources list, fetch+classify+dedupe, KV write/read. Per-source item cap so one prolific feed doesn't dominate.
3. **`worker/index.ts`** — scheduled handler (`0 * * * *` cron) + `GET /api/news` JSON endpoint + secret-gated `POST /api/news/refresh` for manual kick.

## Latent vs deterministic split

This pattern is entirely deterministic. **No LLM in the loop.** Parsing XML, dedup-by-hash, classification by keyword regex, KV write — all code. The LLM only matters at site-render time, and even there the news cards are server-rendered JSON, not generated text.

If you need editorial-style summaries ("why this matters" blurbs), that's the spot to add a Claude API call per new item — but it costs pennies/day and only fires on items NOT already in KV. Cache aggressively.

## Source curation rules

Trustworthy sources only — broad aggregators (Hacker News, generic SEO blogs) introduce more noise than signal. Working list for an AI-security feed:

- Individual researchers: Embrace The Red, Simon Willison
- Established journalism: Schneier, Krebs, Dark Reading
- Top-tier research firms: Trail of Bits
- Vendor SRTs: Google Security Blog, Microsoft Security Blog
- AI lab official: OpenAI

URLs that returned HTML or 13MB Atom (some research blogs) were dropped — fight feed quirks only when the source is truly irreplaceable.

## Classification heuristic

Per-item topic tags from regex-on-text:

```typescript
function classify(text: string): Topic[] {
  const t = text.toLowerCase();
  const topics: Topic[] = [];
  if (/prompt injection|jailbreak|exploit|attack|malicious|exfiltrat|abuse|poison|adversarial|vulnerabilit|cve-|bypass/i.test(t)) topics.push('attacks');
  if (/\bagent\b|\bmcp\b|model context protocol|autonomous|tool use|tool-use|agentic/i.test(t)) topics.push('agents');
  if (/mitigat|defense|defend|owasp|framework|guardrail|safeguard|hardening|policy|detect/i.test(t)) topics.push('defense');
  if (/paper|study|research|benchmark|evaluation|preprint|arxiv/i.test(t)) topics.push('research');
  if (topics.length === 0) topics.push('news');
  return topics;
}
```

Not perfect, but predictable. When a feed item lands in the wrong bucket, tighten the regex; don't reach for an LLM classifier.

## Failure modes that bit me

**`innerHTML = ""` is detected as a security warning by some hooks** even though it's just clearing a node. Use `replaceChildren()` instead — modern equivalent, no warning.

**PowerShell pipes append CRLF when feeding stdin to native exes.** When piping a secret to `wrangler secret put`, the value got stored with a trailing `\r\n` and round-trip comparison failed silently with a 403. See [`./dpapi-secret-roundtrip.md`](./dpapi-secret-roundtrip.md) for the cmd-stdin workaround.

**Cloudflare Workers have CPU budgets per request.** A 13MB Atom feed will time out during regex.matchAll. Cap input bytes before parsing:

```typescript
const MAX_FEED_BYTES = 2_000_000;
const text = await resp.text();
return text.length > MAX_FEED_BYTES ? text.slice(0, MAX_FEED_BYTES) : text;
```

You lose tail items in oversized feeds — acceptable; the items at the head are newest.

## Wiring checklist

- [ ] `wrangler.jsonc`: add `triggers.crons` and `kv_namespaces` binding
- [ ] `npx wrangler kv namespace create FEED_KV` — paste returned id into wrangler.jsonc
- [ ] `wrangler secret put REFRESH_SECRET` via stdin-from-file pattern (see [`./dpapi-secret-roundtrip.md`](./dpapi-secret-roundtrip.md))
- [ ] Deploy: `npm run worker:deploy`
- [ ] Trigger first refresh: `curl -X POST -H "x-refresh-secret: $SECRET" $WORKER_URL/api/news/refresh` — cron runs hourly thereafter
- [ ] On page: client-side `fetch('/api/news')` → render cards; topic-filter pills via class toggle

## When NOT to use this pattern

- If editorial control matters more than recency — use a CMS instead.
- If you need >24h-old historical search — KV's flat key won't scale; add Postgres or D1.
- If the feed is one source — just embed the source's widget; don't build infrastructure for one feed.
