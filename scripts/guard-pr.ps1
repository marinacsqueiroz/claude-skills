# Decides whether a pull request may touch the files it touches, based on who the author is.
#
# Rules:
#   - Anyone may ADD a new skill: skills/<new-name>/..., as long as its SKILL.md declares metadata.owner_github = the author.
#   - An EXISTING skill may be changed (edited, renamed, deleted) only by its owner (metadata.owner_github on main).
#     A skill without an owner can be changed only by an admin.
#   - Anything outside skills/<name>/ (scripts, .github, README, ...) can be changed only by an admin.
#   - Admins are listed in .github/skill-admins.txt (read from main, never from the PR).
#
# The script must run from a checkout of the BASE branch, so a PR cannot edit its own guard.
# Exit code: 0 = allowed, 1 = blocked. Sets "automerge=true|false" in $GITHUB_OUTPUT when available.
#
# Live mode (CI):   .\scripts\guard-pr.ps1 -Author <login> -Repo owner/name -Pr <number> -Head <head sha>
# Offline (tests):  .\scripts\guard-pr.ps1 -Author <login> -FilesJson files.json -NewOwnersJson owners.json -Root <dir>
param(
    [Parameter(Mandatory)][string]$Author,
    [string]$Repo,
    [int]$Pr,
    [string]$Head,
    [string]$FilesJson,
    [string]$NewOwnersJson,
    [string]$Root,
    [string]$AdminsFile
)

$ErrorActionPreference = 'Stop'
if (-not $Root) { $Root = Split-Path -Parent $PSScriptRoot }
if (-not $AdminsFile) { $AdminsFile = Join-Path $Root '.github/skill-admins.txt' }

$admins = @()
if (Test-Path $AdminsFile) {
    $admins = @(Get-Content $AdminsFile | ForEach-Object { $_.Trim().TrimStart('@') } | Where-Object { $_ -and -not $_.StartsWith('#') })
}
$isAdmin = $admins -contains $Author -or ($admins | Where-Object { $_ -ieq $Author }).Count -gt 0

function Get-OwnerGithub([string]$text) {
    if ($text -match '(?m)^\s+owner_github\s*:\s*@?(\S+)') { return $Matches[1].Trim('"', "'") }
    return $null
}

# --- collect the changed files ---------------------------------------------
if ($Pr) {
    $lines = gh api "repos/$Repo/pulls/$Pr/files" --paginate --jq '.[] | {filename,status,previous_filename}'
    if ($LASTEXITCODE -ne 0) { throw 'Could not list the files of the pull request.' }
    $files = @($lines | Where-Object { $_ } | ForEach-Object { $_ | ConvertFrom-Json })
} else {
    $files = @(Get-Content $FilesJson -Raw | ConvertFrom-Json)
}

$paths = @()
foreach ($f in $files) {
    $paths += $f.filename
    if ($f.previous_filename) { $paths += $f.previous_filename }
}

$touched = New-Object System.Collections.Generic.HashSet[string]
$outside = @()
foreach ($p in ($paths | Select-Object -Unique)) {
    if ($p -match '^skills/([^/]+)/') { [void]$touched.Add($Matches[1]) } else { $outside += $p }
}

# --- owners of skills that are new in this PR (read from the PR head, as data only) ---
$newOwners = @{}
if ($Pr) {
    foreach ($name in $touched) {
        if (-not (Test-Path (Join-Path $Root "skills/$name"))) {
            $b64 = gh api "repos/$Repo/contents/skills/$name/SKILL.md?ref=$Head" --jq .content 2>$null
            if ($LASTEXITCODE -eq 0 -and $b64) {
                $text = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String(($b64 -join '' -replace '\s', '')))
                $newOwners[$name] = Get-OwnerGithub $text
            }
        }
    }
} elseif ($NewOwnersJson) {
    $o = Get-Content $NewOwnersJson -Raw | ConvertFrom-Json
    foreach ($prop in $o.PSObject.Properties) { $newOwners[$prop.Name] = $prop.Value }
}

# --- evaluate -----------------------------------------------------------------
$violations = @()
$notes = @()

if ($isAdmin) {
    $notes += "@$Author is an admin: allowed to change anything."
} else {
    foreach ($p in $outside) {
        $violations += "'$p' is outside skills/<name>/ . Only admins may change scripts, workflows, docs or settings."
    }
    foreach ($name in ($touched | Sort-Object)) {
        $dir = Join-Path $Root "skills/$name"
        if (Test-Path $dir) {
            $skillFile = Join-Path $dir 'SKILL.md'
            $owner = if (Test-Path $skillFile) { Get-OwnerGithub (Get-Content $skillFile -Raw -Encoding UTF8) } else { $null }
            if (-not $owner) {
                $violations += "skill '$name' has no owner, so only an admin may change it."
            } elseif ($owner -ine $Author) {
                $violations += "skill '$name' belongs to @$owner. Only the owner may change it (you are @$Author)."
            } else {
                $notes += "skill '$name': @$Author is the owner."
            }
        } else {
            $declared = $newOwners[$name]
            if (-not $declared) {
                $violations += "new skill '$name' must have a SKILL.md with metadata.owner_github: $Author."
            } elseif ($declared -ine $Author) {
                $violations += "new skill '$name' declares owner @$declared, but the author is @$Author. A new skill must be owned by whoever creates it."
            } else {
                $notes += "new skill '$name': allowed, owned by @$Author."
            }
        }
    }
}

# Only PRs that stay entirely inside skills/ are merged automatically; admins merge the rest.
$automerge = ($violations.Count -eq 0) -and ($outside.Count -eq 0) -and ($touched.Count -gt 0)

$notes | ForEach-Object { Write-Host "ok:      $_" -ForegroundColor Green }
$violations | ForEach-Object { Write-Host "BLOCKED: $_" -ForegroundColor Red }
Write-Host ("automerge: {0}" -f $automerge.ToString().ToLower())

if ($env:GITHUB_OUTPUT) { Add-Content -Path $env:GITHUB_OUTPUT -Value ("automerge={0}" -f $automerge.ToString().ToLower()) }
if ($env:GITHUB_STEP_SUMMARY) {
    $md = @('### Skill guard', '')
    $notes | ForEach-Object { $md += "- ✅ $_" }
    $violations | ForEach-Object { $md += "- ❌ $_" }
    $md += ''; $md += "Auto-merge: **$($automerge.ToString().ToLower())**"
    Add-Content -Path $env:GITHUB_STEP_SUMMARY -Value $md
}

if ($violations.Count -gt 0) {
    Write-Host "`nThis PR changes things that are not yours. Ask the owner or an admin, or create a separate skill with a new name." -ForegroundColor Yellow
    exit 1
}
exit 0
