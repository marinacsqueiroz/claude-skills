# Imports a skill installed in Claude (or a .zip/.skill/folder) into skills/<name> of this repo.
# Usage:
#   .\scripts\import-skill.ps1 -List                       # list the installed skills found
#   .\scripts\import-skill.ps1 -Name ba-newsletter         # import the most recent installed copy
#   .\scripts\import-skill.ps1 -From C:\x\my.skill         # import from a .zip/.skill file or a folder
#   .\scripts\import-skill.ps1 -Name x -Force              # overwrite skills/x if it already exists
param(
    [string]$Name,
    [string]$From,
    [switch]$List,
    [switch]$Force,
    [string]$Dest   # alternative destination (tests); default: skills/ of the repo
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $Dest) { $Dest = Join-Path $root 'skills' }

# Skills distributed by Anthropic: they do not belong to this repo, so they should not go into the repo.
$vendor = 'docx', 'pdf', 'pptx', 'xlsx', 'skill-creator', 'built-in-browser', 'chrome-browser',
          'computer-use', 'consolidate-memory', 'import-memory', 'setup-claude', 'explain-usage',
          'google-workspace', 'docs', 'schedule', 'claude-api', 'frontend-design',
          'deep-research', 'morning', 'setup-cowork'

function Get-InstalledSkills {
    $roots = @(
        $(if ($env:APPDATA) { Join-Path $env:APPDATA 'Claude/local-agent-mode-sessions/skills-plugin' }),
        (Join-Path $HOME 'Library/Application Support/Claude/local-agent-mode-sessions/skills-plugin'),
        (Join-Path $HOME '.claude/skills'),
        (Join-Path $HOME '.claude/plugins/cache')
    ) | Where-Object { $_ -and (Test-Path $_) }

    foreach ($r in $roots) {
        Get-ChildItem $r -Recurse -Filter SKILL.md -File -ErrorAction SilentlyContinue |
            Where-Object { $_.FullName -notmatch '[\\/]\.claude[\\/]worktrees' } |
            ForEach-Object {
                [pscustomobject]@{
                    Name     = $_.Directory.Name
                    Path     = $_.Directory.FullName
                    Modified = $_.LastWriteTime
                    Source   = if ($r -like '*skills-plugin*') { 'Claude Desktop' } elseif ($r -like '*plugins*') { 'plugin' } else { '~/.claude/skills' }
                }
            }
    }
}

if ($List) {
    Get-InstalledSkills | Sort-Object Name, Modified -Descending | Group-Object Name | ForEach-Object {
        $n = $_.Group[0]
        [pscustomobject]@{
            Name     = $n.Name
            Source   = $n.Source
            Modified = $n.Modified.ToString('yyyy-MM-dd HH:mm')
            Copies   = $_.Count
            Vendor   = if ($n.Name -in $vendor) { 'Anthropic (do not import)' } else { '' }
        }
    } | Sort-Object Name | Format-Table -AutoSize
    return
}

# --- resolve the source ---------------------------------------------------
$tmp = $null
if ($From) {
    if (-not (Test-Path $From)) { throw "Source not found: $From" }
    $item = Get-Item $From
    if ($item.PSIsContainer) { $srcDir = $item.FullName }
    else {
        $tmp = Join-Path ([IO.Path]::GetTempPath()) ("skillimport-" + [guid]::NewGuid())
        New-Item -ItemType Directory $tmp | Out-Null
        $copy = Join-Path $tmp 'in.zip'
        Copy-Item $item.FullName $copy
        Expand-Archive $copy -DestinationPath (Join-Path $tmp 'x')
        $found = Get-ChildItem (Join-Path $tmp 'x') -Recurse -Filter SKILL.md -File | Select-Object -First 1
        if (-not $found) { throw 'No SKILL.md inside the archive.' }
        $srcDir = $found.Directory.FullName
    }
} elseif ($Name) {
    $cands = @(Get-InstalledSkills | Where-Object Name -eq $Name | Sort-Object Modified -Descending)
    if (-not $cands) { throw "Skill '$Name' not found among the installed skills. Run with -List to see the options." }
    $srcDir = $cands[0].Path
    Write-Host "Source: $srcDir  ($($cands[0].Source), $($cands.Count) copy/copies, using the most recent)"
} else {
    throw 'Provide -Name, -From or -List.'
}

if (-not (Test-Path (Join-Path $srcDir 'SKILL.md'))) { throw "No SKILL.md in $srcDir" }

# final name = the frontmatter name field (if present), otherwise the folder name
$fmName = (Get-Content (Join-Path $srcDir 'SKILL.md') -Encoding UTF8 -TotalCount 15 |
    Where-Object { $_ -match '^name\s*:' } | Select-Object -First 1)
$final = if ($fmName) { ($fmName -split ':', 2)[1].Trim().Trim('"', "'") } else { Split-Path $srcDir -Leaf }

if ($final -in $vendor -or (Test-Path (Join-Path $srcDir 'LICENSE.txt'))) {
    Write-Host "WARNING: '$final' looks like an Anthropic skill (or has a LICENSE.txt). It does not belong to this repo: confirm with the repo owner before versioning it." -ForegroundColor Yellow
    if (-not $Force) { throw "Import blocked. Use -Force only if you are sure you may version this skill." }
}

$target = Join-Path $Dest $final
if ((Test-Path $target) -and -not $Force) {
    throw "skills/$final already exists. Review the difference and run again with -Force to overwrite (git keeps the history)."
}
if (Test-Path $target) { Remove-Item -Recurse -Force $target }
New-Item -ItemType Directory -Force $target | Out-Null

Get-ChildItem $srcDir -Recurse -File |
    Where-Object { $_.FullName -notmatch '[\\/]\.claude[\\/]' -and $_.Extension -notin '.zip', '.skill' } |
    ForEach-Object {
        $rel = $_.FullName.Substring($srcDir.Length).TrimStart('\', '/')
        $out = Join-Path $target $rel
        New-Item -ItemType Directory -Force (Split-Path $out) | Out-Null
        Copy-Item $_.FullName $out
    }
if ($tmp) { Remove-Item -Recurse -Force $tmp }

# --- look for secrets -------------------------------------------------------
$patterns = 'eyJ[A-Za-z0-9_-]{20,}\.', 'sk-[A-Za-z0-9]{20,}', 'sb_secret_', 'service_role', 'api[_-]?key\s*[:=]\s*\S{8,}', 'password\s*[:=]\s*\S+', 'BEGIN (RSA|PRIVATE)'
$hits = Get-ChildItem $target -Recurse -File | Where-Object { $_.Length -lt 2MB } |
    Select-String -Pattern $patterns -ErrorAction SilentlyContinue
if ($hits) {
    Write-Host "`nPOSSIBLE SECRETS found (review before committing):" -ForegroundColor Red
    $hits | ForEach-Object { Write-Host ("  {0}:{1}" -f $_.Path.Substring($target.Length).TrimStart('\','/'), $_.LineNumber) -ForegroundColor Red }
}

$count = (Get-ChildItem $target -Recurse -File).Count
Write-Host "`nImported: $target ($count files)" -ForegroundColor Green
Write-Host "Next: .\scripts\validate-skill.ps1 $final  (and fix the frontmatter/owner if there are warnings)"
