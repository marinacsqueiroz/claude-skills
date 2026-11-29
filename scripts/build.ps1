# Builds dist/<skill>.zip, ready to upload in Claude -> Settings -> Capabilities -> Skills.
# Usage:
#   .\scripts\build.ps1              # all skills
#   .\scripts\build.ps1 teste        # one skill
# Text files get the repo placeholders ({{REPO_URL}}, {{REPO_SLUG}}, {{REPO_NAME}}) replaced with
# the values in skills-repo.json, so the installed skill points at the right repository.
param([string[]]$Skill)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

. (Join-Path $PSScriptRoot 'repo-config.ps1')
$values = Get-RepoPlaceholders
Write-Host "Repo: $($values['{{REPO_URL}}'])  (from skills-repo.json)"
$utf8 = New-Object System.Text.UTF8Encoding($false)

$root = Split-Path -Parent $PSScriptRoot
$skillsDir = Join-Path $root 'skills'
$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Force $dist | Out-Null

if (-not $Skill) { $Skill = Get-ChildItem $skillsDir -Directory | ForEach-Object Name }

foreach ($name in $Skill) {
    $src = Join-Path $skillsDir $name
    if (-not (Test-Path (Join-Path $src 'SKILL.md'))) { throw "skills/$name has no SKILL.md" }

    & (Join-Path $PSScriptRoot 'validate-skill.ps1') $name
    if ($LASTEXITCODE -ne 0) { throw "skills/$name has validation errors; fix them before building the zip." }

    $zipPath = Join-Path $dist "$name.zip"
    if (Test-Path $zipPath) { Remove-Item $zipPath }

    # Entries use "/" and keep the skill folder at the root: <name>/SKILL.md
    $zip = [IO.Compression.ZipFile]::Open($zipPath, 'Create')
    try {
        Get-ChildItem $src -Recurse -File |
            Where-Object { $_.FullName -notmatch '[\\/]\.claude[\\/]' -and $_.Extension -notin '.zip', '.skill' } |
            ForEach-Object {
                $rel = $_.FullName.Substring($src.Length).TrimStart('\', '/').Replace('\', '/')
                if ($_.Extension.ToLower() -in $script:TextSuffixes) {
                    $text = Expand-RepoPlaceholders ([IO.File]::ReadAllText($_.FullName, $utf8)) $values
                    $entry = $zip.CreateEntry("$name/$rel")
                    $w = New-Object IO.StreamWriter($entry.Open(), $utf8)
                    try { $w.Write($text) } finally { $w.Dispose() }
                } else {
                    [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $_.FullName, "$name/$rel")
                }
            }
    } finally { $zip.Dispose() }
    Write-Host "OK  $zipPath"

    # The same zip with the .skill extension: when sent in a Claude chat, its file card shows a
    # "Save skill" button that installs or updates the skill in one click (if the organization allows it).
    $skillFile = Join-Path $dist "$name.skill"
    Copy-Item $zipPath $skillFile -Force
    Write-Host "OK  $skillFile"
}
