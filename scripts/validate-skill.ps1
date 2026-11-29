# Validates one or more skills: frontmatter, name, description, owner, version, length and links.
# Usage:
#   .\scripts\validate-skill.ps1              # every skill
#   .\scripts\validate-skill.ps1 teste        # one or more skills
# Exit code: 0 = no errors (warnings are allowed), 1 = at least one error.
param([string[]]$Skill)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'repo-config.ps1')
$values = Get-RepoPlaceholders

$root = Split-Path -Parent $PSScriptRoot
$skillsDir = Join-Path $root 'skills'
if (-not $Skill) { $Skill = Get-ChildItem $skillsDir -Directory | ForEach-Object Name }

# Top-level keys accepted by the Claude skill upload. Anything custom goes under metadata:.
$allowedTop = 'name', 'description', 'license', 'allowed-tools', 'metadata', 'compatibility'
$knownPlaceholders = @($values.Keys)
$totalErrors = 0

foreach ($name in $Skill) {
    $errors = @(); $warnings = @()
    $dir = Join-Path $skillsDir $name
    $file = Join-Path $dir 'SKILL.md'

    if (-not (Test-Path $file)) {
        $errors += "skills/$name has no SKILL.md"
    } else {
        $lines = @(Get-Content $file -Encoding UTF8)
        $front = @()
        $closed = $false
        if ($lines.Count -eq 0 -or $lines[0].Trim() -ne '---') {
            $errors += 'SKILL.md must start with --- (frontmatter)'
        } else {
            for ($i = 1; $i -lt $lines.Count; $i++) {
                if ($lines[$i].Trim() -eq '---') { $closed = $true; $bodyStart = $i + 1; break }
                $front += $lines[$i]
            }
            if (-not $closed) { $errors += 'frontmatter is not closed with ---' }
        }

        if ($closed) {
            # top-level keys (lines that do not start with whitespace)
            $top = @{}
            foreach ($l in $front) {
                if ($l -match '^([A-Za-z0-9_-]+)\s*:\s*(.*)$') { $top[$Matches[1]] = $Matches[2].Trim() }
            }
            foreach ($k in $top.Keys) {
                if ($k -notin $allowedTop) { $errors += "top-level field '$k' is not allowed; move it under metadata:" }
            }

            # name
            $fmName = "$($top['name'])".Trim('"', "'")
            if (-not $fmName) { $errors += 'missing name field' }
            else {
                if ($fmName -ne $name) { $errors += "name '$fmName' differs from the folder name '$name'" }
                if ($fmName -notmatch '^[a-z0-9]+(-[a-z0-9]+)*$') { $errors += "name '$fmName' must be kebab-case (lowercase letters, digits, hyphens)" }
                if ($fmName.Length -gt 64) { $errors += "name is longer than 64 characters" }
            }

            # description (checked as it will be after the build replaces the placeholders)
            $desc = "$($top['description'])".Trim('"', "'")
            if (-not $desc) { $errors += 'missing description field' }
            else {
                $expanded = Expand-RepoPlaceholders $desc $values
                if ($expanded.Length -gt 1024) { $errors += "description is $($expanded.Length) characters after the build; the limit is 1024" }
                if ($expanded -match '[<>]') { $errors += 'description must not contain < or >' }
                if ($expanded.Length -lt 80) { $warnings += 'description is very short; say what the skill does AND when to use it, with trigger phrases' }
            }

            # metadata
            $meta = @{}
            $inMeta = $false
            foreach ($l in $front) {
                if ($l -match '^metadata\s*:') { $inMeta = $true; continue }
                if ($inMeta -and $l -match '^\S') { $inMeta = $false }
                if ($inMeta -and $l -match '^\s+([A-Za-z0-9_-]+)\s*:\s*(.*)$') { $meta[$Matches[1]] = $Matches[2].Trim().Trim('"', "'") }
            }
            if (-not $meta['version']) { $errors += 'missing metadata.version' }
            elseif ($meta['version'] -notmatch '^\d+\.\d+\.\d+$') { $errors += "metadata.version '$($meta['version'])' must look like 1.2.3" }
            if (-not $meta['owner']) { $errors += 'missing metadata.owner (one named person)' }
            if (-not $meta['owner_github']) { $errors += 'missing metadata.owner_github (the GitHub username the guard compares with the PR author)' }

            # length
            $bodyLines = $lines.Count - $bodyStart
            if ($bodyLines -gt 500) { $warnings += "SKILL.md body has $bodyLines lines; keep it under 500 and move long parts to references/" }
        }
    }

    if (Test-Path $dir) {
        $text = (Get-ChildItem $dir -Recurse -File -Include *.md | ForEach-Object { Get-Content $_.FullName -Raw -Encoding UTF8 }) -join "`n"

        # broken relative links to bundled files
        if (Test-Path $file) {
            $skillText = Get-Content $file -Raw -Encoding UTF8
            foreach ($m in [regex]::Matches($skillText, '\]\(((?:references|scripts|assets|templates|schema|examples)/[^)#\s]+)')) {
                if (-not (Test-Path (Join-Path $dir $m.Groups[1].Value))) { $errors += "broken link: $($m.Groups[1].Value)" }
            }
        }

        # placeholders the build would not replace
        foreach ($m in [regex]::Matches($text, '\{\{[A-Z_]+\}\}')) {
            if ($m.Value -notin $knownPlaceholders) { $warnings += "unknown placeholder $($m.Value); the build leaves it as is" }
        }

        # the repo URL written by hand instead of the placeholder
        if ($text -match [regex]::Escape($values['{{REPO_SLUG}}'])) {
            $warnings += "the repo '$($values['{{REPO_SLUG}}'])' is written by hand; use {{REPO_URL}}, {{REPO_SLUG}} or {{REPO_NAME}}"
        }

        # zips and possible secrets
        Get-ChildItem $dir -Recurse -File -Include *.zip, *.skill | ForEach-Object { $errors += "remove $($_.Name): zips are built into dist/, never committed" }
        $patterns = 'eyJ[A-Za-z0-9_-]{20,}\.', 'sk-[A-Za-z0-9]{20,}', 'sb_secret_', 'BEGIN (RSA|PRIVATE)'
        Get-ChildItem $dir -Recurse -File | Where-Object { $_.Length -lt 2MB } |
            Select-String -Pattern $patterns -ErrorAction SilentlyContinue |
            ForEach-Object { $errors += "possible secret in $($_.Path.Substring($dir.Length).TrimStart('\','/')):$($_.LineNumber)" }
    }

    $warnings | Select-Object -Unique | ForEach-Object { Write-Host "WARN   $name  $_" -ForegroundColor Yellow }
    $errors | ForEach-Object { Write-Host "ERROR  $name  $_" -ForegroundColor Red }
    if ($errors.Count -eq 0) { Write-Host "OK     $name" -ForegroundColor Green }
    $totalErrors += $errors.Count
}

if ($totalErrors -gt 0) { exit 1 }
exit 0
