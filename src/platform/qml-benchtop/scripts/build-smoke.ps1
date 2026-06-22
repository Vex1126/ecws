# D4: 工程构建冒烟 — 在仓库根目录执行，用于发现漏列 QML 文件、编译错误等
# 用法: pwsh -File scripts\build-smoke.ps1
# 可选: $env:CMAKE_PREFIX_PATH 指向 Qt6 安装前缀

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$buildDir = Join-Path $root "build"
if (-not (Test-Path $buildDir)) {
    New-Item -ItemType Directory -Path $buildDir | Out-Null
}

Write-Host "==> cmake configure (out-of-source: build/)"
& cmake -S $root -B $buildDir -DCMAKE_BUILD_TYPE=Release
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "==> cmake --build"
& cmake --build $buildDir --config Release
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$exe = Join-Path $buildDir "Release" "QMLExample.exe"
if (-not (Test-Path $exe)) {
    $exe = Join-Path $buildDir "QMLExample.exe"
}
if (Test-Path $exe) {
    Write-Host "==> OK: $exe"
} else {
    Write-Warning "Build OK but QMLExample.exe not found in expected paths (check generator layout)."
}
exit 0
