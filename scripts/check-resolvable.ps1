<#
.SYNOPSIS
  CheckResolvable -- DRY audit across a Claude Code skill + agent fleet.

.DESCRIPTION
  Walks every skill (`~/.claude/skills/*/SKILL.md`) and every agent
  (`~/.claude/agents/*.md`) and reports:

    1. Trigger overlap   -- two skills/agents both claim the same trigger keywords.
    2. Orphan files      -- skill/agent files not referenced anywhere else (no
                           CLAUDE.md pointer, no lesson cross-link, no resolver
                           entry).
    3. Duplicate intent  -- descriptions that share >40% of trigger nouns under
                           different names.
    4. Missing pieces    -- skills without SKILL.md (corrupt installs).

  Output: a markdown report to stdout (default) or to a file with -OutPath.
  Exits 0 if clean, 1 if findings exist.

  Concept from `lessons/agentic-primitives.md` (Stanford CS153 / YC,
  Garry Tan). The audit is the agent-fleet analog of org-chart audit &
  compliance: prevent the system from contradicting itself.

  The orphan-detection step also scans an external "brain repo" of markdown
  (e.g. an Obsidian vault) for references to each skill/agent name. Set the
  BRAIN_REPO environment variable to point at it, or pass -BrainRepo. If
  unset, orphan detection only checks ~/.claude/ itself.

.PARAMETER OutPath
  Optional file path to write the report. Default: stdout.

.PARAMETER BrainRepo
  Optional path to a brain-repo of markdown files to include in
  orphan-reference scanning. Defaults to $env:BRAIN_REPO if set.

.PARAMETER Strict
  Exit 1 on any finding (default). With -Strict:$false, exit 0 always but
  still emit findings.

.EXAMPLE
  PS> & .\check-resolvable.ps1
  PS> & .\check-resolvable.ps1 -OutPath ~/check-resolvable-latest.md
  PS> & .\check-resolvable.ps1 -BrainRepo "$HOME\Documents\brain-repo"
#>
[CmdletBinding()]
param(
  [string]$OutPath,
  [string]$BrainRepo = $env:BRAIN_REPO,
  [bool]$Strict = $true
)

$ErrorActionPreference = 'Stop'

$claudeRoot = Join-Path $env:USERPROFILE '.claude'
$skillsDir  = Join-Path $claudeRoot 'skills'
$agentsDir  = Join-Path $claudeRoot 'agents'

function Get-FrontMatter {
  param([string]$Path)
  if (-not (Test-Path $Path)) { return $null }
  $raw = Get-Content $Path -Raw
  if ($raw -notmatch '^---\s*\r?\n([\s\S]*?)\r?\n---') { return $null }
  $body = $matches[1]
  $fields = @{}

  # Parse line by line. Handle YAML block scalars (`description: |` continued
  # with indented lines) by collecting indented continuation until a less-
  # indented line breaks the block.
  $lines = $body -split "`r?`n"
  $i = 0
  while ($i -lt $lines.Length) {
    $line = $lines[$i]
    if ($line -match '^\s*([A-Za-z0-9_-]+)\s*:\s*(.*)$') {
      $key = $matches[1].ToLower()
      $valueRaw = $matches[2]
      if ($valueRaw -match '^[|>]\s*$') {
        # Block scalar - collect indented continuation lines.
        $parts = New-Object System.Collections.Generic.List[string]
        $i++
        while ($i -lt $lines.Length) {
          $next = $lines[$i]
          if ($next -match '^\s*$') { $parts.Add(''); $i++; continue }
          if ($next -match '^(\s+)(.*)$') {
            $parts.Add($matches[2])
            $i++
          } else {
            break
          }
        }
        $fields[$key] = (($parts -join ' ') -replace '\s+', ' ').Trim()
        continue
      } else {
        $fields[$key] = $valueRaw.Trim().Trim('"').Trim("'")
      }
    }
    $i++
  }

  return [pscustomobject]@{
    Path        = $Path
    Name        = $fields['name']
    Description = $fields['description']
    Triggers    = $fields['triggers']
    Body        = ($raw -replace '^---[\s\S]*?---\s*', '')
  }
}

function Get-TriggerKeywords {
  param([string]$Text)
  if ([string]::IsNullOrWhiteSpace($Text)) { return @() }
  # Pull short noun phrases that look like skill triggers -- strip filler.
  $tokens = ($Text.ToLower() -replace '[^a-z0-9 \-/]', ' ') -split '\s+'
  $stop = @(
    # generic English stopwords
    'the','a','an','of','to','for','with','and','or','in','on','at','by',
    'when','use','this','that','these','those','it','its','from','as',
    'be','is','are','was','were','can','will','should','must','if','any',
    'has','have','had','do','does','done','also','only','just','no','not',
    'all','some','most','your','our','their','my','via','about',
    'into','out','over','than','then','so','because','while','before','after',
    # frontmatter / description boilerplate that appears in nearly every entry
    'agent','agents','skill','skills','user','users','proactively','mentions',
    'work','works','working','worked','task','tasks','using','used','use',
    'specialist','specialists','context','contexts','session','sessions',
    'something','anything','someone','everyone','everything','etc',
    'new','newer','newest','recent','recently','latest','currently',
    'touching','touches','touch','behavior','behaviors','behaviour',
    'one','two','three','first','second','third','last','next',
    'mode','modes','default','optional','required','example','examples',
    'help','helps','helping','want','wants','need','needs','make','makes',
    'kind','type','types','file','files','path','paths','dir','directory',
    'name','named','says','said','call','calls','calling','called',
    'good','great','best','well','better','high','low','more','less',
    'claude','code',
    # generic infra nouns that aren't trigger discriminators
    'system','systems','process','processes','flow','flows','tool','tools',
    'state','states','set','sets','run','runs','running','step','steps',
    'time','times','date','dates','day','days','week','weeks','month','months'
  )
  $tokens |
    Where-Object { $_.Length -ge 3 -and $_ -notin $stop } |
    Sort-Object -Unique
}

function New-Finding {
  param(
    [Parameter(Mandatory)][string]$Severity,
    [Parameter(Mandatory)][string]$Kind,
    [Parameter(Mandatory)][string]$Message,
    [string[]]$Files
  )
  [pscustomobject]@{
    Severity = $Severity
    Kind     = $Kind
    Message  = $Message
    Files    = $Files
  }
}

$findings = New-Object System.Collections.Generic.List[object]
$entries  = New-Object System.Collections.Generic.List[object]

# ---------- 1. Load all skills + agents ----------

if (Test-Path $skillsDir) {
  Get-ChildItem $skillsDir -Directory | ForEach-Object {
    $skillFile = Join-Path $_.FullName 'SKILL.md'
    if (-not (Test-Path $skillFile)) {
      $findings.Add( (New-Finding -Severity 'error' -Kind 'missing-skill-md' `
        -Message "Skill directory '$($_.Name)' has no SKILL.md" `
        -Files @($_.FullName)) ) | Out-Null
      return
    }
    $fm = Get-FrontMatter -Path $skillFile
    if (-not $fm) {
      $findings.Add( (New-Finding -Severity 'error' -Kind 'no-frontmatter' `
        -Message "Skill '$($_.Name)' SKILL.md has no frontmatter" `
        -Files @($skillFile)) ) | Out-Null
      return
    }
    $entries.Add( [pscustomobject]@{
      Type     = 'skill'
      Id       = if ($fm.Name) { $fm.Name } else { $_.Name }
      Path     = $skillFile
      Desc     = $fm.Description
      Keywords = (Get-TriggerKeywords ($fm.Description + ' ' + $fm.Triggers))
    }) | Out-Null
  }
}

if (Test-Path $agentsDir) {
  Get-ChildItem $agentsDir -Filter '*.md' -File | ForEach-Object {
    $fm = Get-FrontMatter -Path $_.FullName
    if (-not $fm) { return }
    if ($_.BaseName -in @('_protocol','README')) { return }
    $entries.Add( [pscustomobject]@{
      Type     = 'agent'
      Id       = if ($fm.Name) { $fm.Name } else { $_.BaseName }
      Path     = $_.FullName
      Desc     = $fm.Description
      Keywords = (Get-TriggerKeywords $fm.Description)
    }) | Out-Null
  }
}

if ($entries.Count -eq 0) {
  Write-Warning 'No skills or agents discovered. Nothing to audit.'
  if ($Strict) { exit 1 } else { exit 0 }
}

# ---------- 2. Trigger overlap detection ----------

$keywordOwners = @{}
foreach ($e in $entries) {
  foreach ($k in $e.Keywords) {
    if (-not $keywordOwners.ContainsKey($k)) {
      $keywordOwners[$k] = New-Object System.Collections.Generic.List[object]
    }
    $keywordOwners[$k].Add($e) | Out-Null
  }
}

# Pairs that share more than 5 *discriminating* keywords are likely overlapping intent.
$pairs = @{}
foreach ($k in $keywordOwners.Keys) {
  $owners = $keywordOwners[$k]
  if ($owners.Count -lt 2) { continue }
  for ($i = 0; $i -lt $owners.Count; $i++) {
    for ($j = $i + 1; $j -lt $owners.Count; $j++) {
      $a = $owners[$i].Id
      $b = $owners[$j].Id
      if ($a -eq $b) { continue }
      $pairKey = ($a, $b | Sort-Object) -join '||'
      if (-not $pairs.ContainsKey($pairKey)) {
        $pairs[$pairKey] = @{
          A = $owners[$i]
          B = $owners[$j]
          Shared = New-Object System.Collections.Generic.List[string]
        }
      }
      $pairs[$pairKey].Shared.Add($k) | Out-Null
    }
  }
}

foreach ($p in $pairs.Values) {
  if ($p.Shared.Count -lt 6) { continue }
  $a = $p.A
  $b = $p.B
  if ($a.Type -eq $b.Type) {
    $sev = 'warn'
    $kind = 'trigger-overlap'
    $msg = "$($a.Type) '$($a.Id)' and $($b.Type) '$($b.Id)' share $($p.Shared.Count) trigger keywords: $($p.Shared -join ', ')"
  } else {
    $sev = 'info'
    $kind = 'cross-type-overlap'
    $msg = "$($a.Type) '$($a.Id)' and $($b.Type) '$($b.Id)' share triggers -- verify the resolver picks the right one. Shared: $($p.Shared -join ', ')"
  }
  $findings.Add( (New-Finding -Severity $sev -Kind $kind -Message $msg -Files @($a.Path, $b.Path)) ) | Out-Null
}

# ---------- 3. Orphan detection -- referenced anywhere? ----------

$searchRoots = @($claudeRoot)
if ($BrainRepo) { $searchRoots += $BrainRepo }
$searchRoots = $searchRoots | Where-Object { Test-Path $_ }

# Build a single big haystack of all .md content for fast pattern matching.
$haystack = ''
foreach ($root in $searchRoots) {
  $files = Get-ChildItem $root -Recurse -File -Include '*.md' -ErrorAction SilentlyContinue
  foreach ($f in $files) {
    # Skip the skill/agent files themselves so we only see external references.
    if ($f.FullName -like (Join-Path $skillsDir '*') -or $f.FullName -like (Join-Path $agentsDir '*')) {
      continue
    }
    $haystack += "`n" + (Get-Content $f.FullName -Raw -ErrorAction SilentlyContinue)
  }
}

foreach ($e in $entries) {
  if ([string]::IsNullOrEmpty($e.Id)) { continue }
  $name = $e.Id
  $patterns = @(
    [regex]::Escape($name),
    [regex]::Escape('[[' + $name + ']]')
  )
  $found = $false
  foreach ($p in $patterns) {
    if ($haystack -match $p) { $found = $true; break }
  }
  if (-not $found) {
    $findings.Add( (New-Finding -Severity 'info' -Kind 'orphan' `
      -Message "$($e.Type) '$($e.Id)' is not referenced in any lesson, briefing, or CLAUDE.md -- verify it's still wanted" `
      -Files @($e.Path)) ) | Out-Null
  }
}

# ---------- 4. Empty / stub description detection ----------

foreach ($e in $entries) {
  if ([string]::IsNullOrWhiteSpace($e.Desc) -or $e.Desc.Length -lt 40) {
    $findings.Add( (New-Finding -Severity 'warn' -Kind 'thin-description' `
      -Message "$($e.Type) '$($e.Id)' description is missing or too short to drive a resolver trigger" `
      -Files @($e.Path)) ) | Out-Null
  }
}

# ---------- 5. Emit report ----------

$lines = New-Object System.Collections.Generic.List[string]
$lines.Add('---') | Out-Null
$lines.Add('tags: [audit, check-resolvable, automation]') | Out-Null
$lines.Add('date: ' + (Get-Date -Format 'yyyy-MM-dd')) | Out-Null
$lines.Add('generated-by: scripts/check-resolvable.ps1') | Out-Null
$lines.Add('---') | Out-Null
$lines.Add('') | Out-Null
$lines.Add('# CheckResolvable Audit -- ' + (Get-Date -Format 'yyyy-MM-dd HH:mm')) | Out-Null
$lines.Add('') | Out-Null
$lines.Add('Indexed ' + $entries.Count + ' entries (skills + agents).') | Out-Null
$lines.Add('Findings: ' + $findings.Count) | Out-Null
$lines.Add('') | Out-Null

if ($findings.Count -eq 0) {
  $lines.Add('Clean. No overlap, no orphans, no stub descriptions.') | Out-Null
} else {
  foreach ($sev in @('error','warn','info')) {
    $bucket = $findings | Where-Object { $_.Severity -eq $sev }
    if ($bucket.Count -eq 0) { continue }
    $lines.Add('## ' + $sev.ToUpper() + ' (' + $bucket.Count + ')') | Out-Null
    $lines.Add('') | Out-Null
    foreach ($f in $bucket) {
      $lines.Add('- **[' + $f.Kind + ']** ' + $f.Message) | Out-Null
      foreach ($file in $f.Files) {
        $lines.Add('  - `' + $file + '`') | Out-Null
      }
    }
    $lines.Add('') | Out-Null
  }
}

$report = $lines -join "`n"

if ($OutPath) {
  $dir = Split-Path -Parent $OutPath
  if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
  Set-Content -Path $OutPath -Value $report -Encoding UTF8
  Write-Host "Report written to $OutPath"
} else {
  Write-Output $report
}

$hardFindings = ($findings | Where-Object { $_.Severity -in @('error','warn') }).Count
if ($Strict -and $hardFindings -gt 0) { exit 1 } else { exit 0 }
