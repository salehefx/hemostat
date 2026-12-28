param(
  [Parameter(Mandatory=$true)][string]$Scenario
)
. 'D:\Projects\vc\tools\ui_common.ps1'
$fx = 'D:\Projects\vc\tests\fixtures'
$tmp = 'D:\Projects\vc\tests\tmp'

try {
  Kill-Hemostat
  if ($Scenario -eq 'audio') {
    Set-Ini "video_preset=5`nvideo_custom_text=1`nencoder=1`nkeep_audio=1`n"
    Remove-Item "$fx\real\audio_clip_5s_shrunk*.mp4" -Force -ErrorAction SilentlyContinue
    Start-App
    Add-Files 675 122 "$fx\real\audio_clip_5s.mp4"
    Start-Sleep -Milliseconds 300
    Shot $script:Hwnd 'flow-audio-add'
    Start-Sleep -Milliseconds 900
    Topmost $script:Hwnd
    Shot $script:Hwnd 'flow-audio-ready'
    Topmost $script:Hwnd
    Click 665 578 100
    Start-Sleep -Milliseconds 1200
    Shot $script:Hwnd 'flow-audio-running'
    $out = "$fx\real\audio_clip_5s_shrunk.mp4"
    $ok = Wait-File $out 60
    "audio encoded: $ok alive=$(-not $script:Proc.HasExited)"
    if ($ok) {
      Start-Sleep -Milliseconds 380
      Shot $script:Hwnd 'flow-audio-done'
      "output size: $((Get-Item $out).Length)"
      & 'D:\Projects\vc\engine\bin\ffprobe.exe' -v error -show_entries 'stream=index,codec_type,codec_name,channels:format=duration,size' -of compact $out 2>&1 | Out-String
    }
    "appExited=$($script:Proc.HasExited)"
  }
  elseif ($Scenario -eq 'saveto') {
    $dest = "$tmp\dest-out"
    if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    Remove-Item "$fx\noise-960x540-8s_shrunk*.mp4" -Force -ErrorAction SilentlyContinue
    Set-Ini "out_dir=$dest`nvideo_preset=5`nvideo_custom_text=1`nencoder=1`nkeep_audio=1`n"
    Start-App
    Shot $script:Hwnd 'flow-saveto-idle'
    # Open the folder picker; verify it comes up above the app, then cancel it.
    Topmost $script:Hwnd
    Click 693 499 1000
    "dialog after Change: '" + (FgTitle) + "'"
    [System.Windows.Forms.SendKeys]::SendWait('{ESC}')
    Start-Sleep -Milliseconds 500
    Topmost $script:Hwnd
    Add-Files 675 122 "$fx\noise-960x540-8s.mp4"
    Start-Sleep -Milliseconds 900
    Topmost $script:Hwnd
    Shot $script:Hwnd 'flow-saveto-ready'
    Topmost $script:Hwnd
    Click 665 578 100
    $out = "$dest\noise-960x540-8s_shrunk.mp4"
    $ok = Wait-File $out 60
    "encoded to chosen folder: $ok alive=$(-not $script:Proc.HasExited)"
    if ($ok) {
      Start-Sleep -Milliseconds 380
      Shot $script:Hwnd 'flow-saveto-done'
      "dest output size: $((Get-Item $out).Length)"
    }
    "source leftovers: $((Get-ChildItem $fx -Filter 'noise-960x540-8s_shrunk*' -ErrorAction SilentlyContinue | Measure-Object).Count)"
    # Reset the destination back to 'Beside original'.
    Topmost $script:Hwnd
    Click 757 447 500
    Shot $script:Hwnd 'flow-saveto-reset'
    "ini after reset: " + ((Get-Ini) -replace "`n", ' | ')
  }
  elseif ($Scenario -eq 'auto') {
    Remove-Item "$fx\noise-960x540-8s_shrunk*.mp4" -Force -ErrorAction SilentlyContinue
    Set-Ini "video_preset=5`nvideo_custom_text=1`nencoder=0`nkeep_audio=0`n"
    Start-App
    Add-Files 675 122 "$fx\noise-960x540-8s.mp4"
    Start-Sleep -Milliseconds 900
    Topmost $script:Hwnd
    Shot $script:Hwnd 'flow-auto-ready'
    Topmost $script:Hwnd
    Click 665 578 100
    Start-Sleep -Milliseconds 1200
    Shot $script:Hwnd 'flow-auto-running'
    $out = "$fx\noise-960x540-8s_shrunk.mp4"
    $ok = Wait-File $out 60
    "auto encoded: $ok alive=$(-not $script:Proc.HasExited)"
    if ($ok) {
      Start-Sleep -Milliseconds 380
      Shot $script:Hwnd 'flow-auto-done'
      "output size: $((Get-Item $out).Length)"
    }
    "appExited=$($script:Proc.HasExited)"
  }
  elseif ($Scenario -eq 'cancel') {
    Remove-Item "$fx\real\jellyfish_1080p60_30MB_shrunk*.mp4" -Force -ErrorAction SilentlyContinue
    Set-Ini "video_preset=0`nencoder=1`nkeep_audio=1`n"
    Start-App
    Add-Files 675 122 "$fx\real\jellyfish_1080p60_30MB.mp4"
    Start-Sleep -Milliseconds 900
    Topmost $script:Hwnd
    Click 665 578 100
    Start-Sleep -Milliseconds 2800
    Shot $script:Hwnd 'flow-cancel-running'
    Topmost $script:Hwnd
    Click 546 594 600
    Start-Sleep -Milliseconds 900
    Shot $script:Hwnd 'flow-cancel-after'
    Start-Sleep -Milliseconds 1500
    Shot $script:Hwnd 'flow-cancel-settled'
    "output exists after cancel: $(Test-Path "$fx\real\jellyfish_1080p60_30MB_shrunk.mp4")"
    "appExited=$($script:Proc.HasExited)"
    "worker alive: $((Get-Process hemostat_worker -ErrorAction SilentlyContinue | Measure-Object).Count)"
  }
  elseif ($Scenario -eq 'copyshow') {
    $out = "$fx\real\audio_clip_5s_shrunk.mp4"
    Set-Ini "video_preset=5`nvideo_custom_text=1`nencoder=1`nkeep_audio=1`n"
    Remove-Item "$fx\real\audio_clip_5s_shrunk*.mp4" -Force -ErrorAction SilentlyContinue
    Start-App
    Add-Files 675 122 "$fx\real\audio_clip_5s.mp4"
    Start-Sleep -Milliseconds 900
    Topmost $script:Hwnd
    Click 665 578 100
    $ok = Wait-File $out 60
    if (-not $ok) { throw "no output" }
    Start-Sleep -Milliseconds 1500
    Topmost $script:Hwnd
    # Copy button on the finished card
    Click 630 258 700
    Shot $script:Hwnd 'flow-copy-after'
    "clipboard files: $([System.Windows.Forms.Clipboard]::GetFileDropList().Count) -> $([System.Windows.Forms.Clipboard]::GetFileDropList() -join ', ')"
    # Show button opens Explorer with the file selected
    Topmost $script:Hwnd
    Click 685 258 1400
    "foreground after Show: '" + (FgTitle) + "'"
    Shot $script:Hwnd 'flow-show-after'
    $sh = New-Object -ComObject Shell.Application
    $wins = @($sh.Windows() | ForEach-Object { $_.LocationName + ' | ' + $_.LocationURL })
    "explorer windows: $($wins -join ' ;; ')"
    # Close the Explorer window that Show opened.
    $opened = @($sh.Windows() | Where-Object { $_.LocationURL -match 'fixtures/real' })
    foreach ($w in $opened) { try { $w.Quit() } catch {} }
    "closed explorer windows: $($opened.Count)"
  }
  elseif ($Scenario -eq 'cwd') {
    # Launch from an unrelated working directory (like a shortcut with a foreign "Start in").
    Remove-Item "$fx\noise-960x540-8s_shrunk*.mp4" -Force -ErrorAction SilentlyContinue
    Set-Ini "video_preset=5`nvideo_custom_text=1`nencoder=1`nkeep_audio=0`n"
    Start-App 'D:\Projects\vc\hemostat.exe' $env:TEMP
    Add-Files 675 122 "$fx\noise-960x540-8s.mp4"
    Start-Sleep -Milliseconds 900
    Topmost $script:Hwnd
    Click 665 578 100
    $out = "$fx\noise-960x540-8s_shrunk.mp4"
    $ok = Wait-File $out 12
    if (-not $ok) { Shot $script:Hwnd 'flow-cwd-fail' }
    "foreign-cwd encode ok: $ok alive=$(-not $script:Proc.HasExited)"
    if ($ok) {
      Start-Sleep -Milliseconds 380
      Shot $script:Hwnd 'flow-cwd-done'
      "output size: $((Get-Item $out).Length)"
    }
  }
  elseif ($Scenario -eq 'images') {
    Remove-Item "$fx\images\shot-large_shrunk*" -Force -ErrorAction SilentlyContinue
    Set-Ini "image_preset=2`nimage_max_edge=3`n"
    Start-App
    Click 1029 57 700
    Add-Files 386 410 "$fx\images\shot-large.png"
    Start-Sleep -Milliseconds 900
    Topmost $script:Hwnd
    Shot $script:Hwnd 'flow-img-ready'
    Topmost $script:Hwnd
    Click 665 578 100
    $out = "$fx\images\shot-large_shrunk.png"
    $ok = Wait-File $out 90
    "image encoded: $ok alive=$(-not $script:Proc.HasExited)"
    if ($ok) {
      Start-Sleep -Milliseconds 420
      Shot $script:Hwnd 'flow-img-done'
      $img = [System.Drawing.Image]::FromFile($out)
      "output: $($img.Width)x$($img.Height) $((Get-Item $out).Length) bytes"
      $img.Dispose()
    }
    "appExited=$($script:Proc.HasExited)"
  }
  else { "unknown scenario $Scenario" }
} catch {
  "FLOW ERROR: $($_.Exception.Message)"
} finally {
  UnTopmost $script:Hwnd
  Kill-Hemostat
}
