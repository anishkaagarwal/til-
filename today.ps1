# Start today's daily log:  ./today.ps1
# Creates daily/<yyyy-MM-dd>.md from daily/TEMPLATE.md and links it in the README.
# Paste the morning Slack brief's items into it, then tick them off during the day.
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$utf8 = New-Object System.Text.UTF8Encoding($false)

$date = Get-Date -Format 'yyyy-MM-dd'
$path = "daily/$date.md"
if (Test-Path $path) { Write-Host "Already exists: $path"; exit 0 }

$marker = '<!-- daily:start -->'
# Only the marker on a line of its own counts, so README text that mentions it is left alone
$markerLine = [regex]('(?m)^' + [regex]::Escape($marker) + '(?=[ \t]*\r?$)')
$readmePath = Join-Path $PSScriptRoot 'README.md'
$readme = [IO.File]::ReadAllText($readmePath, $utf8)
# Check before creating anything, so a broken README never leaves an unlinked log
if (-not $markerLine.IsMatch($readme)) {
  throw "README.md has no line that is just '$marker'; no log was created. Restore the marker and rerun."
}

$body = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'daily/TEMPLATE.md'), $utf8).Replace('{{DATE}}', $date)
[IO.File]::WriteAllText((Join-Path $PSScriptRoot $path), $body, $utf8)

$entry = "- [$date]($path)"
$readme = $markerLine.Replace($readme, { param($m) "$($m.Value)`n$entry" }, 1)
[IO.File]::WriteAllText($readmePath, $readme, $utf8)

Write-Host "Created $path. Fill it from today's Slack brief, then:"
Write-Host "  git add -A; git commit -m `"Daily log $date`"; git push"
