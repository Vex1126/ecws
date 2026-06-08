# Run EIS module selftests (M3 CI gate). Does not rebuild unless -Build.
param(
    [string]$BuildDir = "$PSScriptRoot\..\build-mingw65-Debug",
    [switch]$Build,
    [switch]$Strict
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path "$PSScriptRoot\..").Path
$BuildDir = (Resolve-Path $BuildDir).Path
$Bin = Join-Path $BuildDir "bin"

$env:EC_EIS_SKIP_PYIMPSPEC = "1"
$env:EC_EIS_GOLDEN_DIR = $RepoRoot

$targets = @(
    "eis_golden_json_selftest",
    "eis_cdc_ast_selftest",
    "eis_cdc_golden_selftest",
    "eis_circuit_layout_selftest",
    "eis_circuit_graph_selftest",
    "eis_impedance_core_selftest",
    "eis_element_registry_selftest",
    "eis_circuit_editor_selftest",
    "eis_fitting_circuit_preview_selftest",
    "eis_perform_fit_selftest"
)

if ($Build) {
    $t = $targets -join " "
    cmake --build $BuildDir --target $t
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

$failed = @()
foreach ($name in $targets) {
    $exe = Join-Path $Bin "$name.exe"
    if (-not (Test-Path -LiteralPath $exe)) {
        if ($Strict) {
            Write-Error "Missing $exe (use -Build or run run_eis_ci_gate.ps1 -Build)"
            exit 1
        }
        Write-Host "[skip] $name (not built)"
        continue
    }
    Write-Host "==> $name"
    & $exe
    if ($LASTEXITCODE -ne 0) { $failed += $name }
}

if ($failed.Count -gt 0) {
    Write-Error "Failed: $($failed -join ', ')"
    exit 1
}
Write-Host "All EIS selftests passed."
