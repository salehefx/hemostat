param(
  [string]$Exe = "D:\Projects\vc\hemostat.exe",
  [string]$Fixture = "D:\Projects\vc\tests\fixtures\noise-960x540-24s.mp4",
  [string]$ShotDir = "D:\Projects\vc\design"
)
Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class HemoUi {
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
try { [HemoUi]::SetProcessDpiAwarenessContext([IntPtr](-4)) | Out-Null } catch {}
New-Item -ItemType Directory -Force -Path $ShotDir | Out-Null

function Shot([IntPtr]$h, [string]$name, [string]$dir) {
  $r = New-Object HemoUi+RECT
  [HemoUi]::GetWindowRect($h, [ref]$r) | Out-Null
  $w = $r.Right - $r.Left; $hgt = $r.Bottom - $r.Top
  if ($w -le 0 -or $hgt -le 0) { "shot failed (window gone): $name"; return }
  $bmp = New-Object System.Drawing.Bitmap $w, $hgt
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $hdc = $g.GetHdc()
  [HemoUi]::PrintWindow($h, $hdc, 2) | Out-Null
  $g.ReleaseHdc($hdc); $g.Dispose()
  $path = Join-Path $dir ($name + ".png")
  $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
  $src = [System.Drawing.Image]::FromFile($path)
  $half = New-Object System.Drawing.Bitmap ([int]($w / 2)), ([int]($hgt / 2))
  $g2 = [System.Drawing.Graphics]::FromImage($half)
  $g2.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g2.DrawImage($src, 0, 0, $half.Width, $half.Height)
  $g2.Dispose(); $src.Dispose()
  $half.Save((Join-Path $dir ($name + "-preview.png")), [System.Drawing.Imaging.ImageFormat]::Png); $half.Dispose()
  "shot: $name (${w}x${hgt})"
}

$p = Start-Process -FilePath $Exe -WorkingDirectory (Split-Path $Exe) -PassThru
try {
  $deadline = (Get-Date).AddSeconds(10)
  $hwnd = [IntPtr]::Zero
  while ((Get-Date) -lt $deadline) {
    Start-Sleep -Milliseconds 150; $p.Refresh()
    if ($p.HasExited) { throw "app exited early: $($p.ExitCode)" }
    if ($p.MainWindowHandle -ne [IntPtr]::Zero) { $hwnd = $p.MainWindowHandle; break }
  }
  if ($hwnd -eq [IntPtr]::Zero) { throw "No window" }
  Start-Sleep -Milliseconds 2200
  $dpi = [HemoUi]::GetDpiForWindow($hwnd)
  $scale = $dpi / 96.0
  $pt = New-Object HemoUi+POINT
  [HemoUi]::ClientToScreen($hwnd, [ref]$pt) | Out-Null
  $ox = $pt.X; $oy = $pt.Y
  "hwnd=$hwnd dpi=$dpi scale=$scale clientOrigin=$ox,$oy"

  function Topmost([IntPtr]$h) {
    [HemoUi]::ShowWindow($h, 9) | Out-Null
    [HemoUi]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0001 -bor 0x0002 -bor 0x0040) | Out-Null
    Start-Sleep -Milliseconds 250
    $fg = [HemoUi]::GetForegroundWindow(); $fpid = [uint32]0; $ftid = [HemoUi]::GetWindowThreadProcessId($fg, [ref]$fpid); $cur = [HemoUi]::GetCurrentThreadId()
    [HemoUi]::AttachThreadInput($cur, $ftid, $true) | Out-Null
    [HemoUi]::SetForegroundWindow($h) | Out-Null
    [HemoUi]::BringWindowToTop($h) | Out-Null
    [HemoUi]::AttachThreadInput($cur, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 350
  }
  function Click([double]$lx, [double]$ly, [int]$pause = 350) {
    $x = [int]($ox + $lx * $scale); $y = [int]($oy + $ly * $scale)
    [HemoUi]::SetCursorPos($x, $y) | Out-Null
    Start-Sleep -Milliseconds 100
    [HemoUi]::mouse_event(0x0002, 0, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 60
    [HemoUi]::mouse_event(0x0004, 0, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds $pause
  }
  function FgTitle() {
    $sb = New-Object System.Text.StringBuilder 256
    [HemoUi]::GetWindowTextW([HemoUi]::GetForegroundWindow(), $sb, 256) | Out-Null
    return $sb.ToString()
  }

  Topmost $hwnd
  Shot $hwnd "hemostat-idle" $ShotDir

  # 1) Add the fixture video through the native file picker.
  Click 675 122 900
  Start-Sleep -Milliseconds 900
  "foreground after Add click: '" + (FgTitle) + "'"
  [System.Windows.Forms.Clipboard]::SetText($Fixture)
  [System.Windows.Forms.SendKeys]::SendWait("%n")
  Start-Sleep -Milliseconds 300
  [System.Windows.Forms.SendKeys]::SendWait("^a")
  [System.Windows.Forms.SendKeys]::SendWait("^v")
  Start-Sleep -Milliseconds 300
  [System.Windows.Forms.SendKeys]::SendWait("{ENTER}")
  Start-Sleep -Milliseconds 260
  Shot $hwnd "hemostat-add-a" $ShotDir
  Start-Sleep -Milliseconds 200
  Shot $hwnd "hemostat-add-b" $ShotDir
  Start-Sleep -Milliseconds 240
  Shot $hwnd "hemostat-add-c" $ShotDir
  Start-Sleep -Milliseconds 900
  Topmost $hwnd
  Shot $hwnd "hemostat-added" $ShotDir
  "alive after add: $(-not $p.HasExited)"

  # 2) CPU exact + default Discord 20 MB cap on the real 30 MB clip.
  Click 1005 482 450
  Shot $hwnd "hemostat-real-ready" $ShotDir

  # 3) Start clamping and capture while it runs.
  Topmost $hwnd
  Click 665 578 100
  Start-Sleep -Milliseconds 1800
  Shot $hwnd "hemostat-real-running-a" $ShotDir
  Start-Sleep -Milliseconds 1300
  Shot $hwnd "hemostat-real-running-b" $ShotDir
  Start-Sleep -Milliseconds 1300
  Shot $hwnd "hemostat-real-running-c" $ShotDir

  # 4) Wait for encoded output, then capture the finished state quickly (flash window).
  $out = [IO.Path]::Combine((Split-Path $Fixture), [IO.Path]::GetFileNameWithoutExtension($Fixture) + "_shrunk.mp4")
  $deadline = (Get-Date).AddSeconds(60)
  while ((Get-Date) -lt $deadline -and -not (Test-Path $out) -and -not $p.HasExited) { Start-Sleep -Milliseconds 120 }
  "alive after wait: $(-not $p.HasExited) outputExists: $(Test-Path $out)"
  if (-not $p.HasExited) {
    Start-Sleep -Milliseconds 380
    Shot $hwnd "hemostat-real-done" $ShotDir
    Start-Sleep -Milliseconds 420
    Shot $hwnd "hemostat-real-done-b" $ShotDir
  }
  if (Test-Path $out) { "output: $out ($((Get-Item $out).Length) bytes)" }
  "appExited=$($p.HasExited)"
} catch {
  "DEMO ERROR: $($_.Exception.Message)"
} finally {
  try { if (-not $p.HasExited) { [HemoUi]::SetWindowPos($hwnd, [IntPtr](-2), 0, 0, 0, 0, 0x0001 -bor 0x0002 -bor 0x0004) | Out-Null } } catch {}
  try { if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force } } catch {}
}
