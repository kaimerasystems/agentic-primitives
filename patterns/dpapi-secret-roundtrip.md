---
tags: [pattern, secrets, dpapi, windows, powershell, cloudflare, wrangler]
date: 2026-05-21
related: ../lessons/windows-tools.md
---

# DPAPI Secret Round-Trip to Cloudflare Workers

When a Cloudflare Worker needs a secret (REFRESH_SECRET, ANTHROPIC_API_KEY, etc.) and that secret must live encrypted at rest on a Windows dev box (not in `.env`, not in shell history, not in `settings.json`), the full round-trip is:

```
generate → store DPAPI → pipe to wrangler → worker env → consume via curl
```

Each step has a Windows gotcha. This pattern documents the working sequence.

## The DPAPI store

A two-script store at `~/.claude/secrets/`:

- `Set-Secret.ps1 -Name FOO -Value 'bar'` — DPAPI-encrypts and saves to `store.json` (ACL-locked to current user).
- `Get-Secret.ps1 -Name FOO` — decrypts and prints to stdout. Use sparingly.

`store.json` is git-ignored. DPAPI ties decryption to the current Windows user account on the current machine — moving the file doesn't transfer access.

Use as the source of truth for any local secret. Other tools wrap around it.

## Generate a high-entropy secret (PS 5.1-compatible)

`[Security.Cryptography.RandomNumberGenerator]::Fill()` does **not** exist on .NET Framework / Windows PowerShell 5.1. Use `.Create()` + `.GetBytes()` instead:

```powershell
$bytes = New-Object byte[] 32
$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
$rng.GetBytes($bytes)
$rng.Dispose()
$secret = [Convert]::ToBase64String($bytes).Replace('+','-').Replace('/','_').TrimEnd('=')
# 43-char URL-safe base64 of 32 random bytes — ~256 bits.
```

If `$secret.Length -lt 40` after generation, **abort** — something silently failed.

## Pipe to `wrangler secret put` — the CRLF trap

The naive PowerShell pipe:

```powershell
$secret | npx wrangler secret put REFRESH_SECRET
```

…appends a CRLF to `$secret` before wrangler reads it. The secret gets stored as `<value>\r\n`. When you later send the secret as an HTTP header via `curl`, you send `<value>` without the CRLF. String comparison fails inside the worker. You get a 403 with no visible cause.

**The fix**: write the secret to a temp file with `[IO.File]::WriteAllText` (which appends no newline), then have `cmd` (not PowerShell) redirect it as stdin. `cmd` does byte-level pipes; PowerShell does line-buffered pipes.

```powershell
$tmp = [IO.Path]::Combine([IO.Path]::GetTempPath(), 'secret-' + [guid]::NewGuid().ToString('N') + '.txt')
[IO.File]::WriteAllText($tmp, $secret)
cmd /c "npx wrangler secret put REFRESH_SECRET < `"$tmp`""
Remove-Item $tmp -Force
```

Verify by hitting the worker endpoint with the *same exact bytes* and confirming round-trip equality.

## Consume in the worker

```typescript
async function handleRefresh(request: Request, env: Env): Promise<Response> {
  if (!env.REFRESH_SECRET) {
    return new Response(JSON.stringify({ ok: false, error: 'Refresh disabled.' }), { status: 403 });
  }
  const provided = request.headers.get('x-refresh-secret') ?? '';
  if (provided !== env.REFRESH_SECRET) {
    return new Response(JSON.stringify({ ok: false, error: 'Forbidden.' }), { status: 403 });
  }
  // ...
}
```

Return JSON bodies on 403, not empty. When debugging, an empty 403 means Cloudflare's edge intercepted; a JSON 403 means your handler ran.

## Verify the round-trip from PowerShell

```powershell
$secret = & "$env:USERPROFILE\.claude\secrets\Get-Secret.ps1" -Name SITE_REFRESH_SECRET
& curl.exe -s -X POST `
  -H "x-refresh-secret: $secret" `
  -H "User-Agent: Mozilla/5.0" `
  "https://your-site.workers.dev/api/news/refresh"
```

Use `curl.exe` not `Invoke-WebRequest` when you need byte-exact headers. IWR has its own header transforms and a default UA that some endpoints flag as a bot.

## Failure-mode quick-table

| Symptom | Cause | Fix |
|---|---|---|
| 403 with empty body | Cloudflare edge block (WAF / bot) | Set `User-Agent` to a browser string |
| 403 with `{"ok":false,"error":"Forbidden."}` | Secret mismatch — likely CRLF | Re-upload via cmd-stdin pattern |
| `Fill() method not found` | PS 5.1 | Use `RandomNumberGenerator.Create().GetBytes()` |
| Secret stored but is all zeros | Earlier `.Fill()` failed silently | Assert `$secret.Length` before storing |

## Generalizes to

- Any wrangler-managed secret (cron-triggered worker, scheduled webhook)
- `gh secret set` (same pipe-from-stdin model)
- Any CLI that reads a value from stdin on Windows

## Code-location reference

Implementation pattern lives at `~/.claude/secrets/Set-Secret.ps1`, `Get-Secret.ps1`, `Invoke-WithSecrets.ps1`. The scripts are short — write them yourself rather than depending on a vendor.
