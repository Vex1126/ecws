# Verify staged/installed ec-host: bootstrap, UI window, admin login credentials.
param(
    [string]$InstallDir = "",
    [int]$WaitSeconds = 60,
    [string]$AdminUser = "admin",
    [string]$AdminPassword = "admin123"
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot

function Find-InstallDir {
    param([string]$Hint)
    if ($Hint -and (Test-Path (Join-Path $Hint "ecws-daemon.exe"))) { return (Resolve-Path $Hint).Path }
    $candidates = @(
        (Join-Path $RepoRoot "installer\packages\com.mshost.core\data"),
        (Join-Path $RepoRoot "build-mingw65-Release\bin"),
        (Join-Path $RepoRoot "build-mingw65-Debug\bin")
    )
    foreach ($c in $candidates) {
        if (Test-Path (Join-Path $c "ecws-daemon.exe")) { return (Resolve-Path $c).Path }
    }
    throw "ecws-daemon.exe not found; pass -InstallDir or run stage-windows-installer first"
}

function Test-PlatformAuth {
    param([string]$DbPath, [string]$User, [string]$Password)
    $authScript = Join-Path $RepoRoot "scripts\verify_platform_auth.py"
    $out = & python $authScript $DbPath $User $Password 2>&1
    if ($LASTEXITCODE -ne 0 -and -not $out) { throw "verify_platform_auth.py failed (exit $LASTEXITCODE)" }
    return ("$out").Trim()
}

function Stop-EcHostDaemons {
    Get-CimInstance Win32_Process -Filter "Name='ecws-daemon.exe'" -ErrorAction SilentlyContinue |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Start-Sleep -Seconds 1
    $locks = @(
        (Join-Path $env:TEMP "ecws_daemon.lock"),
        (Join-Path $env:LOCALAPPDATA "ecws_daemon.lock"),
        (Join-Path $env:APPDATA "ecws_daemon.lock")
    )
    foreach ($lock in $locks) {
        if (Test-Path $lock) { Remove-Item $lock -Force -ErrorAction SilentlyContinue }
    }
}

function Get-ProcessTreePids {
    param([int]$RootPid)
    $all = @(Get-CimInstance Win32_Process -Filter "ProcessId=$RootPid" -ErrorAction SilentlyContinue)
    $queue = @($RootPid)
    while ($queue.Count -gt 0) {
        $currentPid = $queue[0]
        $queue = $queue[1..($queue.Count - 1)]
        $kids = Get-CimInstance Win32_Process -Filter "ParentProcessId=$currentPid" -ErrorAction SilentlyContinue
        foreach ($k in $kids) {
            $all += $k
            $queue += $k.ProcessId
        }
    }
    return $all
}

function Get-VisibleTitlesForPids {
    param([int[]]$Pids)
    if ($Pids.Count -eq 0) { return @() }
    $pidSet = [System.Collections.Generic.HashSet[int]]::new()
    foreach ($p in $Pids) { [void]$pidSet.Add($p) }

    Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class WinEnumPid {
  public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc lpEnum, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr hWnd, StringBuilder sb, int max);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
  public static List<string> TitlesForPids(HashSet<int> pids) {
    var list = new List<string>();
    EnumWindows((h, _) => {
      if (!IsWindowVisible(h)) return true;
      uint pid;
      GetWindowThreadProcessId(h, out pid);
      if (!pids.Contains((int)pid)) return true;
      var sb = new StringBuilder(512);
      if (GetWindowText(h, sb, 512) > 0) list.Add(sb.ToString());
      return true;
    }, IntPtr.Zero);
    return list;
  }
}
"@ -ErrorAction SilentlyContinue | Out-Null

    return [WinEnumPid]::TitlesForPids($pidSet)
}

function Test-UiTitleMatch {
    param([string]$Title)
    if ($Title -match "文件资源管理器|File Explorer|Cursor|Chrome|PowerShell|Visual Studio") { return $false }
    return ($Title -match "登录|电化学|质谱|INESA|Welcome|Workstation|Electrochemical")
}

$appDir = Find-InstallDir -Hint $InstallDir
$daemon = Join-Path $appDir "ecws-daemon.exe"
$seedDb = Join-Path $appDir "config\seed\platform.db"

Write-Host "[verify] installDir=$appDir"

if (-not (Test-Path $seedDb)) { throw "Missing seed DB: $seedDb" }
$seedAuth = Test-PlatformAuth -DbPath $seedDb -User $AdminUser -Password $AdminPassword
Write-Host "[verify] seed platform.db auth ($AdminUser): $seedAuth"
if ($seedAuth -ne "OK") { throw "Seed DB does not accept $AdminUser / $AdminPassword" }

Stop-EcHostDaemons

$logOut = Join-Path $env:TEMP "ec-host-verify-out.log"
$logErr = Join-Path $env:TEMP "ec-host-verify-err.log"
Remove-Item $logOut, $logErr -ErrorAction SilentlyContinue

Write-Host "[verify] starting daemon (stderr: $logErr)"
$proc = Start-Process -FilePath $daemon -WorkingDirectory $appDir -ArgumentList "--showui" `
    -PassThru -RedirectStandardOutput $logOut -RedirectStandardError $logErr

$deadline = (Get-Date).AddSeconds($WaitSeconds)
$uiOk = $false
$primaryOk = $false
$bootstrapOk = $false
$runtimeDb = ""
$uiTitles = @()

$runtimeCandidates = @(
    (Join-Path $env:APPDATA "INESA\ecws-daemon\bentchtop-runtime\data\platform\platform.db"),
    (Join-Path $env:LOCALAPPDATA "INESA\ecws-daemon\bentchtop-runtime\data\platform\platform.db"),
    (Join-Path $env:APPDATA "INESA\ecws\bentchtop-runtime\data\platform\platform.db")
)

while ((Get-Date) -lt $deadline) {
    Start-Sleep -Seconds 2
    if ($proc.HasExited) { break }

    if ((Test-Path $logErr) -and (Select-String -Path $logErr -Pattern "bootstrapUi end process=primary-host mode=qml ok=1" -Quiet)) {
        $bootstrapOk = $true
    }

    $tree = Get-ProcessTreePids -RootPid $proc.Id
    foreach ($p in $tree) {
        if ($p.CommandLine -match "primary-host") { $primaryOk = $true }
    }

    $pids = @($tree | ForEach-Object { [int]$_.ProcessId })
    $titles = Get-VisibleTitlesForPids -Pids $pids
    $match = $titles | Where-Object { Test-UiTitleMatch -Title $_ }
    if ($match) {
        $uiOk = $true
        $uiTitles = $match
        Write-Host "[verify] visible UI window(s): $($match -join ' | ')"
    }

    foreach ($p in $runtimeCandidates) {
        if (Test-Path $p) { $runtimeDb = $p; break }
    }

    if ($bootstrapOk -and $primaryOk -and $uiOk) { break }
}

if (-not $primaryOk) { Write-Host "[verify] WARN: primary-host child not detected" }
if (-not $bootstrapOk) { Write-Host "[verify] WARN: primary-host bootstrap log line not found" }

if (-not $uiOk) {
    Write-Host "[verify] stderr tail:"
    if (Test-Path $logErr) { Get-Content $logErr -Tail 50 }
    Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
    Stop-EcHostDaemons
    throw "No visible application window within ${WaitSeconds}s"
}

if (-not $bootstrapOk) {
    Write-Host "[verify] WARN: continuing despite missing bootstrap log (UI visible)"
}

if ($runtimeDb) {
    $runtimeAuth = Test-PlatformAuth -DbPath $runtimeDb -User $AdminUser -Password $AdminPassword
    Write-Host "[verify] runtime platform.db auth ($runtimeDb): $runtimeAuth"
    if ($runtimeAuth -ne "OK") { throw "Runtime DB login check failed for $AdminUser / $AdminPassword" }
} else {
    Write-Host "[verify] runtime platform.db not in AppData yet; re-check seed auth only"
    if ($seedAuth -ne "OK") { throw "Login credentials invalid" }
}

Write-Host "[verify] PASS: app started, UI visible, admin login credentials verified"
Write-Host "[verify] stopping daemon pid=$($proc.Id)"
Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
Stop-EcHostDaemons
