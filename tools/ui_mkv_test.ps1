param([string]$Fixture = 'D:\Projects\vc\tests\fixtures\real\audio_clip_5s.mkv')
. 'D:\Projects\vc\tools\ui_common.ps1'
try {
  Kill-Hemostat
  Set-Ini "video_preset=5`nvideo_custom_text=1`nencoder=1`nkeep_audio=1`n"
  Remove-Item ($Fixture -replace '\.mkv$', '_shrunk*.mp4') -Force -ErrorAction SilentlyContinue
  Start-App
  Topmost $script:Hwnd
  Click 675 122 900
  Start-Sleep -Milliseconds 700
  "dialog title: '" + (FgTitle) + "'"
  # Take a screenshot of the open dialog to inspect the file filter listing.
  $dlg = [HemoFlowUi]::GetForegroundWindow()
  Shot $dlg 'mkv-dialog-open'
  PastePathAndEnter $Fixture
  Start-Sleep -Milliseconds 500
  Shot $script:Hwnd 'mkv-add-anim'
  Start-Sleep -Milliseconds 1000
  Topmost $script:Hwnd
  Shot $script:Hwnd 'mkv-ready'
  Topmost $script:Hwnd
  Click 665 578 100
  $out = [IO.Path]::Combine((Split-Path $Fixture), [IO.Path]::GetFileNameWithoutExtension($Fixture) + '_shrunk.mp4')
  $ok = Wait-File $out 60
  "mkv encode ok: $ok alive=$(-not $script:Proc.HasExited)"
  if ($ok) {
    Start-Sleep -Milliseconds 380
    Shot $script:Hwnd 'mkv-done'
    "output size: $((Get-Item $out).Length)"
    & 'D:\Projects\vc\engine\bin\ffprobe.exe' -v error -show_entries 'stream=codec_type,codec_name,width,height,channels:format=duration,size' -of compact $out 2>&1 | Out-String
  }
} catch { "MKV TEST ERROR: $($_.Exception.Message)" }
finally { UnTopmost $script:Hwnd; Kill-Hemostat; Set-Ini '' }
