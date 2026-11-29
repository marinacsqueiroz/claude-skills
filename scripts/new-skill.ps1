# Creates skills/<name>/SKILL.md from the template, with you as the owner.
# Usage:
#   .\scripts\new-skill.ps1 -Name my-skill -Owner "First Last"                       # owner_github from `gh api user`
#   .\scripts\new-skill.ps1 -Name my-skill -Owner "First Last" -OwnerGithub my-login
param(
    [Parameter(Mandatory)][string]$Name,
    [Parameter(Mandatory)][string]$Owner,
    [string]$OwnerGithub
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

if ($Name -notmatch '^[a-z0-9]+(-[a-z0-9]+)*$' -or $Name.Length -gt 64) {
    throw "Name '$Name' must be kebab-case (lowercase letters, digits, hyphens), at most 64 characters."
}
$dir = Join-Path $root "skills/$Name"
if (Test-Path $dir) { throw "skills/$Name already exists. To change it, check the owner first: .\scripts\check-owner.ps1 -Skill $Name" }

if (-not $OwnerGithub) {
    try { $OwnerGithub = (gh api user --jq .login 2>$null) } catch {}
    if (-not $OwnerGithub) { throw "Could not read your GitHub login with 'gh api user'. Run 'gh auth login' or pass -OwnerGithub <login>." }
}
$OwnerGithub = $OwnerGithub.Trim().TrimStart('@')

$content = @"
---
name: $Name
description: TODO What it does, in one sentence. Use this skill whenever TODO situations, even if the user only says "TODO casual phrase 1", "TODO casual phrase 2" or "TODO phrase in German".
metadata:
  version: 0.1.0
  owner: $Owner
  owner_github: $OwnerGithub
---

# TODO Skill title

TODO One or two sentences: the goal and who it is for.

## Prerequisites

- TODO Connector or skill it depends on, or "None"

## Workflow

### 1. TODO First step

TODO What to do and why.

### 2. TODO Second step

TODO What to do and why.

## Output format

TODO The exact structure of the output, if the format matters.

## Example

**Input:** TODO a realistic request
**Output:** TODO what a good answer looks like

## Edge cases

- TODO What to do when something is missing or ambiguous.
"@

New-Item -ItemType Directory -Force $dir | Out-Null
[IO.File]::WriteAllText((Join-Path $dir 'SKILL.md'), $content, (New-Object System.Text.UTF8Encoding($false)))

Write-Host "Created skills/$Name/SKILL.md (owner: $Owner, @$OwnerGithub)" -ForegroundColor Green
Write-Host "Next: fill in every TODO, then .\scripts\validate-skill.ps1 $Name and .\scripts\build.ps1 $Name"
