# Rebuild Ms.EIS (libeis + eisplugin). Stops processes that lock bin\Ms\EIS\*.dll
param(
    [string]$BuildDir = "$PSScriptRoot\..\build-mingw65-Debug"
)

$ErrorActionPreference = "Stop"
$BuildDir = (Resolve-Path $BuildDir).Path

function Add-ToolchainToPath {
    param([string]$CacheFile)
    $prepend = [System.Collections.Generic.List[string]]::new()
    $seen = @{}

    function Push-Dir([string]$Dir) {
        if (-not $Dir) { return }
        $p = $Dir.Trim()
        if (-not [System.IO.Path]::IsPathRooted($p)) { return }
        if (Test-Path -LiteralPath $p -PathType Leaf) {
            $p = Split-Path -Parent $p
        }
        if (-not (Test-Path -LiteralPath $p -PathType Container)) { return }
        $norm = [System.IO.Path]::GetFullPath($p).ToLowerInvariant()
        if ($seen.ContainsKey($norm)) { return }
        $seen[$norm] = $true
        $prepend.Add($p) | Out-Null
    }

    if (Test-Path -LiteralPath $CacheFile) {
        foreach ($line in Get-Content -LiteralPath $CacheFile) {
            if ($line -match '^(CMAKE_CXX_COMPILER|CMAKE_C_COMPILER|CMAKE_MAKE_PROGRAM|Qt6_DIR|Qt5_DIR):') {
                $val = ($line -split '=', 2)[1].Trim()
                if ($line -match '^Qt[56]_DIR:') {
                    Push-Dir (Join-Path (Split-Path -Parent (Split-Path -Parent $val)) 'bin')
                } else {
                    Push-Dir (Split-Path -Parent $val)
                }
            } elseif ($line -match '^CMAKE_PREFIX_PATH:') {
                $val = ($line -split '=', 2)[1].Trim()
                foreach ($prefix in $val -split ';') {
                    Push-Dir (Join-Path $prefix.Trim() 'bin')
                }
            }
        }
    }

    $toolsRoot = 'C:\Qt\Tools'
    if (Test-Path -LiteralPath $toolsRoot) {
        Get-ChildItem -LiteralPath $toolsRoot -Directory -Filter 'mingw*_64' |
            Sort-Object Name -Descending |
            ForEach-Object {
                Push-Dir (Join-Path $_.FullName 'bin')
            }
    }

    if ($prepend.Count -gt 0) {
        $env:PATH = ($prepend -join ';') + ';' + $env:PATH
        Write-Host "Prepended toolchain to PATH: $($prepend -join '; ')"
    }
}

Add-ToolchainToPath -CacheFile (Join-Path $BuildDir 'CMakeCache.txt')

$names = @("host-daemon", "primary-host", "ew_app", "spectrometer")
foreach ($n in $names) {
    Get-Process -Name $n -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
}

$eisObj = Join-Path $BuildDir "src\modules\eis\CMakeFiles\eis.dir"
if (Test-Path $eisObj) {
    Remove-Item -Recurse -Force $eisObj
    Write-Host "Removed $eisObj"
}

$eisPluginObj = Join-Path $BuildDir "src\modules\eis\CMakeFiles\eisplugin.dir"
if (Test-Path $eisPluginObj) {
    Remove-Item -Recurse -Force $eisPluginObj
    Write-Host "Removed $eisPluginObj"
}

Push-Location $BuildDir
try {
    cmake --build . --target eisplugin -j 1
    if ($LASTEXITCODE -ne 0) {
        Write-Error "cmake --build failed with exit code $LASTEXITCODE"
    }
    Write-Host "OK: eisplugin built. Deploy: bin\Ms\EIS\eisplugin.dll + libeis.dll"
} finally {
    Pop-Location
}
