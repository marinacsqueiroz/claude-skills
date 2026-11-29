# Shared helpers: reads skills-repo.json (repo root) and expands the repo placeholders.
# Dot-source it:  . (Join-Path $PSScriptRoot 'repo-config.ps1')
#
# Placeholders used in skill files, replaced when the zip is built:
#   {{REPO_URL}}  -> https://github.com/<owner>/<repo>
#   {{REPO_SLUG}} -> <owner>/<repo>
#   {{REPO_NAME}} -> <repo>
# Write {{!REPO_URL}} to get a literal {{REPO_URL}} in the zip (for text that explains them).
# To point the skills at another repository, change skills-repo.json only.

$script:TextSuffixes = '.md', '.txt', '.json', '.yml', '.yaml', '.py', '.ps1', '.sh', '.html', '.htm',
                       '.css', '.js', '.csv', '.sql', '.toml', '.xml', '.svg'

function Get-RepoPlaceholders {
    $cfgPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'skills-repo.json'
    if (-not (Test-Path $cfgPath)) { throw "skills-repo.json not found at the repo root." }
    $cfg = Get-Content $cfgPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $owner = "$($cfg.owner)".Trim(); $repo = "$($cfg.repo)".Trim()
    if (-not $owner -or -not $repo) { throw "skills-repo.json needs non-empty 'owner' and 'repo'." }
    [ordered]@{
        '{{REPO_URL}}'  = "https://github.com/$owner/$repo"
        '{{REPO_SLUG}}' = "$owner/$repo"
        '{{REPO_NAME}}' = $repo
    }
}

function Expand-RepoPlaceholders([string]$Text, $Values) {
    foreach ($k in $Values.Keys) { $Text = $Text.Replace($k, $Values[$k]) }
    # {{!NAME}} is the escaped form: it ends up in the zip as a literal {{NAME}}.
    return $Text.Replace('{{!', '{{')
}
