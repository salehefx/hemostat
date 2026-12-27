param(
  [string]$Exe = "D:\Projects\vc\hemostat.exe",
  [string]$Out = "C:\Users\Saleh\AppData\Local\Temp\opencode\hemostat-shot.png",
  [int]$WaitMs = 3000
)
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class HemoWin {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT r);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr hWnd, IntPtr hdc, uint flags);
  [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr value);
}
"@
try { [HemoWin]::SetProcessDpiAwarenessContext([IntPtr](-4)) | Out-Null } catch {}
$dir = Split-Path $Exe
$p = Start-Process -FilePath $Exe -WorkingDirectory $dir -PassThru
try {
  $deadline = (Get-Date).AddMilliseconds($WaitMs + 8000)
  $hwnd = [IntPtr]::Zero
  while ((Get-Date) -lt $deadline) {
    Start-Sleep -Milliseconds 150
    $p.Refresh()
    if ($p.HasExited) { throw "Process exited early with code $($p.ExitCode)" }
    if ($p.MainWindowHandle -ne [IntPtr]::Zero) { $hwnd = $p.MainWindowHandle; break }
  }
  if ($hwnd -eq [IntPtr]::Zero) { throw "No main window appeared" }
  Start-Sleep -Milliseconds $WaitMs
  $r = New-Object HemoWin+RECT
  [HemoWin]::GetWindowRect($hwnd, [ref]$r) | Out-Null
  $w = $r.Right - $r.Left; $h = $r.Bottom - $r.Top
  $bmp = New-Object System.Drawing.Bitmap $w, $h
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $hdc = $g.GetHdc()
  $ok = [HemoWin]::PrintWindow($hwnd, $hdc, 2)
  $g.ReleaseHdc($hdc); $g.Dispose()
  $bmp.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
  $bmp.Dispose()
  "captured $Out (${w}x${h}) printwindow=$ok pid=$($p.Id)"
} finally {
  try { if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force } } catch {}
}
