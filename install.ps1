[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

# Maintainers update these two values before creating a release tag.
$repository = 'Fragile-Heart/AI-Practice-Exploration'
$version = 'v0.1.0'

if ($repository -eq 'YOUR_ORG/ai-coding-standard') {
    throw 'Configure the GitHub repository in install.ps1 before publishing this release.'
}

$targetRoot = (Get-Location).Path
$projectName = (Get-Item -LiteralPath $targetRoot).Name
$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('ai-coding-standard-' + [guid]::NewGuid().ToString('N'))
$archivePath = Join-Path $tempRoot 'standard.zip'
$extractPath = Join-Path $tempRoot 'extracted'
$archiveUrl = "https://github.com/$repository/archive/refs/tags/$version.zip"
$actionsPerformed = $false

$templateFiles = @(
    'README.md',
    'AGENTS.md',
    'doc/OVERVIEW.md',
    'doc/DESIGN.md',
    'doc/CONVENTIONS.md',
    'doc/PLAN.md',
    'doc/changes/CHANGE_TEMPLATE.md',
    'doc/decisions/ADR_TEMPLATE.md'
)

try {
    New-Item -ItemType Directory -Force -Path $tempRoot | Out-Null
    Write-Output "Downloading AI coding standard $version"
    Invoke-WebRequest -UseBasicParsing -Uri $archiveUrl -OutFile $archivePath
    Expand-Archive -LiteralPath $archivePath -DestinationPath $extractPath -Force

    $sourceRoot = Get-ChildItem -LiteralPath $extractPath -Directory | Select-Object -First 1
    if (-not $sourceRoot) {
        throw 'The downloaded GitHub archive is empty.'
    }

    foreach ($relativePath in $templateFiles) {
        $sourceRelativePath = if ($relativePath -eq 'AGENTS.md') { 'doc/AGENTS_TEMPLATE.md' } else { $relativePath }
        $sourcePath = Join-Path $sourceRoot.FullName $sourceRelativePath
        $destinationPath = Join-Path $targetRoot $relativePath

        if (-not (Test-Path -LiteralPath $sourcePath)) {
            throw "Template file does not exist in the downloaded version: $sourceRelativePath"
        }

        if ((Test-Path -LiteralPath $destinationPath) -and -not $Force) {
            Write-Output "Skipped existing $relativePath"
            continue
        }

        if ($PSCmdlet.ShouldProcess($destinationPath, 'Install AI coding standard file')) {
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destinationPath) | Out-Null
            $content = Get-Content -LiteralPath $sourcePath -Raw -Encoding UTF8
            $content = $content.Replace('[项目名称]', $projectName)
            $content = $content.Replace('[项目或功能名称]', $projectName)
            $content = $content.Replace('[项目或功能范围]', $projectName)
            $content = $content.Replace('[仓库或项目名称]', $projectName)
            Set-Content -LiteralPath $destinationPath -Value $content -Encoding UTF8
            $actionsPerformed = $true
            Write-Output "Installed $relativePath"
        }
    }

    $manifestPath = Join-Path $targetRoot 'doc/ai-coding-standard.json'
    if ((Test-Path -LiteralPath $manifestPath) -and -not $Force) {
        Write-Output 'Skipped existing doc/ai-coding-standard.json'
    } elseif ($PSCmdlet.ShouldProcess($manifestPath, 'Write AI coding standard manifest')) {
        $manifest = [ordered]@{
            standard = 'ai-coding-project-docs'
            version = $version
            projectName = $projectName
            installedAtUtc = (Get-Date).ToUniversalTime().ToString('o')
        }
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $manifestPath) | Out-Null
        $manifest | ConvertTo-Json | Set-Content -LiteralPath $manifestPath -Encoding UTF8
        $actionsPerformed = $true
        Write-Output 'Installed doc/ai-coding-standard.json'
    }

    if ($actionsPerformed) {
        Write-Output "AI coding standard installed at $targetRoot"
    } elseif ($WhatIfPreference) {
        Write-Output "WhatIf preview completed for $targetRoot"
    } else {
        Write-Output "AI coding standard is already present at $targetRoot"
    }
}
finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
}
