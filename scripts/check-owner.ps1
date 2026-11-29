# Shows who owns a skill and whether you (the gh/git user) may change it.
# The owner and the admin list are read from the main branch (origin/main), so a PR cannot make itself the owner.
# Same rule as the PR guard: the owner may change the skill, admins may change anything,
# nobody else may change an existing skill.
# Exit codes: 0 = you may change it (owner or admin) | 3 = you may NOT (not the owner)
#             4 = the skill has no owner and you are not an admin | 2 = error
# Usage: .\scripts\check-owner.ps1 -Skill teste
param([Parameter(Mandatory)][string]$Skill)

$root = Split-Path -Parent $PSScriptRoot
$rel = "skills/$Skill/SKILL.md"

function Read-FromMain([string]$path) {
    Push-Location $root
    try {
        git fetch origin main --quiet 2>$null
        $content = git show "origin/main:$path" 2>$null
        if ($LASTEXITCODE -eq 0 -and $content) { return ($content -join "`n") }
    } finally { Pop-Location }
    return $null
}

$text = Read-FromMain $rel
$source = 'origin/main'
if (-not $text) {
    $local = Join-Path $root $rel
    if (-not (Test-Path $local)) { Write-Host "Skill '$Skill' does not exist." -ForegroundColor Red; exit 2 }
    $text = Get-Content $local -Raw -Encoding UTF8
    $source = 'local copy (skill is not on main yet)'
}

$adminsText = Read-FromMain '.github/skill-admins.txt'
if (-not $adminsText) {
    $f = Join-Path $root '.github/skill-admins.txt'
    if (Test-Path $f) { $adminsText = Get-Content $f -Raw -Encoding UTF8 }
}
$admins = @()
if ($adminsText) {
    $admins = @($adminsText -split "`r?`n" | ForEach-Object { $_.Trim().TrimStart('@') } | Where-Object { $_ -and -not $_.StartsWith('#') })
}

$ownerName = if ($text -match '(?m)^\s+owner\s*:\s*(.+?)\s*$') { $Matches[1].Trim('"', "'") } else { $null }
$ownerGh = if ($text -match '(?m)^\s+owner_github\s*:\s*@?(\S+)') { $Matches[1] } else { $null }

$me = $null
try { $me = (gh api user --jq .login 2>$null) } catch {}
if (-not $me) { $me = (git config user.name) }
$isAdmin = [bool]($me -and ($admins | Where-Object { $_ -ieq $me }))

Write-Host "Skill: $Skill"
Write-Host "Owner: $ownerName (@$ownerGh)   [read from: $source]"
Write-Host "You:   $me$(if ($isAdmin) { ' (admin)' })"

if ($isAdmin) {
    Write-Host "RESULT: you are an admin. You may change this skill." -ForegroundColor Green
    if (-not $ownerGh) { Write-Host "Note: the skill has no owner yet. Set metadata.owner and metadata.owner_github in your change." -ForegroundColor Yellow }
    exit 0
}
if (-not $ownerGh) {
    Write-Host "RESULT: the skill has no owner, so only an admin may change it. Ask an admin to assign an owner." -ForegroundColor Yellow
    exit 4
}
if ($me -and $me -ieq $ownerGh) {
    Write-Host "RESULT: you are the owner. You may change it." -ForegroundColor Green
    exit 0
}
Write-Host "RESULT: you are NOT the owner. The PR guard will block a change from you. Ask @$ownerGh, or create a separate skill with a new name." -ForegroundColor Yellow
exit 3
