Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class HemoFlowUi {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
  [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr v);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint flags, uint dx, uint dy, uint data, UIntPtr extra);
  [DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowTextW(IntPtr h, System.Text.StringBuilder sb, int max);
}
"@
try { [HemoFlowUi]::SetProcessDpiAwarenessContext([IntPtr](-4)) | Out-Null } catch {}

$script:FlowShotDir = 'D:\Projects\vc\design'
New-Item -ItemType Directory -Force -Path $script:FlowShotDir | Out-Null

function Shot([IntPtr]$h, [string]$name) {
  $r = New-Object HemoFlowUi+RECT
  [HemoFlowUi]::GetWindowRect($h, [ref]$r) | Out-Null
  $w = $r.Right - $r.Left; $hgt = $r.Bottom - $r.Top
  if ($w -le 0 -or $hgt -le 0) { "shot failed (window gone): $name"; return }
  $bmp = New-Object System.Drawing.Bitmap $w, $hgt
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $hdc = $g.GetHdc()
  [HemoFlowUi]::PrintWindow($h, $hdc, 2) | Out-Null
  $g.ReleaseHdc($hdc); $g.Dispose()
  $path = Join-Path $script:FlowShotDir ($name + ".png")
  $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
  $src = [System.Drawing.Image]::FromFile($path)
  $half = New-Object System.Drawing.Bitmap ([int]($w / 2)), ([int]($hgt / 2))
  $g2 = [System.Drawing.Graphics]::FromImage($half)
  $g2.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g2.DrawImage($src, 0, 0, $half.Width, $half.Height)
  $g2.Dispose(); $src.Dispose()
  $half.Save((Join-Path $script:FlowShotDir ($name + "-preview.png")), [System.Drawing.Imaging.ImageFormat]::Png); $half.Dispose()
  "shot: $name (${w}x${hgt})"
}

function Topmost([IntPtr]$h) {
  [HemoFlowUi]::ShowWindow($h, 9) | Out-Null
  [HemoFlowUi]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0001 -bor 0x0002 -bor 0x0040) | Out-Null
  Start-Sleep -Milliseconds 250
  $fg = [HemoFlowUi]::GetForegroundWindow(); $fpid = [uint32]0; $ftid = [HemoFlowUi]::GetWindowThreadProcessId($fg, [ref]$fpid); $cur = [HemoFlowUi]::GetCurrentThreadId()
  [HemoFlowUi]::AttachThreadInput($cur, $ftid, $true) | Out-Null
  [HemoFlowUi]::SetForegroundWindow($h) | Out-Null
  [HemoFlowUi]::BringWindowToTop($h) | Out-Null
  [HemoFlowUi]::AttachThreadInput($cur, $ftid, $false) | Out-Null
  Start-Sleep -Milliseconds 350
}

function UnTopmost([IntPtr]$h) {
  try { [HemoFlowUi]::SetWindowPos($h, [IntPtr](-2), 0, 0, 0, 0, 0x0001 -bor 0x0002 -bor 0x0004) | Out-Null } catch {}
}

function Click([double]$lx, [double]$ly, [int]$pause = 350) {
  $x = [int]($script:Ox + $lx * $script:Scale); $y = [int]($script:Oy + $ly * $script:Scale)
  [HemoFlowUi]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 100
  [HemoFlowUi]::mouse_event(0x0002, 0, 0, 0, [UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [HemoFlowUi]::mouse_event(0x0004, 0, 0, 0, [UIntPtr]::Zero)
  Start-Sleep -Milliseconds $pause
}

function FgTitle() {
  $sb = New-Object System.Text.StringBuilder 300
  [HemoFlowUi]::GetWindowTextW([HemoFlowUi]::GetForegroundWindow(), $sb, 300) | Out-Null
  return $sb.ToString()
}

# Writes settings.ini for the next launch (empty string removes it).
function Set-Ini([string]$text) {
  $p = Join-Path $env:LOCALAPPDATA 'Hemostat\settings.ini'
  if ($text.Length -eq 0) { Remove-Item $p -Force -ErrorAction SilentlyContinue }
  else { New-Item -ItemType Directory -Force -Path (Split-Path $p) | Out-Null; [IO.File]::WriteAllText($p, $text, [Text.UTF8Encoding]::new($false)) }
}
function Get-Ini() {
  $p = Join-Path $env:LOCALAPPDATA 'Hemostat\settings.ini'
  if (Test-Path $p) { [IO.File]::ReadAllText($p, [Text.UTF8Encoding]::new($false)) } else { '' }
}

function Kill-Hemostat {
  Get-Process hemostat,hemostat_worker -ErrorAction SilentlyContinue | ForEach-Object { try { Stop-Process -Id $_.Id -Force } catch {} }
  Start-Sleep -Milliseconds 350
}

# Launches hemostat.exe with the app folder as working directory, topmost and focused.
function Start-App([string]$Exe = 'D:\Projects\vc\hemostat.exe', [string]$WorkDir = '') {
  if ($WorkDir.Length -eq 0) { $WorkDir = Split-Path $Exe }
  $p = Start-Process -FilePath $Exe -WorkingDirectory $WorkDir -PassThru
  $script:Proc = $p
  $deadline = (Get-Date).AddSeconds(10)
  $hwnd = [IntPtr]::Zero
  while ((Get-Date) -lt $deadline) {
    Start-Sleep -Milliseconds 150; $p.Refresh()
    if ($p.HasExited) { throw "app exited early: $($p.ExitCode)" }
    if ($p.MainWindowHandle -ne [IntPtr]::Zero) { $hwnd = $p.MainWindowHandle; break }
  }
  if ($hwnd -eq [IntPtr]::Zero) { throw "No window" }
  $script:Hwnd = $hwnd
  Start-Sleep -Milliseconds 2000
  $dpi = [HemoFlowUi]::GetDpiForWindow($hwnd)
  $script:Scale = $dpi / 96.0
  $pt = New-Object HemoFlowUi+POINT
  [HemoFlowUi]::ClientToScreen($hwnd, [ref]$pt) | Out-Null
  $script:Ox = $pt.X; $script:Oy = $pt.Y
  "app hwnd=$hwnd dpi=$dpi scale=$($script:Scale) origin=$($script:Ox),$($script:Oy) pid=$($p.Id)"
  Topmost $hwnd
}

# Pastes a path into an already-open file dialog and confirms it.
function PastePathAndEnter([string]$Path) {
  [System.Windows.Forms.Clipboard]::SetText($Path)
  [System.Windows.Forms.SendKeys]::SendWait('%n')
  Start-Sleep -Milliseconds 300
  [System.Windows.Forms.SendKeys]::SendWait('^a')
  [System.Windows.Forms.SendKeys]::SendWait('^v')
  Start-Sleep -Milliseconds 300
  [System.Windows.Forms.SendKeys]::SendWait('{ENTER}')
}

function Add-Files([double]$btnX, [double]$btnY, [string]$Path) {
  Topmost $script:Hwnd
  Click $btnX $btnY 900
  Start-Sleep -Milliseconds 600
  "dialog after add click: '" + (FgTitle) + "'"
  PastePathAndEnter $Path
}

function Wait-File([string]$Path, [int]$Seconds = 60) {
  $deadline = (Get-Date).AddSeconds($Seconds)
  while ((Get-Date) -lt $deadline -and -not (Test-Path $Path) -and -not $script:Proc.HasExited) { Start-Sleep -Milliseconds 120 }
  return (Test-Path $Path)
}
