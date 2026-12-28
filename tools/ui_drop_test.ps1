param([string]$Fixture = 'D:\Projects\vc\tests\fixtures\real\audio_clip_5s.mkv')
. 'D:\Projects\vc\tools\ui_common.ps1'
Add-Type @"
using System;
using System.Runtime.InteropServices;
using System.Text;
public static class HemoDrop {
  [DllImport("kernel32.dll")] static extern IntPtr GlobalAlloc(uint flags, UIntPtr bytes);
  [DllImport("kernel32.dll")] static extern IntPtr GlobalLock(IntPtr h);
  [DllImport("kernel32.dll")] static extern bool GlobalUnlock(IntPtr h);
  [DllImport("user32.dll")] static extern bool PostMessage(IntPtr h, uint msg, IntPtr wp, IntPtr lp);
  public static bool SendDrop(IntPtr hwnd, string[] paths) {
    int total = 20;
    foreach (var p in paths) total += (p.Length + 1) * 2;
    total += 2;
    IntPtr h = GlobalAlloc(0x02 | 0x40, (UIntPtr)total); // GMEM_MOVEABLE | GMEM_ZEROINIT
    if (h == IntPtr.Zero) return false;
    IntPtr dst = GlobalLock(h);
    if (dst == IntPtr.Zero) return false;
    Marshal.WriteInt32(dst, 0, 20);      // pFiles offset
    Marshal.WriteInt32(dst, 12, 0);      // fNC
    Marshal.WriteInt32(dst, 16, 1);      // fWide
    int off = 20;
    foreach (var p in paths) {
      byte[] b = Encoding.Unicode.GetBytes(p);
      Marshal.Copy(b, 0, IntPtr.Add(dst, off), b.Length);
      off += b.Length + 2;
    }
    GlobalUnlock(h);
    return PostMessage(hwnd, 0x0233, h, IntPtr.Zero); // WM_DROPFILES; app DragFinish frees it
  }
}
"@
try {
  Kill-Hemostat
  Set-Ini "video_preset=5`nvideo_custom_text=1`nencoder=1`nkeep_audio=1`n"
  Remove-Item ($Fixture -replace '\.mkv$', '_shrunk*.mp4') -Force -ErrorAction SilentlyContinue
  Start-App
  Topmost $script:Hwnd
  Start-Sleep -Milliseconds 900
  # Drop with no prior clicks: the fresh-launch case.
  $sent = [HemoDrop]::SendDrop($script:Hwnd, @($Fixture))
  "drop posted: $sent"
  Start-Sleep -Milliseconds 1500
  Shot $script:Hwnd 'drop-queued'
  Topmost $script:Hwnd
  Click 665 578 100
  $out = [IO.Path]::Combine((Split-Path $Fixture), [IO.Path]::GetFileNameWithoutExtension($Fixture) + '_shrunk.mp4')
  $ok = Wait-File $out 60
  "drop encode ok: $ok alive=$(-not $script:Proc.HasExited)"
  if ($ok) {
    Start-Sleep -Milliseconds 380
    Shot $script:Hwnd 'drop-done'
    # Second drop (image tab fixture dropped onto video tab: still added by extension kind? use mp4)
    $sent2 = [HemoDrop]::SendDrop($script:Hwnd, @('D:\Projects\vc\tests\fixtures\real\audio_clip_5s.mp4', 'D:\Projects\vc\README.md'))
    "second drop posted: $sent2"
    Start-Sleep -Milliseconds 1500
    Shot $script:Hwnd 'drop-second'
  }
} catch { "DROP TEST ERROR: $($_.Exception.Message)" }
finally { UnTopmost $script:Hwnd; Kill-Hemostat; Set-Ini '' }
