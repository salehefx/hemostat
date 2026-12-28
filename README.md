<div align="center">
  <img src="app/assets/logo.png" alt="Hemostat icon" width="112">
  <h1>Hemostat</h1>
  <p><strong>Clamp it down. Ship it fast.</strong><br>
  A portable Windows 10/11 app that shrinks videos and images under a hard size cap.</p>
  <p>
    <img alt="Platform" src="https://img.shields.io/badge/platform-Windows%2010%20%7C%2011-0078D6?style=flat-square">
    <img alt="Version" src="https://img.shields.io/badge/version-0.1.2-DC1F3A?style=flat-square">
    <img alt="Engine" src="https://img.shields.io/badge/engine-FFmpeg%20n9.1-1F6F43?style=flat-square">
    <img alt="UI" src="https://img.shields.io/badge/UI-Blood%20pkg%2Fui-8F1226?style=flat-square">
  </p>
</div>

![Hemostat after clamping a video](docs/screenshot-done.png)

## What is Hemostat?

Hemostat is a small desktop tool for uploading size limits: Discord, WhatsApp, Email, a form that only accepts
25 MB, or a specific folder quota. Pick one or more videos or images, set a target size, and Hemostat produces
new files that fit under that target.

- **Hard cap, actually enforced.** After every encode Hemostat checks the real output file size. If it is over the
  target, the file is re-encoded with a tighter budget; an oversized result is never saved under the final name.
- **Fast first, exact when needed.** Videos try the GPU first (NVIDIA NVENC, Intel Quick Sync, AMD AMF) and fall
  back to CPU two-pass x264/x265 when necessary.
- **Videos and images in one place.** Images are compressed entirely in-process (no external tools): JPEG quality
  search, or lossless PNG/WebP with step-down resizing.
- **Portable.** One folder, no installer, no admin rights, no accounts. The bundled FFmpeg engine already ships
  inside the release archive.
- **Quiet, responsive UI.** Encoding runs in a detached worker process, so the window stays usable. Stop cancels
  the batch, and closing the window stops the worker and its encoder.

## Screenshots

| Encoding a video | Images tab |
|---|---|
| ![Progress while encoding](docs/screenshot-encoding.png) | ![Image settings](docs/screenshot-images.png) |

## Download and run

Grab the latest portable archive from the [Releases page](https://github.com/salehefx/hemostat/releases/latest).

1. Download `Hemostat-0.1.2-win64.zip` and extract it anywhere.
2. Keep the folder structure intact and run `hemostat.exe` from inside the extracted folder.
3. Add files, choose a target, press **Clamp**.

```
Hemostat-0.1.2-win64\
  hemostat.exe
  vcruntime140.dll
  assets\logo.png
  engine\bin\ffmpeg.exe
  engine\bin\ffprobe.exe
  engine\bin\hemostat_worker.exe
  engine\bin\vcruntime140.dll
  engine\BUILD_INFO.txt
  engine\licenses\
  README.txt
  THIRD-PARTY-NOTICES.txt
```

**Requirements:** Windows 10 or 11 (64-bit). No installation, no VC++ Redistributable and no separate
downloads are needed — the Microsoft C++ runtime DLL the app uses is bundled in the archive.

## How it works

### Hard target sizes

1. Hemostat probes the source (resolution, duration, frame rate, audio, HDR) and plans a bitrate budget that
   leaves room for MP4 container overhead.
2. It encodes a first pass with the chosen encoder (GPU by default, or CPU exact two-pass).
3. The finished file is measured. If it is over the target, Hemostat retries:
   - lower the video bitrate,
   - fall back to CPU two-pass x264/x265 if the GPU path failed or overshot,
   - step the resolution down (2160p → 1920p → 1600p → 1280p → 1024p → 854p → 640p → 480p) and replan,
   - drop the audio track if the audio stream itself cannot be encoded (the card says "audio dropped").
4. Only a file that measures at or under the target is renamed from its temporary `.part` file to the final name.

Files that are already at or under the target are kept untouched and marked **Already fits**.

### Clamp settings

**Videos**

| Setting | Options |
|---|---|
| Fit under | Discord 20 MB · Nitro 50 MB · WhatsApp 16 MB · Messenger 25 MB · Email 18 MB · Custom (1–2000 MB) |
| Codec | Auto (H.264), H.264, H.265 |
| Resolution | Auto, Source, 1080p, 720p, 480p |
| Encoder | Auto (GPU) — NVENC / Quick Sync / AMF with CPU fallback — or CPU exact (two-pass) |
| Audio | Keep audio track on/off (AAC, mono/stereo, 128/96/64 kbps depending on budget) |

**Images**

| Setting | Options |
|---|---|
| Fit under | 2 MB · 1 MB · 500 KB · 200 KB · 100 KB · Custom (20–100000 KB) |
| Max dimension | Source, 2560, 1920, 1280, 800 px (never upscaled) |
| Format | Auto, JPEG, PNG (lossless), WebP (lossless) |

- **JPEG** quality is binary-searched (92 down to 38) at the chosen dimensions before shrinking further.
- **PNG / WebP** are lossless; when a photo-like PNG is too large, dimensions step down (85% per step, down to
  a 96 px long edge) until it fits.
- **Auto** picks JPEG for photos and PNG or lossless WebP for graphics with transparency.
- EXIF orientation is applied (JPEG, PNG `eXIf`, WebP `EXIF`); metadata is stripped by re-encoding.
- Animated GIF/WebP sources are saved as a still first frame; the card notes "first frame".

### Input and output

| | Accepted input | Output |
|---|---|---|
| Video containers | MP4, MOV, M4V, MKV, WEBM, AVI, FLV, 3GP | MP4 (`<name>_shrunk.mp4`) |
| Video codecs | H.264, H.265, VP9, AV1, MJPEG, MPEG-4 (as supported by the bundled FFmpeg build) | H.264 or H.265 |
| Audio | First audio stream (AAC and common codecs the engine decodes) | AAC mono/stereo |
| Images | JPEG, PNG, WebP, BMP, GIF (first frame), QOI, PPM | JPEG, PNG or WebP (`<name>_shrunk.<ext>`) |
| HDR video | HDR10 / HLG sources are tone-mapped to SDR before encoding | SDR H.264/H.265 |

Other details:

- **File picker:** the dialog opens with an **All files (\*.\*)** filter so nothing is hidden by extension;
  **Supported files** and per-extension filters are also available. Unsupported types are skipped with a
  message after selection.
- **Open the folder:** finished cards have a **Folder** button that opens the output folder with the file selected.
- **Open folder when done:** the switch under Save to opens the output folder once a batch finishes cleanly
  (no failures or cancels). It is remembered between launches.
- **Save to** defaults to beside each original. **Change…** picks one folder for the batch, **Reset** switches
  back; the choice is remembered between launches.
- Output names never overwrite existing files: collisions get `-2`, `-3`, and so on.
- **Copy** puts the finished file on the clipboard (ready for Ctrl+V in a chat).
- **Stop** cancels the current batch. Closing the window mid-run also cancels and cleans up.
- **Drag and drop:** drop files anywhere on the window to add them. **Paste** adds files copied in Explorer.
- Settings are stored in `%LOCALAPPDATA%\Hemostat\settings.ini`.

## Build from source

Hemostat is written in [Blood](https://github.com/anomalyco/blood) (language version 0.0.25) with the `pkg/ui`
toolkit and the `pkg/image` library. The Windows build uses Clang/lld from LLVM and PowerShell 5.1+ for packaging.

```powershell
$env:Path = "$env:LOCALAPPDATA\Programs\Blood\bin;C:\Program Files\LLVM\bin;" + $env:Path

blood check
blood test app/core.blood
blood test app/model.blood
blood test app/store.blood
blood test app/images.blood
blood test app/video.blood

blood build hemostat.main -o .\hemostat.exe
blood build hemostat.worker.main -o .\engine\bin\hemostat_worker.exe

powershell -File tools\package.ps1     # -> dist\Hemostat-0.1.2-win64.zip
```

The FFmpeg binaries (`engine\bin\ffmpeg.exe`, `engine\bin\ffprobe.exe`) are not built from this repository; see
[`engine\ENGINE_INFO.md`](engine/ENGINE_INFO.md) and [`engine\BUILD_INFO.txt`](engine/BUILD_INFO.txt) for the exact
minimal build, checksums and capabilities.

### Project layout

| Path | Purpose |
|---|---|
| `app\main.blood` | Entry point: anchors the working folder, loads the header logo, opens the window and runs the UI loop. |
| `app\controller.blood` | App state, messages, file add/paste, worker job files, status polling, heartbeats, settings, shutdown. |
| `app\view.blood` | All drawing: queue cards, settings panels, capillary progress bar, animations, custom controls. |
| `app\model.blood` | Shared `Item` / `Settings` types, presets, validation and index mappings. |
| `app\worker.blood` | Background worker: parses the job file, runs encodes/retries, writes status, handles cancel. |
| `app\core.blood` | Bitrate budgeting, resolution/frame-rate ladder, output naming helpers. |
| `app\images.blood` | Image compression: EXIF orientation, JPEG quality search, PNG/WebP lossless resize. |
| `app\video.blood` | Hardware encoder detection, FFmpeg argument builders, progress/log parsing. |
| `app\probe.blood` | Media probing (ffprobe for video, header inspection for images). |
| `app\store.blood` | Engine/asset paths, filesystem helpers, unique output names, temp dirs. |
| `app\native\paths.c` | Tiny Win32 helper that anchors the working directory to the app folder. |
| `vendor\windesk` | Vendored desktop integration (file/folder dialogs, reveal, clipboard). |
| `engine\` | Bundled FFmpeg build metadata and licence texts. |
| `tools\` | Packaging script and UI automation tests. |

### Tests

- **Unit tests** (23) are inline in `app\core.blood`, `app\model.blood`, `app\store.blood`, `app\images.blood`
  and `app\video.blood`; run them with the `blood test` commands above.
- **End-to-end UI automation** lives in `tools\`: `ui_flows_test.ps1` (audio, Auto GPU, images, Save-to, foreign
  working directory, Cancel, Copy/Show), `ui_demo_real.ps1` (real 30 MB clip encode + screenshots),
  `ui_lifecycle_test.ps1` (close-window cancel, killed-worker watchdog) and `pkg_smoke.ps1` (extracted release
  archive smoke test). They use the fixtures in `tests\fixtures\` (kept out of Git).

## Limitations

- Windows 10/11 64-bit only.
- Probing runs on the UI thread; a batch of slow or network-hosted files can pause the window briefly while it
  reads metadata.
- Audio is re-encoded to a single AAC mono/stereo track; surround is downmixed to stereo.
- HDR sources are converted to SDR; HDR output is not produced.
- Animated GIF/WebP become still first frames.

## Third-party components and licensing

Hemostat bundles **FFmpeg n9.1** (`ffmpeg.exe`, `ffprobe.exe`) from the minimal GPL build by
[ffmpeg-minimal-builds](https://github.com/SimpNick6703/ffmpeg-minimal-builds), including libx264, libx265, AAC,
NVENC/QSV/AMF support, dav1d, zlib and zimg. Licence texts and build details are in `engine\licenses\`,
`engine\BUILD_INFO.txt` and [`THIRD-PARTY-NOTICES.txt`](THIRD-PARTY-NOTICES.txt).

The archive also carries Microsoft's **vcruntime140.dll** (Visual C++ Runtime) next to `hemostat.exe` and in
`engine\bin`, so the app starts on a clean Windows install without the VC++ Redistributable.

Hemostat's own source code does not currently include a licence file; all rights are reserved by the author
unless stated otherwise.
