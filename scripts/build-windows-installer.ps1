# Build ec-host Windows installer (Qt IFW preferred, CPack NSIS fallback).
#
# Usage:
#   powershell -File scripts/build-windows-installer.ps1
#   powershell -File scripts/build-windows-installer.ps1 -BuildDir build-mingw65-Release -Generator NSIS
#
# Environment:
#   CMAKE_PREFIX_PATH  Qt 6.5+ root (e.g. D:/Qt/6.5.3/mingw_64)
#   QTIFW_DIR          Qt Installer Framework root (optional; auto-detected)
#   PATH_ADD           Extra PATH entries (optional; reads .local.env if present)

param(
    [string]$RepoRoot = (Split-Path -Parent $PSScriptRoot),
    [string]$BuildDir = "",
    [ValidateSet("IFW", "NSIS", "Auto")]
    [string]$Generator = "Auto",
    [switch]$SkipConfigure,
    [switch]$SkipBuild,
    [int]$Jobs = 0
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Read-LocalEnv {
    param([string]$Root)
    $envFile = Join-Path $Root ".local.env"
    if (-not (Test-Path $envFile)) { return }
    Get-Content $envFile | ForEach-Object {
        if ($_ -match '^\s*#') { return }
        if ($_ -match '^PATH_ADD=(.+)$') {
            $Env:PATH = $Matches[1] + ";" + $Env:PATH
        }
        if ($_ -match '^CMAKE_PREFIX_PATH=(.+)$') {
            $Env:CMAKE_PREFIX_PATH = $Matches[1]
        }
        if ($_ -match '^QTIFW_DIR=(.+)$') {
            $Env:QTIFW_DIR = $Matches[1]
        }
    }
}

function Read-BrandConfig {
    param([string]$Path)
    $json = Get-Content $Path -Raw -Encoding UTF8 | ConvertFrom-Json
    $version = [string]$json.app.version
    if ($version -match '^V(.+)$') { $version = $Matches[1] }
    return @{
        Name = [string]$json.app.name
        Company = [string]$json.app.company
        Version = $version
    }
}

function Update-IfwMetadata {
    param(
        [string]$InstallerRoot,
        [hashtable]$Brand
    )
    $configXml = Join-Path $InstallerRoot "config\config.xml"
    $packageXml = Join-Path $InstallerRoot "packages\com.mshost.core\meta\package.xml"
    $today = (Get-Date).ToString("yyyy-MM-dd")

    $config = [xml](Get-Content $configXml -Encoding UTF8)
    $config.Installer.Name = $Brand.Name
    $config.Installer.Version = $Brand.Version
    $config.Installer.Title = "$($Brand.Name) 安装程序"
    $config.Installer.Publisher = $Brand.Company
    $config.Save($configXml)

    $pkg = [xml](Get-Content $packageXml -Encoding UTF8)
    $pkg.Package.DisplayName = $Brand.Name
    $pkg.Package.Version = $Brand.Version
    $pkg.Package.ReleaseDate = $today
    $pkg.Save($packageXml)
}

function Find-BinaryCreator {
    $candidates = @()
    if ($Env:QTIFW_DIR) {
        $candidates += Join-Path $Env:QTIFW_DIR "bin\binarycreator.exe"
    }
    $qtTools = @("D:\Qt\Tools", "C:\Qt\Tools")
    foreach ($root in $qtTools) {
        if (-not (Test-Path $root)) { continue }
        $candidates += Get-ChildItem -Path $root -Directory -Filter "QtInstallerFramework*" -ErrorAction SilentlyContinue |
            ForEach-Object { Join-Path $_.FullName "bin\binarycreator.exe" }
    }
    foreach ($path in $candidates) {
        if ($path -and (Test-Path $path)) { return $path }
    }
    return $null
}

function Find-Makensis {
    if (Get-Command makensis -ErrorAction SilentlyContinue) {
        return (Get-Command makensis).Source
    }
    $candidates = @(
        "C:\Program Files (x86)\NSIS\makensis.exe",
        "C:\Program Files\NSIS\makensis.exe"
    )
    foreach ($path in $candidates) {
        if (Test-Path $path) { return $path }
    }
    return $null
}

function Require-File {
    param([string]$Path, [string]$Label)
    if (-not (Test-Path $Path)) {
        throw "Missing $Label : $Path"
    }
}

Read-LocalEnv -Root $RepoRoot

if (-not $BuildDir) {
    $BuildDir = Join-Path $RepoRoot "build-mingw65-Release"
}
if (-not $Env:CMAKE_PREFIX_PATH) {
    $Env:CMAKE_PREFIX_PATH = "D:/Qt/6.5.3/mingw_64"
}
if ($Jobs -le 0) {
    $Jobs = [Math]::Max(1, [Environment]::ProcessorCount)
}

$brandPath = Join-Path $RepoRoot "config\brand-config.json"
Require-File $brandPath "brand-config.json"
$brand = Read-BrandConfig -Path $brandPath

$installerRoot = Join-Path $RepoRoot "installer"
$pkgDataDir = Join-Path $installerRoot "packages\com.mshost.core\data"
$distDir = Join-Path $RepoRoot "dist"
New-Item -ItemType Directory -Force -Path $distDir | Out-Null

Update-IfwMetadata -InstallerRoot $installerRoot -Brand $brand

Write-Host "=== ec-host Windows installer ==="
Write-Host "App: $($brand.Name) $($brand.Version)"
Write-Host "BuildDir: $BuildDir"
Write-Host "Generator: $Generator"

if (-not $SkipConfigure) {
    Write-Host "Configuring Release..."
    & cmake -G Ninja -S $RepoRoot -B $BuildDir `
        -DCMAKE_BUILD_TYPE=Release `
        -DCMAKE_PREFIX_PATH=$Env:CMAKE_PREFIX_PATH
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

if (-not $SkipBuild) {
    Write-Host "Building daemon target..."
    & cmake --build $BuildDir --parallel $Jobs --target daemon
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    Write-Host "Staging installer payload..."
    & cmake --build $BuildDir --target stage-windows-installer
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

$daemonExe = if ($Env:EC_HOST_DAEMON_EXE_NAME) { $Env:EC_HOST_DAEMON_EXE_NAME } else { "ecws-daemon" }
Require-File (Join-Path $pkgDataDir "$daemonExe.exe") "staged daemon executable"

$useIfw = $false
$useNsis = $false
switch ($Generator) {
    "IFW" { $useIfw = $true }
    "NSIS" { $useNsis = $true }
    default {
        if (Find-BinaryCreator) { $useIfw = $true }
        elseif (Find-Makensis) { $useNsis = $true }
        else { $useIfw = $true }
    }
}

$artifact = ""

if ($useIfw) {
    $binaryCreator = Find-BinaryCreator
    if (-not $binaryCreator) {
        if ($Generator -eq "IFW") {
            throw "binarycreator.exe not found. Install Qt Installer Framework or set QTIFW_DIR."
        }
        Write-Warning "Qt IFW not found; falling back to CPack NSIS."
        $useNsis = $true
    } else {
        $offlineName = "ec-host-$($brand.Version)-win64-offline.exe"
        $offlinePath = Join-Path $distDir $offlineName
        Write-Host "Creating Qt IFW offline installer via $binaryCreator ..."
        & $binaryCreator `
            --offline-only `
            -c (Join-Path $installerRoot "config\config.xml") `
            -p (Join-Path $installerRoot "packages") `
            $offlinePath
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        $artifact = $offlinePath
    }
}

if ($useNsis -and -not $artifact) {
    $makensis = Find-Makensis
    if (-not $makensis -and $Generator -eq "NSIS") {
        throw "makensis.exe not found. Install NSIS or use -Generator IFW."
    }
    Write-Host "Creating CPack NSIS installer..."
    $stagePrefix = Join-Path $BuildDir "package-stage"
    if (Test-Path $stagePrefix) {
        Remove-Item -Recurse -Force $stagePrefix
    }
    & cmake --install $BuildDir --prefix $stagePrefix --component runtime
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    Push-Location $BuildDir
    try {
        & cpack -G NSIS -C Release
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    } finally {
        Pop-Location
    }

    $cpackArtifacts = Get-ChildItem -Path $BuildDir -Filter "ec-host-*.exe" |
        Sort-Object LastWriteTime -Descending
    if (-not $cpackArtifacts) {
        $cpackArtifacts = Get-ChildItem -Path $BuildDir -Filter "*.exe" |
            Where-Object { $_.Name -match "电化学|ec-host" } |
            Sort-Object LastWriteTime -Descending
    }
    if (-not $cpackArtifacts) {
        throw "CPack did not produce an NSIS installer exe in $BuildDir"
    }
    $artifact = $cpackArtifacts[0].FullName
    $dest = Join-Path $distDir $cpackArtifacts[0].Name
    Copy-Item -Force $artifact $dest
    $artifact = $dest
}

Write-Host ""
Write-Host "=== Installer ready ==="
Write-Host $artifact
Get-Item $artifact | Format-List Name, Length, LastWriteTime
