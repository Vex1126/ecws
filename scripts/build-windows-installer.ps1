# Build ec-host Windows offline installer (Qt IFW preferred, CPack NSIS fallback).
param(
    [string]$BuildDir = "build-mingw65-Release",
    [ValidateSet("Auto", "IFW", "NSIS")]
    [string]$Generator = "Auto"
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $RepoRoot

function Load-DotEnv([string]$Path) {
    if (-not (Test-Path $Path)) { return }
    Get-Content $Path | ForEach-Object {
        $line = $_.Trim()
        if ($line -eq "" -or $line.StartsWith("#")) { return }
        $idx = $line.IndexOf("=")
        if ($idx -lt 1) { return }
        $key = $line.Substring(0, $idx).Trim()
        $val = $line.Substring($idx + 1).Trim()
        if ($val -match '^["''](.*)["'']$') { $val = $Matches[1] }
        Set-Item -Path "Env:$key" -Value $val
    }
}

Load-DotEnv (Join-Path $RepoRoot ".local.env")

# Installer -BuildDir overrides .local.env PROJECT_BUILD so build.py and post-steps agree.
$env:PROJECT_BUILD = $BuildDir
$env:EC_HOST_LOCKED_ENV_KEYS = "PROJECT_BUILD;PH_METER_BUILD_TYPE"

if ($env:PATH_ADD) {
    $addPaths = ($env:PATH_ADD -split ";") | Where-Object { $_.Trim() -ne "" }
    if ($addPaths.Count -gt 0) {
        $env:PATH = ($addPaths -join ";") + ";" + $env:PATH
    }
}

function Find-CmakeExe {
    $cmd = Get-Command cmake -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    if ($env:PATH_ADD) {
        foreach ($dir in ($env:PATH_ADD -split ";")) {
            $candidate = Join-Path $dir.Trim() "cmake.exe"
            if (Test-Path $candidate) { return $candidate }
        }
    }
    $hits = Get-ChildItem -Path "D:\Qt\Tools" -Filter "cmake.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($hits) { return $hits.FullName }
    throw "cmake not found. Add CMake to PATH_ADD in .local.env (see .local.env.example)."
}

if (-not $env:CMAKE_PREFIX_PATH) {
    $env:CMAKE_PREFIX_PATH = "D:/Qt/6.5.3/mingw_64"
}

$env:PH_METER_BUILD_TYPE = "Release"
$CmakeExe = Find-CmakeExe
$CpackExe = Join-Path (Split-Path $CmakeExe -Parent) "cpack.exe"
if (-not (Test-Path $CpackExe)) {
    $CpackExe = "cpack"
}

Write-Host "[installer] repo=$RepoRoot build_dir=$BuildDir generator=$Generator cmake=$CmakeExe"

& python (Join-Path $RepoRoot "scripts\build.py")
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$BuildPath = Join-Path $RepoRoot $BuildDir
& $CmakeExe --build $BuildPath --target deploy_platform_db_seed
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $CmakeExe --build $BuildPath --target ec_host_app_icon
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $CmakeExe --build $BuildPath --target stage-windows-installer
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$SeedDb = Join-Path $BuildPath "bin\config\seed\platform.db"
if (-not (Test-Path $SeedDb)) {
    Write-Error "Missing L1 seed database: $SeedDb (required for installed app UI bootstrap)"
}

if (-not (Test-Path (Join-Path $RepoRoot "logo.png")) -and -not (Test-Path (Join-Path $RepoRoot "logo.jpg"))) {
    Write-Error "Missing application icon source: logo.png or logo.jpg (required for installer icon)"
}

$StagedIco = Join-Path $BuildPath "bin\app.ico"
if (-not (Test-Path $StagedIco)) {
    Write-Error "Missing app.ico in build output: $StagedIco (rebuild ec_host_app_icon)"
}

# Sync IFW config version from brand-config.json
$BrandPath = Join-Path $RepoRoot "config\brand-config.json"
$ConfigXml = Join-Path $RepoRoot "installer\config\config.xml"
if ((Test-Path $BrandPath) -and (Test-Path $ConfigXml)) {
    $brand = Get-Content $BrandPath -Raw | ConvertFrom-Json
    $ver = ($brand.app.version -replace '^V', '').Trim()
    $name = $brand.app.name
    $company = $brand.app.company
    $xml = Get-Content $ConfigXml -Raw -Encoding UTF8
    $xml = $xml -replace '(?<=<Version>)[^<]+(?=</Version>)', $ver
    $xml = $xml -replace '(?<=<Name>)[^<]+(?=</Name>)', $name
    $xml = $xml -replace '(?<=<Publisher>)[^<]+(?=</Publisher>)', $company
    [System.IO.File]::WriteAllText($ConfigXml, $xml, [System.Text.UTF8Encoding]::new($false))
}

$DistDir = Join-Path $RepoRoot "dist"
New-Item -ItemType Directory -Force -Path $DistDir | Out-Null

function Find-BinaryCreator {
    if ($env:QTIFW_DIR) {
        $p = Join-Path $env:QTIFW_DIR "bin\binarycreator.exe"
        if (Test-Path $p) { return $p }
    }
    $cmd = Get-Command binarycreator -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $hits = Get-ChildItem -Path "D:\Qt\Tools" -Filter "binarycreator.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($hits) { return $hits.FullName }
    return $null
}

$useIfw = $false
if ($Generator -eq "IFW" -or $Generator -eq "Auto") {
    $bc = Find-BinaryCreator
    if ($bc) {
        $useIfw = $true
        $ver = "3.2.1"
        if (Test-Path $BrandPath) {
            $ver = ((Get-Content $BrandPath -Raw | ConvertFrom-Json).app.version -replace '^V', '').Trim()
        }
        $OutExe = Join-Path $DistDir "ec-host-$ver-win64-offline.exe"
        Write-Host "[installer] Qt IFW: $bc -> $OutExe"
        & $bc --offline-only `
            -c (Join-Path $RepoRoot "installer\config\config.xml") `
            -p (Join-Path $RepoRoot "installer\packages") `
            $OutExe
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        Write-Host "[installer] OK: $OutExe"
        exit 0
    }
    if ($Generator -eq "IFW") {
        Write-Error "Qt Installer Framework (binarycreator) not found. Set QTIFW_DIR or install IFW."
    }
    Write-Host "[installer] IFW not found, falling back to CPack NSIS"
}

$ver = "3.2.1"
if (Test-Path $BrandPath) {
    $ver = ((Get-Content $BrandPath -Raw | ConvertFrom-Json).app.version -replace '^V', '').Trim()
}
$OutExe = Join-Path $DistDir "ec-host-$ver-win64.exe"
$StagedExe = Join-Path $BuildPath "_CPack_Packages\win64\NSIS\ec-host-$ver-win64.exe"

if (Test-Path $OutExe) {
    Write-Host "[installer] removing previous package: $OutExe"
    Remove-Item $OutExe -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 300
}
New-Item -ItemType Directory -Force -Path $DistDir | Out-Null
$DistPrefix = ($DistDir -replace '\\', '/') + '/'

Push-Location $BuildPath
try {
    Write-Host "[installer] CPack NSIS -> $OutExe"
    & $CpackExe -G NSIS -C Release `
        -D "CPACK_PACKAGE_FILE_NAME=ec-host-$ver-win64" `
        -D "CPACK_OUTPUT_FILE_PREFIX=$DistPrefix"
    if ($LASTEXITCODE -ne 0 -and (Test-Path $StagedExe)) {
        Write-Host "[installer] WARN: CPack copy failed; fallback copy from $StagedExe"
        Copy-Item -Path $StagedExe -Destination $OutExe -Force
        if (Test-Path $OutExe) { $LASTEXITCODE = 0 }
    }
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
finally {
    Pop-Location
}

if (-not (Test-Path $OutExe)) {
    Write-Error "Installer not found: $OutExe (staged: $StagedExe)"
}

Write-Host "[installer] OK: $OutExe"
