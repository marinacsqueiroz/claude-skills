# Lists the skills in skills/ with their version and owner, read from each SKILL.md.
# Usage: .\scripts\list-skills.ps1
$root = Split-Path -Parent $PSScriptRoot

Get-ChildItem (Join-Path $root 'skills') -Directory | Sort-Object Name | ForEach-Object {
    $file = Join-Path $_.FullName 'SKILL.md'
    $text = if (Test-Path $file) { Get-Content $file -Raw -Encoding UTF8 } else { '' }
    $get = { param($re) if ($text -match $re) { $Matches[1].Trim().Trim('"', "'") } else { '' } }
    $desc = & $get '(?m)^description\s*:\s*(.+)$'
    [pscustomobject]@{
        Name        = $_.Name
        Version     = & $get '(?m)^\s+version\s*:\s*(.+)$'
        Owner       = & $get '(?m)^\s+owner\s*:\s*(.+)$'
        GitHub      = & $get '(?m)^\s+owner_github\s*:\s*@?(\S+)'
        Description = if ($desc.Length -gt 70) { $desc.Substring(0, 67) + '...' } else { $desc }
    }
} | Format-Table -AutoSize
