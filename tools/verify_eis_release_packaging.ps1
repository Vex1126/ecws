# Release packaging verification for EIS circuit editor (C++ impedance, no Python runtime).
# Usage:
#   powershell -File tools/verify_eis_release_packaging.ps1 -Fast        # ~1-3 min (selftests only)
#   powershell -File tools/verify_eis_release_packaging.ps1 -FullDeploy # 10+ min first time (eis+eisplugin)
param(
    [string]$RepoRoot = (Split-Path -Parent $PSScriptRoot),
    [string]$BuildDir = "",
    [switch]$SkipConfigure,
    [switch]$Fast,
    [switch]$FullDeploy
)

if (-not $Fast -and -not $FullDeploy) { $Fast = $true }

if ($Env:PATH_ADD) {
    $Env:PATH = $Env:PATH_ADD + ";" + $Env:PATH
} elseif (Test-Path (Join-Path $RepoRoot ".local.env")) {
    Get-Content (Join-Path $RepoRoot ".local.env") | ForEach-Object {
        if ($_ -match '^PATH_ADD=(.+)$') { $Env:PATH = $Matches[1] + ";" + $Env:PATH }
        if ($_ -match '^CMAKE_PREFIX_PATH=(.+)$') { $Env:CMAKE_PREFIX_PATH = $Matches[1] }
    }
}
if (-not $Env:CMAKE_PREFIX_PATH) { $Env:CMAKE_PREFIX_PATH = "D:/Qt/6.5.3/mingw_64" }

if (-not $BuildDir) { $BuildDir = Join-Path $RepoRoot "build-mingw65-Release" }
$Bin = Join-Path $BuildDir "bin"
$EisDeploy = Join-Path $Bin "ec\EIS"

function Require-File($path, $label) {
    if (-not (Test-Path $path)) {
        Write-Error "Missing $label : $path"
        exit 1
    }
    Write-Host "[OK] $label"
}

Write-Host "=== EIS Release packaging verify ==="
Write-Host "Mode: $(if ($FullDeploy) { 'FullDeploy (eis+eisplugin+tests)' } else { 'Fast (selftests only)' })"
Write-Host "BuildDir: $BuildDir"

if (-not $SkipConfigure) {
    Write-Host "Configuring Release..."
    & cmake -G Ninja -S $RepoRoot -B $BuildDir `
        -DCMAKE_BUILD_TYPE=Release `
        -DCMAKE_PREFIX_PATH=$Env:CMAKE_PREFIX_PATH
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    Write-Host "[OK] Configure done (see cmake output for MS_EIS_FORCE_CPP_IMPEDANCE message)"
}

if ($FullDeploy) {
    Write-Host "Building eis + eisplugin + selftests (first run may take 10-20 min)..."
    & cmake --build $BuildDir --parallel 4 --target eis eisplugin `
        eis_circuit_editor_selftest eis_impedance_core_selftest eis_golden_json_selftest
} else {
    Write-Host "Building eis_release_packaging_verify (selftests only, typically 1-3 min)..."
    & cmake --build $BuildDir --parallel 4 --target eis_release_packaging_verify
}
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Write-Host "[OK] Build finished"

if ($FullDeploy) {
    Write-Host "`n--- Deploy layout ---"
    Require-File (Join-Path $Bin "libeis.dll") "libeis.dll (bin)"
    Require-File (Join-Path $EisDeploy "eisplugin.dll") "eisplugin.dll"
    Require-File (Join-Path $EisDeploy "libeis.dll") "libeis.dll (ec/EIS)"
    Require-File (Join-Path $EisDeploy "qmldir") "qmldir"
    $bridgeBin = Join-Path $Bin "scripts\eis_pyimpspec_bridge.py"
    $bridgeMod = Join-Path $EisDeploy "scripts\eis_pyimpspec_bridge.py"
    if ((Test-Path $bridgeBin) -or (Test-Path $bridgeMod)) {
        Write-Host "[WARN] pyimpspec script deployed (Release default OFF)"
    } else {
        Write-Host "[OK] pyimpspec script not deployed"
    }
}

Write-Host "`n--- Runtime tests (no EC_EIS_SKIP_PYIMPSPEC) ---"
Remove-Item Env:EC_EIS_SKIP_PYIMPSPEC -ErrorAction SilentlyContinue
Remove-Item Env:EC_EIS_FORCE_CPP_IMPEDANCE -ErrorAction SilentlyContinue
$Env:EC_EIS_GOLDEN_DIR = $RepoRoot

foreach ($exe in @(
    "eis_circuit_editor_selftest.exe",
    "eis_impedance_core_selftest.exe",
    "eis_golden_json_selftest.exe"
)) {
    $path = Join-Path $Bin $exe
    Require-File $path $exe
    Write-Host "Running $exe ..."
    & $path 2>&1 | Select-String "release-packaging|OK|FAIL|error" -CaseSensitive:$false
    if ($LASTEXITCODE -ne 0) {
        Write-Error "$exe failed exit $LASTEXITCODE"
        exit 1
    }
}

Write-Host "`n=== Release packaging verification PASSED ==="
