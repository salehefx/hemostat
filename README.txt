Hemostat 0.1.2
Clamp it down. Ship it fast.

Hemostat shrinks videos and images under a size cap you choose.

REQUIREMENTS
  Windows 10 or 11 (64-bit).
  No installer. Extract the whole folder, keep it together, and run hemostat.exe
  from inside the folder (assets\ and engine\ must stay next to hemostat.exe).

VIDEOS
  Add videos with "+ Add videos", Paste (files copied in Explorer), or by dragging files onto the window.
  Accepted containers: MP4, MOV, M4V, MKV, WEBM, AVI, FLV, 3GP.
  Output files are MP4 named <name>_shrunk.mp4.
  The file picker lists everything ("All files"); unsupported types are skipped with a message.

  Fit under:  Discord 20 MB, Nitro 50 MB, WhatsApp 16 MB, Messenger 25 MB,
              Email 18 MB, or Custom (1-2000 MB).
  Codec:      Auto (H.264), H.264, H.265.
  Resolution: Auto, Source, 1080p, 720p, 480p.
  Encoder:    Auto (GPU) uses Intel Quick Sync, NVIDIA NVENC, or AMD AMF when
              available and falls back to CPU; CPU exact encodes two-pass
              x264/x265 for the tightest fit.
  Audio:      Keep audio track (AAC) on/off.
  HDR:        HDR10/HLG input is tone-mapped to standard SDR output.

  If the encode comes out over the cap, the file is retried automatically
  (tighter bitrate, CPU exact, then a lower resolution until it fits).
  If an audio track cannot be encoded, it retries once without audio and the
  finished card notes "audio dropped".

IMAGES
  Switch to the Images tab to add pictures.
  Output is named <name>_shrunk.jpg/.png/.webp.

  Fit under:      2 MB, 1 MB, 500 KB, 200 KB, 100 KB, or Custom (20-100000 KB).
  Max dimension:  Source, 2560, 1920, 1280, or 800 px (never upscaled).
  Format:         Auto, JPEG, PNG (lossless), WebP (lossless).
                  Auto uses JPEG for photos and PNG or lossless WebP for graphics
                  with transparency.

  EXIF orientation is applied and metadata is removed by re-encoding.
  JPEG quality is searched to fit the cap; PNG/WebP are resized losslessly.
  Animated GIF/WebP files are saved as a still first frame and the card says so.

FILES THAT ALREADY FIT
  Any file already at or under the target is kept as-is and marked "Already fits".

SAVE TO
  By default results are written beside each original.
  "Change..." picks one destination folder for the batch; "Reset" returns to
  beside each original. Settings are remembered in
  %LOCALAPPDATA%\Hemostat\settings.ini.

QUEUE CONTROLS
  Stop cancels the running batch. Finished cards offer Copy (copies the file to the
  clipboard) and Folder (opens the output folder with the result selected).
  "Open folder when done" (under SAVE TO) opens the output folder once a batch finishes
  cleanly, with no failures or cancels.

BUNDLED ENGINE AND RUNTIME
  engine\bin contains ffmpeg.exe, ffprobe.exe (FFmpeg n9.1 minimal build) and
  hemostat_worker.exe. vcruntime140.dll (Microsoft Visual C++ Runtime) ships next to
  hemostat.exe and in engine\bin so the app runs on Windows 10/11 without installing the
  VC++ Redistributable. License and source details are in engine\BUILD_INFO.txt,
  engine\licenses\, and THIRD-PARTY-NOTICES.txt.
