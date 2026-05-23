---
tags: [lesson, mcp, development, testing]
date: 2026-04-13
---

# MCP Building — Lessons Learned

## Architecture Pattern

- **Generic CRUD tools > individual endpoint tools.** Instead of 500 tools for 500 endpoints, build 5 generic tools (list, get, create, update, delete) + a resource registry. The AI agent picks the resource type.
- **Always include a `_raw` escape hatch tool** — lets the agent call any endpoint not covered by the structured tools.
- **Always include a `_resources` discovery tool** — lets the agent see what resource types are available.
- **Action-style operations need their own tools** — e.g. ordering rules (`move top/bottom/before/after`) don't fit the CRUD pattern; expose them separately.

## Auth Pattern (OAuth 2.0)

- **Cache the token** with expiry check. Don't request a new token every API call.
- **Subtract 30 seconds from expiry** to avoid edge-case token expiration mid-request.
- **Always validate env vars on first use**, not at startup — gives a clear error message.

## Testing Strategy

- **Test auth first** — raw `fetch` to token endpoint before anything else.
- **Test with a simple GET** — pick a known-safe read-only endpoint (e.g. listing objects with `limit=1`) before anything else.
- **Test breadth, not depth** — hit one endpoint per category to verify paths are correct. 15 calls across 10 categories is better than 50 calls in one category.
- **Some resources need different scope params** — e.g. one endpoint accepts `folder=`, another only accepts `device=`. Try alternatives if you get a 400 with a "scope" hint.
- **Don't test write operations in production** — stick to GET with `limit=1` for validation.

## Registration with Claude Code

```bash
claude mcp add server-name -e KEY=value -- node /path/to/index.js
```

- **`-e` flag for env vars** — keeps secrets out of config files.
- **Absolute paths** for the index.js — relative paths break when working directory changes.
- **This registers in project-local config** — only available in the project where it was registered. For global access, use `--scope user`.

## API Path Gotchas (general)

- **Path versioning lives at different segments per vendor.** Some APIs put the version after the category (`/config/objects/v1/...`); others before (`/v1/config/objects/...`); others use header-based versioning. Read the changelog or a known-good example before guessing.
- **Different services under the same vendor often have different path patterns.** A `tenancy` or `iam` service may live OUTSIDE the main `/config/` prefix even when the rest of the API is under it.
- **"Operation" endpoints often use a colon-delimited verb** (`config-versions:push`, `config-versions:load`) instead of being separate REST resources. Easy to miss.

## Package.json Essentials

```json
{
  "type": "module",
  "dependencies": {
    "@modelcontextprotocol/sdk": "^1.28.0",
    "zod": "^3.23.0"
  }
}
```

- **Must use `"type": "module"`** for ES module imports (import/export syntax).
- **zod is required** for tool parameter schemas in MCP SDK.
- **No other dependencies needed** for pure REST API wrappers — Node.js `fetch` is built-in since v18.
