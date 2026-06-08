# M3 CI gate: build + run headless EIS selftests (no pyimpspec probe).
param(
    [string]$BuildDir = "$PSScriptRoot\..\build-mingw65-Debug",
    [switch]$Build,
    [switch]$Strict,
    [switch]$Ctest
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path "$PSScriptRoot\..").Path
$BuildDir = (Resolve-Path $BuildDir).Path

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

if ($Ctest) {
    Push-Location $BuildDir
    try {
        ctest -R "eis_(golden_json|cdc_ast|cdc_golden|circuit_graph|circuit_layout|impedance_core|element_registry|circuit_editor|fitting_circuit_preview|perform_fit)_selftest" --output-on-failure
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    } finally {
        Pop-Location
    }
    Write-Host "EIS CI gate (ctest) passed."
    exit 0
}

& "$PSScriptRoot\run_eis_selftests.ps1" -BuildDir $BuildDir -Strict:$Strict
exit $LASTEXITCODE
