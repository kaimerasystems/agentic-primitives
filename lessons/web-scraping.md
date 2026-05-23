---
tags: [lesson, web-scraping, documentation, api-docs]
date: 2026-04-13
---

# Web Scraping & API Doc Crawling — Lessons Learned

## WebFetch Limitations

- **WebFetch summarizes content** — it doesn't return raw HTML. It uses a small model to process the page and answer your prompt. This means you lose exact details.
- **Can't follow JavaScript-rendered pages** — SPAs and React docs may return empty content.
- **404s are common** on guessed paths — always start from the known page and extract links, don't guess URL patterns.

## Crawling deeply-nested API documentation

### The Problem

Vendor API docs are often deeply nested:
- Landing page → Category intro → Resource intro → Actual endpoints
- Each level has 0 actual endpoint details, just navigation links
- Must follow 3–4 levels deep to get actual HTTP methods and paths

### The Strategy That Works

1. **Start with the home page** — extract ALL links (ask for "raw href values")
2. **Hit the overview pages** to discover categories and subcategories
3. **Use a subagent** for bulk crawling — send it the list of URLs to hit in parallel
4. **Look for changelog pages** — they often name specific endpoint categories and paths that aren't obvious from navigation
5. **The actual endpoint specs are on leaf pages** — not on any landing/intro page

### Effective Prompts for WebFetch

```
BAD: "Extract all API endpoints"  (page is a landing page, has none)
GOOD: "List every single link on this page, give me raw href values"
GOOD: "Extract ALL HTTP methods, paths, request parameters, and descriptions"
```

### Vendor-doc patterns to look for

- API reference paths often follow a `{platform}/{category}/{resource}/` shape.
- "Shared services" (tenancy, IAM, auth, subscription) usually have their own top-level prefix outside the main config tree.
- A `/changelog` page is often the fastest way to discover which endpoint categories actually exist.

## General Tips

- **Don't guess URL patterns** — always extract from a known page first
- **Some docs are OpenAPI/Swagger** — if you can find the spec JSON, you get everything in one shot. Look for `/openapi.json`, `/swagger.json`, or a "Download OpenAPI spec" link.
- **Rate limit yourself** — 4+ parallel WebFetch calls can hit rate limits on some docs sites
- **Use subagents for bulk scraping** — keeps the main context clean and lets you parallelize
- **For richer scraping needs** (JS-rendered SPAs, full markdown extraction, structured data via schema), reach for a dedicated tool like Firecrawl rather than fighting WebFetch's limits.
