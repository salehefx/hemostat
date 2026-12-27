param(
  [string]$Exe = "D:\Projects\vc\hemostat.exe",
  [string]$Fixture = "D:\Projects\vc\tests\fixtures\images\photo-large.jpg",
  [string]$ShotDir = "D:\Projects\vc\design"
)
Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class HemoImgUi {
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
try { [HemoImgUi]::SetProcessDpiAwarenessContext([IntPtr](-4)) | Out-Null } catch {}
New-Item -ItemType Directory -Force -Path $ShotDir | Out-Null

function Shot([IntPtr]$h, [string]$name, [string]$dir) {
  $r = New-Object HemoImgUi+RECT
  [HemoImgUi]::GetWindowRect($h, [ref]$r) | Out-Null
  $w = $r.Right - $r.Left; $hgt = $r.Bottom - $r.Top
  if ($w -le 0 -or $hgt -le 0) { "shot failed (window gone): $name"; return }
  $bmp = New-Object System.Drawing.Bitmap $w, $hgt
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $hdc = $g.GetHdc()
  [HemoImgUi]::PrintWindow($h, $hdc, 2) | Out-Null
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
  $dpi = [HemoImgUi]::GetDpiForWindow($hwnd)
  $scale = $dpi / 96.0
  $pt = New-Object HemoImgUi+POINT
  [HemoImgUi]::ClientToScreen($hwnd, [ref]$pt) | Out-Null
  $ox = $pt.X; $oy = $pt.Y
  "hwnd=$hwnd dpi=$dpi scale=$scale clientOrigin=$ox,$oy"

  function Topmost([IntPtr]$h) {
    [HemoImgUi]::ShowWindow($h, 9) | Out-Null
    [HemoImgUi]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0001 -bor 0x0002 -bor 0x0040) | Out-Null
    Start-Sleep -Milliseconds 250
    $fg = [HemoImgUi]::GetForegroundWindow(); $fpid = [uint32]0; $ftid = [HemoImgUi]::GetWindowThreadProcessId($fg, [ref]$fpid); $cur = [HemoImgUi]::GetCurrentThreadId()
    [HemoImgUi]::AttachThreadInput($cur, $ftid, $true) | Out-Null
    [HemoImgUi]::SetForegroundWindow($h) | Out-Null
    [HemoImgUi]::BringWindowToTop($h) | Out-Null
    [HemoImgUi]::AttachThreadInput($cur, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 350
  }
  function Click([double]$lx, [double]$ly, [int]$pause = 350) {
    $x = [int]($ox + $lx * $scale); $y = [int]($oy + $ly * $scale)
    [HemoImgUi]::SetCursorPos($x, $y) | Out-Null
    Start-Sleep -Milliseconds 100
    [HemoImgUi]::mouse_event(0x0002, 0, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 60
    [HemoImgUi]::mouse_event(0x0004, 0, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds $pause
  }
  function FgTitle() {
    $sb = New-Object System.Text.StringBuilder 256
    [HemoImgUi]::GetWindowTextW([HemoImgUi]::GetForegroundWindow(), $sb, 256) | Out-Null
    return $sb.ToString()
  }

  Topmost $hwnd
  Click 1029 57 700
  Shot $hwnd "hemostat-img-tab" $ShotDir
  "fg after tab: '" + (FgTitle) + "'"

  # Add image through the native picker.
  Click 386 410 1000
  Start-Sleep -Milliseconds 700
  "foreground after Add images click: '" + (FgTitle) + "'"
  [System.Windows.Forms.Clipboard]::SetText($Fixture)
  [System.Windows.Forms.SendKeys]::SendWait("%n")
  Start-Sleep -Milliseconds 300
  [System.Windows.Forms.SendKeys]::SendWait("^a")
  [System.Windows.Forms.SendKeys]::SendWait("^v")
  Start-Sleep -Milliseconds 300
  [System.Windows.Forms.SendKeys]::SendWait("{ENTER}")
  Start-Sleep -Milliseconds 250
  Shot $hwnd "hemostat-img-add-a" $ShotDir
  Start-Sleep -Milliseconds 180
  Shot $hwnd "hemostat-img-add-b" $ShotDir
  Start-Sleep -Milliseconds 900
  Topmost $hwnd
  Shot $hwnd "hemostat-img-ready" $ShotDir
  "alive after add: $(-not $p.HasExited)"

  # Start clamping.
  Topmost $hwnd
  Click 665 578 100
  Start-Sleep -Milliseconds 1200
  Shot $hwnd "hemostat-img-running" $ShotDir
  $out = [IO.Path]::Combine((Split-Path $Fixture), [IO.Path]::GetFileNameWithoutExtension($Fixture) + "_shrunk.jpg")
  $deadline = (Get-Date).AddSeconds(90)
  while ((Get-Date) -lt $deadline -and -not (Test-Path $out) -and -not $p.HasExited) { Start-Sleep -Milliseconds 150 }
  "alive after wait: $(-not $p.HasExited) outputExists: $(Test-Path $out)"
  if (-not $p.HasExited) {
    Start-Sleep -Milliseconds 350
    Shot $hwnd "hemostat-img-done" $ShotDir
    Start-Sleep -Milliseconds 450
    Shot $hwnd "hemostat-img-done-b" $ShotDir
  }
  if (Test-Path $out) { "output: $out ($((Get-Item $out).Length) bytes)" }
  "appExited=$($p.HasExited)"
} catch {
  "IMG DEMO ERROR: $($_.Exception.Message)"
} finally {
  try { if (-not $p.HasExited) { [HemoImgUi]::SetWindowPos($hwnd, [IntPtr](-2), 0, 0, 0, 0, 0x0001 -bor 0x0002 -bor 0x0004) | Out-Null } } catch {}
  try { if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force } } catch {}
}
