# Create a new TIL note:  ./new.ps1 <topic> "<title>"
# Topics: agents, rag, voice-ai, llmops, python, cloud, dsa
param(
  [Parameter(Mandatory = $true)]
  [ValidateSet('agents', 'rag', 'voice-ai', 'llmops', 'python', 'cloud', 'dsa')]
  [string]$Topic,
  [Parameter(Mandatory = $true)][string]$Title
)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

$utf8 = New-Object System.Text.UTF8Encoding($false)
$marker = '<!-- notes:start -->'
# Only the marker on a line of its own counts, so README text that mentions it is left alone
$markerLine = [regex]('(?m)^' + [regex]::Escape($marker) + '(?=[ \t]*\r?$)')
$readmePath = Join-Path $PSScriptRoot 'README.md'
$readme = [IO.File]::ReadAllText($readmePath, $utf8)
# Check before creating anything, so a broken README never leaves an orphan note
if (-not $markerLine.IsMatch($readme)) {
  throw "README.md has no line that is just '$marker'; no note was created. Restore the marker and rerun."
}

$date = Get-Date -Format 'yyyy-MM-dd'
$slug = ($Title.ToLower() -replace '[^a-z0-9]+', '-').Trim('-')
New-Item -ItemType Directory -Force $Topic | Out-Null
$path = "$Topic/$date-$slug.md"
if (Test-Path $path) { Write-Host "Already exists: $path"; exit 1 }

$body = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'TEMPLATE.md'), $utf8).Replace('{{TITLE}}', $Title).Replace('{{DATE}}', $date).Replace('{{TOPIC}}', $Topic)
[IO.File]::WriteAllText((Join-Path $PSScriptRoot $path), $body, $utf8)

# Add to the README list, newest first
$entry = "- $date - [$Title]($path) - ``$Topic``"
$readme = $markerLine.Replace($readme, { param($m) "$($m.Value)`n$entry" }, 1)
[IO.File]::WriteAllText($readmePath, $readme, $utf8)

Write-Host "Created $path. Fill it in, then:"
Write-Host "  git add -A; git commit -m `"TIL: $Title`"; git push"
