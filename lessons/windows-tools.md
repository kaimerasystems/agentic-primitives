---
tags: [lesson, windows, tools, ssh, python]
date: 2026-04-13
---

# Windows Tools — Lessons Learned

## SSH from Windows Claude Code

- **Don't use `sshpass`.** Even after installing via winget, it's not available in bash PATH within the same session. Unreliable.
- **Always use `paramiko` (Python) for SSH.** It's reliable, doesn't need PATH, and handles password auth cleanly.

```python
import os
import paramiko

client = paramiko.SSHClient()
client.set_missing_host_key_policy(paramiko.AutoAddPolicy())
client.connect(
    os.environ['SSH_HOST'],
    username=os.environ['SSH_USER'],
    password=os.environ['SSH_PASSWORD'],
    timeout=10,
)
stdin, stdout, stderr = client.exec_command('docker ps')
print(stdout.read().decode())
client.close()
```

Never inline credentials. Pull them from environment variables sourced from a secret store (see [`../patterns/dpapi-secret-roundtrip.md`](../patterns/dpapi-secret-roundtrip.md)).

- **For interactive SSH** (login, password prompts), run `! ssh user@host` in the Claude Code prompt — the `!` prefix runs it interactively.

## PowerShell 5.1 file encoding

- **Default encoding is cp1252, not UTF-8.** `Get-Content` and `Set-Content` read/write as cp1252 unless `-Encoding UTF8` is set on both. Vault files are UTF-8 without BOM, so the default roundtrip mangles em-dashes (—), arrows (→), checkmarks (✅), and other non-ASCII chars into sequences like `â€"`, `â†'`, `âœ…`.
- **Use .NET file APIs for UTF-8 roundtrips.** Bulletproof pattern:

```powershell
$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
$content = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)
# ...modify $content...
[System.IO.File]::WriteAllText($path, $content, $utf8NoBom)
```

- `-Encoding UTF8` on PS 5.1 writes with BOM, which some Linux tools and Obsidian-adjacent scripts don't expect. `UTF8Encoding::new($false)` matches what Obsidian writes.
- **Backtick inside double-quoted strings is the escape char.** `"a `regenerate `b"` becomes `"a \regenerate \b"` (CR before "egenerate" eats the "r"). Use single-quoted strings for literal backticks, or double them (``` `` ```).

## Scheduled Tasks (PowerShell cmdlets)

- **`-LogonType` enum** for `New-ScheduledTaskPrincipal`: `None`, `Password`, `S4U`, `Interactive`, `Group`, `ServiceAccount`, `InteractiveOrPassword`. **NOT** `InteractiveToken` (that's `schtasks.exe` terminology and won't validate).
- **Pick `Interactive`** for tasks that need user context but no stored password — task only runs when user is logged on. Use `S4U` (Service-for-User) if you need it to run even when logged off without storing a password (requires the user to have "Log on as batch job" right; not always granted).
- **Register-ScheduledTask -Force** is idempotent — re-running replaces the existing task with the same name.
- **Inspect**: `Get-ScheduledTask -TaskName X | Format-List`, `Get-ScheduledTaskInfo -TaskName X` (last-run, next-run).
- **Run now**: `Start-ScheduledTask -TaskName X`. **Remove**: `Unregister-ScheduledTask -TaskName X -Confirm:$false`.

## Python on Windows

- **`python3` doesn't exist on Windows.** Use `python` (or `python.exe`).
- **`pip install` works** but packages may not be immediately available in bash. Import from Python directly.
- **`pymupdf`** (imported as `fitz`) installs cleanly on Windows for PDF processing.
- **`paramiko`** installs cleanly for SSH.

## CLI Tools

- **`find` works** in Git Bash on Windows but paths need forward slashes or quoting.
- **`grep`, `rg`, etc.** — use the dedicated Grep tool instead of bash commands.
- **`cat`, `head`, `tail`** — use the dedicated Read tool instead.
- **`pdftoppm` is not available** on Windows by default. Use pymupdf's `get_pixmap()` instead.
- **`expect` is not available** on Windows. Use Python for anything needing interactive automation.
- **`sshpass` is not reliable** on Windows even after install. Use paramiko.

## File Paths

- **Windows paths in bash:** Use forward slashes or quote with double quotes. `C:/Users/...` works in most contexts.
- **Python paths:** Forward slashes work. Backslashes need escaping or raw strings.
- **Mixed contexts:** When building paths in Python that will be used in bash, always use forward slashes.
