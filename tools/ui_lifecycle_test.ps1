param([Parameter(Mandatory=$true)][string]$Scenario)
. 'D:\Projects\vc\tools\ui_common.ps1'
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class HemoLife {
  [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr h, uint msg, IntPtr w, IntPtr l);
}
"@
$fx = 'D:\Projects\vc\tests\fixtures\real\jellyfish_1080p60_30MB.mp4'
$out = 'D:\Projects\vc\tests\fixtures\real\jellyfish_1080p60_30MB_shrunk.mp4'
try {
  Kill-Hemostat
  Set-Ini "video_preset=0`nencoder=1`nkeep_audio=1`n"
  Remove-Item $out -Force -ErrorAction SilentlyContinue
  Start-App
  Add-Files 384 412 $fx
  Start-Sleep -Milliseconds 900
  Topmost $script:Hwnd
  Click 665 578 100
  Start-Sleep -Milliseconds 2600
  $workers = @(Get-Process hemostat_worker -ErrorAction SilentlyContinue)
  $ffs = @(Get-Process ffmpeg -ErrorAction SilentlyContinue)
  "before: workers=$($workers.Count) ffmpeg=$($ffs.Count) appAlive=$(-not $script:Proc.HasExited)"
  if ($Scenario -eq 'crash') {
    Shot $script:Hwnd 'life-crash-running'
    foreach ($w in $workers) { & taskkill.exe /PID $w.Id /T /F 2>&1 | Out-Null }
    Start-Sleep -Milliseconds 300
    "after kill: workers=$((Get-Process hemostat_worker -ErrorAction SilentlyContinue | Measure-Object).Count) ffmpeg=$((Get-Process ffmpeg -ErrorAction SilentlyContinue | Measure-Object).Count)"
    $deadline = (Get-Date).AddSeconds(45)
    $done = $false
    while ((Get-Date) -lt $deadline -and -not $done -and -not $script:Proc.HasExited) {
      Start-Sleep -Milliseconds 1000
    }
    Start-Sleep -Milliseconds 34000
    if (-not $script:Proc.HasExited) { Shot $script:Hwnd 'life-crash-after' } else { "app exit code: $($script:Proc.ExitCode)" }
    "app alive after watchdog: $(-not $script:Proc.HasExited) outputExists=$(Test-Path $out)"
    "run dirs left: $((Get-ChildItem "$env:TEMP\hemostat" -Directory -Filter 'run-*' -ErrorAction SilentlyContinue | Measure-Object).Count)"
  }
  elseif ($Scenario -eq 'close') {
    [HemoLife]::PostMessageW($script:Hwnd, 0x0010, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null
    $deadline = (Get-Date).AddSeconds(12)
    while ((Get-Date) -lt $deadline -and -not $script:Proc.HasExited) { Start-Sleep -Milliseconds 150 }
    Start-Sleep -Milliseconds 800
    "app exited after close: $($script:Proc.HasExited)"
    "after close: workers=$((Get-Process hemostat_worker -ErrorAction SilentlyContinue | Measure-Object).Count) ffmpeg=$((Get-Process ffmpeg -ErrorAction SilentlyContinue | Measure-Object).Count)"
    "output exists after close-cancel: $(Test-Path $out)"
    "run dirs left: $((Get-ChildItem "$env:TEMP\hemostat" -Directory -Filter 'run-*' -ErrorAction SilentlyContinue | Measure-Object).Count)"
  }
} catch {
  "LIFE ERROR: $($_.Exception.Message)"
} finally {
  UnTopmost $script:Hwnd
  Kill-Hemostat
  Set-Ini ''
}
