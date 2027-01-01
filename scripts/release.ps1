# MatchdaySiu release helper (Windows PowerShell 5.1+)
# Usage:  powershell -ExecutionPolicy Bypass -File scripts/release.ps1 -Version 0.1.4
# Requires: clean working tree on main, devecocli on PATH, GITHUB_TOKEN env var (or git credential helper).

param(
  [Parameter(Mandatory = $true)][string]$Version,
  [string]$NotesFile = ""
)

$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath (Resolve-Path (Join-Path $PSScriptRoot '..')).Path

function Invoke-Checked {
  param([string]$Exe, [string[]]$Arguments)
  & $Exe @Arguments
  if ($LASTEXITCODE -ne 0) {
    throw "$Exe $($Arguments -join ' ') failed with exit code $LASTEXITCODE"
  }
}

if ($Version -notmatch '^\d+\.\d+\.\d+$') {
  throw "Version must be semver x.y.z (got '$Version')"
}
$parts = $Version.Split('.')
$code = ([int]$parts[0] * 10000000) + 1000000 + ([int]$parts[1] * 10000) + ([int]$parts[2] * 1000)

$branch = ((git rev-parse --abbrev-ref HEAD) | Out-String).Trim()
if ($branch -ne 'main') {
  throw "Releases must be cut from 'main' (current: '$branch')"
}
if (((git status --porcelain) | Out-String).Trim().Length -gt 0) {
  throw "Working tree is not clean. Commit or stash changes before releasing."
}
git fetch origin
$localHead = ((git rev-parse HEAD) | Out-String).Trim()
$remoteHead = ((git rev-parse origin/main) | Out-String).Trim()
if ($localHead -ne $remoteHead) {
  throw "Local main is not in sync with origin/main. Pull or push first."
}

$date = Get-Date -Format 'yyyy-MM-dd'

function Set-FileText {
  param([string]$Path, [string]$Content)
  [System.IO.File]::WriteAllText((Join-Path (Get-Location) $Path), $Content, (New-Object System.Text.UTF8Encoding($false)))
}

$appJson = [System.IO.File]::ReadAllText((Join-Path (Get-Location) 'AppScope/app.json5'))
$appJson = $appJson -replace '"versionCode":\s*\d+', "`"versionCode`": $code"
$appJson = $appJson -replace '"versionName":\s*"[^"]+"', "`"versionName`": `"$Version`""
Set-FileText 'AppScope/app.json5' $appJson

$appInfo = [System.IO.File]::ReadAllText((Join-Path (Get-Location) 'entry/src/main/ets/common/AppInfo.ets'))
$appInfo = $appInfo -replace "APP_VERSION: string = '[^']+'", "APP_VERSION: string = '$Version'"
$appInfo = $appInfo -replace "APP_BUILD: string = '[^']+'", "APP_BUILD: string = '$code'"
Set-FileText 'entry/src/main/ets/common/AppInfo.ets' $appInfo

foreach ($readme in @('README.md', 'README_EN.md')) {
  $text = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $readme))
  $text = $text -replace 'Version-\d+\.\d+\.\d+-blue', "Version-$Version-blue"
  $text = $text -replace 'MatchdaySiu-v\d+\.\d+\.\d+-debug\.hap', "MatchdaySiu-v$Version-debug.hap"
  Set-FileText $readme $text
}

$changelogPath = Join-Path (Get-Location) 'CHANGELOG.md'
$changelog = [System.IO.File]::ReadAllText($changelogPath)
if ($changelog -notmatch '## \[Unreleased\]') {
  throw "CHANGELOG.md is missing the '## [Unreleased]' section"
}
$changelog = $changelog -replace '## \[Unreleased\]', "## [Unreleased]`n`n## [$Version] - $date"
Set-FileText 'CHANGELOG.md' $changelog

Write-Host "Building v$Version (versionCode $code)..."
Invoke-Checked 'devecocli' @('build')

$hapSource = Join-Path (Get-Location) 'entry/build/default/outputs/default/entry-default-signed.hap'
if (-not (Test-Path -LiteralPath $hapSource)) {
  throw "Signed HAP not found at $hapSource"
}
$assetName = "MatchdaySiu-v$Version-debug.hap"
$assetPath = Join-Path ([System.IO.Path]::GetTempPath()) $assetName
Copy-Item -LiteralPath $hapSource -Destination $assetPath -Force

# build-profile.json5 is temporarily modified by signing; never commit it.
$profileDirty = ((git diff --name-only -- build-profile.json5) | Out-String).Trim()
if ($profileDirty.Length -gt 0) {
  git checkout -- build-profile.json5
}

git add -A
Invoke-Checked 'git' @('commit', '-m', "chore: release v$Version")
Invoke-Checked 'git' @('tag', "v$Version")
Invoke-Checked 'git' @('push', 'origin', 'main')
Invoke-Checked 'git' @('push', 'origin', "v$Version")

$token = $env:GITHUB_TOKEN
if (-not $token) {
  $credInput = Join-Path ([System.IO.Path]::GetTempPath()) 'matchdaysiu_gc_in.txt'
  [System.IO.File]::WriteAllText($credInput, "protocol=https`nhost=github.com`n`n", (New-Object System.Text.UTF8Encoding($false)))
  $credOut = cmd /c "git credential fill < `"$credInput`""
  Remove-Item -LiteralPath $credInput -Force -ErrorAction SilentlyContinue
  foreach ($line in $credOut) {
    if ($line -like 'password=*') {
      $token = $line.Substring(9)
    }
  }
}
if (-not $token) {
  throw "No GitHub token found. Set GITHUB_TOKEN and re-run, or create the release manually."
}

$body = ""
if ($NotesFile -and (Test-Path -LiteralPath $NotesFile)) {
  $body = [System.IO.File]::ReadAllText((Resolve-Path -LiteralPath $NotesFile).Path)
} else {
  $lines = [System.IO.File]::ReadAllLines($changelogPath, [System.Text.Encoding]::UTF8)
  $capture = $false
  $picked = New-Object System.Collections.Generic.List[string]
  foreach ($line in $lines) {
    if ($line -match "^## \[$([regex]::Escape($Version))\]") {
      $capture = $true
      continue
    }
    if ($capture -and $line -match '^## \[') {
      break
    }
    if ($capture) {
      $picked.Add($line)
    }
  }
  $body = ($picked -join "`n").Trim()
  $body = $body + "`n`n### 附件`n- ``$assetName``：自动调试签名测试包，仅供体验；正式分发请自行在 DevEco Studio 配置签名构建`n- 完整记录见 [CHANGELOG.md](https://github.com/FakeCarinoS/MatchdaySiu/blob/main/CHANGELOG.md)`n"
}

$headers = @{ Authorization = "token $token"; 'User-Agent' = 'matchdaysiu-release' }
$payload = @{
  tag_name = "v$Version"
  target_commitish = 'main'
  name = "v$Version - MatchdaySiu"
  body = $body
  draft = $false
  prerelease = $false
} | ConvertTo-Json -Depth 4

$release = Invoke-RestMethod -Method Post -Uri 'https://api.github.com/repos/FakeCarinoS/MatchdaySiu/releases' -Headers $headers -Body ([System.Text.Encoding]::UTF8.GetBytes($payload)) -ContentType 'application/json; charset=utf-8'
Write-Host "Release created: $($release.html_url)"

$uploadUrl = "https://uploads.github.com/repos/FakeCarinoS/MatchdaySiu/releases/$($release.id)/assets?name=$assetName"
$uploadOutput = & curl.exe -s -X POST -H "Authorization: token $token" -H 'Content-Type: application/vnd.harmonyos.package' --data-binary "@$assetPath" $uploadUrl
if ($LASTEXITCODE -ne 0) {
  throw "Asset upload failed (curl exit $LASTEXITCODE). Upload $assetPath manually. Response: $uploadOutput"
}
Remove-Item -LiteralPath $assetPath -Force -ErrorAction SilentlyContinue
Write-Host "Asset uploaded: $assetName"
Write-Host "Done: $($release.html_url)"
