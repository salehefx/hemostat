# Hemostat bundled video engine — verification report

Verified on this Windows machine on 2026-12-27 (local time).
Engine files live under `D:\Projects\vc\engine\`.

## 1. Source

- Release page: https://github.com/SimpNick6703/ffmpeg-minimal-builds/releases/tag/ffmpeg-n9.1
- Asset: `ffmpeg-minimal-win-x86_64.zip`
- Download URL: https://github.com/SimpNick6703/ffmpeg-minimal-builds/releases/download/ffmpeg-n9.1/ffmpeg-minimal-win-x86_64.zip
- Downloaded size: **18,402,535 bytes**
- SHA-256 of downloaded zip:
  `294fa9394506813ba26b57ed28b846e5287c9f376c0a1e498c86e2b14cbccffb`
- Cross-check: GitHub Releases API (`releases/tags/ffmpeg-n9.1`, asset `ffmpeg-minimal-win-x86_64.zip`)
  reports size `18402535` and digest
  `sha256:294fa9394506813ba26b57ed28b846e5287c9f376c0a1e498c86e2b14cbccffb` — **exact match**.
- Download note: `curl.exe -L --fail --retry 5` first attempt hit the 300 s timeout at 16.8 MB; the
  automatic retry re-downloaded the full file successfully (HTTP 200, 18,402,535 bytes). No mirror was used.
- Build provenance (`BUILD_INFO.txt`): FFmpeg n9.1 (commit `74e4393595cf2b5857f0da925c4e0dd74ea306e5`),
  built by GitHub Actions run 44947505593, license GPL-3.0-or-later (`--enable-gpl --enable-version3`).
  `BUILD_INFO.txt` and `licenses/` (9 files) are copied to `D:\Projects\vc\engine\`.

## 2. Final files (sizes and SHA-256)

| File | Size (bytes) | SHA-256 |
|---|---:|---|
| `D:\Projects\vc\engine\bin\ffmpeg.exe` | 35,581,952 | `321c7af6753038e03b2e83cf924672f466c17339c9937646a7ed861490ac6ffc` |
| `D:\Projects\vc\engine\bin\ffprobe.exe` | 35,419,136 | `f37ce6d5677679dc4b2b421464b5fb31b9df3b28ce53d038b1c7bf506fcd1099` |
| `D:\Projects\vc\engine\BUILD_INFO.txt` | 2,892 | — |
| `D:\Projects\vc\engine\licenses\` | 9 files | — |

License files: `AMF-LICENSE.txt`, `dav1d-COPYING`, `dav1d-PATENTS`, `FFmpeg-COPYING.GPLv2`,
`FFmpeg-COPYING.GPLv3`, `FFmpeg-LICENSE.md`, `libvpl-LICENSE`, `nv-codec-headers-LICENSE.txt`, `zlib-LICENSE`.

## 3. `ffmpeg -version` (exact first lines)

```
ffmpeg version n9.1 Copyright (c) 2000-2026 the FFmpeg developers
built with gcc 16.2.0 (Rev7, Built by MSYS2 project)
configuration: --target-os=mingw64 --arch=x86_64 --pkg-config-flags=--static --extra-cflags=-O3 --extra-ldflags='-static -static-libgcc -static-libstdc++' --extra-libs='-lstdc++ -lm -lpthread' --disable-shared --enable-static --disable-everything --disable-doc --disable-debug --disable-network --disable-autodetect --enable-small --enable-w32threads --enable-gpl --enable-version3 --enable-zlib --enable-ffmpeg --enable-ffprobe --enable-avcodec --enable-avformat --enable-avfilter --enable-avdevice --enable-swscale --enable-swresample --enable-libx264 --enable-libx265 --enable-cuda --enable-nvenc --enable-nvdec --enable-ffnvcodec --enable-cuda-llvm --enable-amf --enable-libvpl --enable-libzimg --enable-libdav1d --enable-d3d11va --enable-dxva2 --enable-hwaccel='h264_nvdec,hevc_nvdec,av1_nvdec,h264_d3d11va,hevc_d3d11va,av1_d3d11va,h264_dxva2,hevc_dxva2,av1_dxva2' --enable-filter='fps,scale,format,hwupload,hwupload_cuda,hwdownload,hwmap,null,color,scale_cuda,scale_qsv,vpp_qsv,vpp_amf,zscale,tonemap,aresample,aformat,anull' --enable-indev=lavfi --enable-demuxer='mov,matroska,avi,flv,concat,rawvideo' --enable-muxer='mp4,matroska,null,rawvideo' --enable-parser='h264,hevc,av1,aac,opus,ac3' --enable-decoder='h264,hevc,av1,libdav1d,vp9,mjpeg,mpeg4,aac,mp3,opus,flac,vorbis,ac3,eac3,pcm_s16le,pcm_s24le,pcm_f32le,rawvideo,wrapped_avframe' --enable-encoder='libx264,libx265,h264_nvenc,hevc_nvenc,h264_amf,hevc_amf,h264_qsv,hevc_qsv,rawvideo,wrapped_avframe,aac' --enable-bsf='aac_adtstoasc,extract_extradata,h264_mp4toannexb,null' --enable-protocol='file,pipe'
libavutil      61. 19.100 / 61. 19.100
libavcodec     63. 24.100 / 63. 24.100
libavformat    63. 16.100 / 63. 16.100
libavdevice    63.  5.100 / 63.  5.100
libavfilter    12.  8.100 / 12.  8.100
libswscale     10.  5.100 / 10.  5.100
libswresample   7.  6.100 /  7.  6.100
```

`ffprobe -version` first line: `ffprobe version n9.1 Copyright (c) 2007-2026 the FFmpeg developers`
(same build configuration and library versions as above). Both commands exit 0.

## 4. Actual capability inventory (from binary output, not assumed)

### Encoders — `ffmpeg -hide_banner -encoders` (11 encoders total)

```
 V....D libx264               (codec h264)
 V....D h264_amf              (codec h264)
 V....D h264_nvenc            (codec h264)
 V..... h264_qsv              (codec h264)
 V....D libx265               (codec hevc)
 V....D hevc_amf              (codec hevc)
 V....D hevc_nvenc            (codec hevc)
 V..... hevc_qsv              (codec hevc)
 VF...D rawvideo
 V..... wrapped_avframe
 A....D aac
```

| Requested encoder | Status |
|---|---|
| libx264 (H.264 software) | PRESENT |
| libx265 (HEVC software) | PRESENT |
| h264_nvenc | PRESENT (compile-time; fails at runtime on this machine, see §7) |
| hevc_nvenc | PRESENT (compile-time; untested at runtime) |
| h264_qsv | PRESENT (works on this machine, see §7) |
| hevc_qsv | PRESENT (compile-time; untested at runtime) |
| h264_amf | PRESENT (compile-time; fails at runtime on this machine, see §7) |
| hevc_amf | PRESENT (compile-time; untested at runtime) |
| AAC encoder | PRESENT (`aac`, native FFmpeg AAC) |

### Decoders — `ffmpeg -hide_banner -decoders` (19 decoders total)

```
 V..... libdav1d              (codec av1)
 V....D av1
 V...BD h263
 VFS..D h264
 VFS..D hevc
 V....D mjpeg
 VF..BD mpeg4
 V..... rawvideo
 VFS..D vp9
 V..... wrapped_avframe
 A....D aac
 A....D ac3
 A....D eac3
 AF...D flac
 A....D mp3
 A....D opus
 A....D pcm_f32le
 A....D pcm_s16le
 A....D pcm_s24le
 A....D vorbis
```

H.264 (`h264`), HEVC (`hevc`), AV1 (`av1`, `libdav1d`), VP9, MJPEG, MPEG-4 and AAC/MP3/Opus/FLAC/Vorbis/
AC3/EAC3/PCM audio decoders are present.

### Filters — `ffmpeg -hide_banner -filters` (30 filters total)

```
 aformat, anull, aresample, atrim, alphamerge, crop, format, fps, hflip, hwdownload, hwmap, hwupload,
 hwupload_cuda, null, rotate, scale, vpp_amf, scale_cuda, scale_qsv, tonemap, transpose, trim, vflip,
 vpp_qsv, zscale, color, abuffer, buffer, abuffersink, buffersink
```

| Requested filter | Status |
|---|---|
| `scale` | PRESENT |
| `zscale` | PRESENT |
| `tonemap` | PRESENT |
| `vpp_qsv` | PRESENT |
| `scale_cuda` | PRESENT |
| `vpp_amf` | PRESENT |
| `scale_qsv` (bonus) | PRESENT |

All six requested filters (plus `scale_qsv`) are compiled in.

### Container / protocol support actually present

- Demuxers: `avi`, `concat`, `flv`, `lavfi` (device), `matroska,webm`, `mov,mp4,m4a,3gp,3g2,mj2`, `rawvideo`.
- Muxers: `matroska`, `mov`, `mp4`, `null`, `rawvideo`.
- Protocols: `file`, `pipe`. Network is disabled.

### Important limitations found (must know when building the app pipeline)

- **No `testsrc2` / `testsrc` / `smptebars` / `sine` / `anullsrc` / `aevalsrc` filters.** The `lavfi`
  input device exists, but the only synthetic video source is `color` (`-f lavfi -i color=...`).
  There is **no synthetic audio source usable from the CLI** (`abuffer` has no duration option and
  simply hangs waiting for frames pushed via the API). Audio must come from a real file/container
  (e.g. PCM in AVI/WAV-in-MOV) or be produced externally.
- **No WAV demuxer** (`wav` is not in the demuxer list). PCM audio can be carried in AVI, MOV/MP4 or
  Matroska. PCM decoders (`pcm_s16le`, `pcm_s24le`, `pcm_f32le`) are present.
- **Only one audio encoder: `aac`.** No MP3/Opus/FLAC/AC3 encoders.
- No `-f wav` muxer, no image2 demuxer/muxer, no `movie=` filter, no `overlay`/`drawtext`/`subtitles` filters.
  Frame extraction to still images (`.png`/`.jpg` via image2) is **not** possible with this build.

## 5. Software encode end-to-end test (real run)

Because `testsrc2` and `sine` are not in this build, the synthetic input was adapted:

- Video: `-f lavfi -i color=c=blue:s=1280x720:r=30:d=3` (available synthetic video source).
- Audio: a 3.0 s, 48 kHz, stereo, 16-bit PCM sine (440 Hz) AVI generated for the test
  (`pcm_s16le`, verified by ffprobe), since no lavfi audio source exists.

Command actually run (exit code 0, 1.07 s wall time):

```
ffmpeg -hide_banner -y -f lavfi -i "color=c=blue:s=1280x720:r=30:d=3" -i test-audio.avi -t 3 \
  -c:v libx264 -preset medium -crf 23 -pix_fmt yuv420p \
  -c:a aac -b:a 128k -movflags +faststart \
  -progress pipe:1 -nostats test-out.mp4
```

Result: `D:\Projects\vc\engine\test-out.mp4`, **13,524 bytes** (> 0), verified with ffprobe:

- format: `mov,mp4,m4a,3gp,3g2,mj2`, start 0.000000, duration 3.000000 s, size 13,524, overall bitrate 36,064
- video stream #0: `h264`, profile 100 (High), 1280x720, yuv420p, 30/1 fps, 90 frames
  (`nb_read_frames=90`), bit_rate 11,858
- audio stream #1: `aac`, profile 1 (LC), 48000 Hz, stereo, 25 frames, bit_rate 92,340
- libx264 log: `profile High, level 3.1, 4:2:0, 8-bit`, `264 - core 165 r3222M b35605a`; AAC log:
  `Qavg: 1.745` — real software encode + AAC + MP4 muxing works.
- Note: the video source was a flat-color frame, hence the very low bitrate (11.8 kb/s video). It still
  exercised the full libx264 encode, AAC encode, and MP4 mux path.

## 6. Progress output on stdout (`-progress pipe:1 -nostats`)

With the command in §5, stdout contained 12 lines (one progress block; the encode took 0.27 s, shorter
than the default 0.5 s reporting period):

```
frame=90
fps=0.00
stream_0_0_q=-1.0
bitrate=  36.9kbits/s
total_size=13524
out_time_us=2933333
out_time_ms=2933333
out_time=00:00:02.933333
dup_frames=0
drop_frames=0
speed=10.6x
progress=end
```

So `-progress pipe:1 -nostats` works as expected on Windows: key=value lines on stdout, ending with
`progress=end`. Longer encodes will emit repeated blocks terminated by `progress=continue` and a final
`progress=end`.

## 7. Hardware encoder tests on this machine

GPU present: **Intel(R) UHD Graphics 730** (driver 32.0.101.7095), the only video controller reported
(`Win32_VideoController`). No NVIDIA GPU/driver (`nvcuda.dll` absent) and no AMD GPU/driver
(`amfrt64.dll` absent).

Test command per encoder (0.2 s, 1280x720, 30 fps, 6 frames, lavfi `color=black`, output to null):

```
ffmpeg -hide_banner -y -nostdin -f lavfi -i "color=c=black:s=1280x720:r=30:d=0.2" -c:v <encoder> -f null -
```

| Encoder | Exit code | Result | Key messages |
|---|---:|---|---|
| `h264_nvenc` | -1 | **FAILED** | `[h264_nvenc] Cannot load nvcuda.dll`; `Error while opening encoder - maybe incorrect parameters such as bit_rate, rate, width or height.`; `Error sending frames to consumers: Operation not permitted`; `frame=0`; `Conversion failed!` |
| `h264_qsv` | 0 | **SUCCESS** | `Using the constant quantization parameter (CQP) by default...`; output `Video: h264, nv12(tv, progressive), 1280x720`; `frame=6`, `time=00:00:00.13`, elapsed 0.34 s |
| `h264_amf` | -1313558101 | **FAILED** | `[AMF] DLL amfrt64.dll failed to open`; `[h264_amf] Failed to create  hardware device context (AMF) : Unknown error occurred`; `Error while opening encoder...`; `frame=0`; `Conversion failed!` |

Additional confirmation: a real one-pass **`h264_qsv` MP4 + AAC** encode of the 3 s test clip also
succeeded (exit 0, 13,574 bytes, 90 h264 frames + 25 aac frames, duration 3.000000 s):

```
ffmpeg -hide_banner -y -i test-out.mp4 -c:v h264_qsv -b:v 2000k -maxrate 3000k -bufsize 4000k \
  -c:a aac -b:a 128k -movflags +faststart qsv-out.mp4
```

Summary: on this machine **QSV (Intel Quick Sync) hardware H.264 encoding works**; NVENC and AMF are
compiled in but cannot run here (no NVIDIA/AMD hardware or drivers).

## 8. Suggested minimal command lines

### A. Two-pass libx264 target-bitrate MP4 + AAC (software; works everywhere; verified syntax on this build)

```
ffmpeg -y -i input.mp4 -c:v libx264 -preset medium -b:v 5000k -pix_fmt yuv420p \
  -pass 1 -passlogfile ffpass -an -f null NUL

ffmpeg -y -i input.mp4 -c:v libx264 -preset medium -b:v 5000k -pix_fmt yuv420p \
  -pass 2 -passlogfile ffpass -c:a aac -b:a 192k -movflags +faststart output.mp4
```

- Replace `5000k` with the target video bitrate. Pass 1 discards video (`-an`, `-f null NUL`; `NUL` is
  the Windows null device, or use `-f null -`).
- `-passlogfile ffpass` emits `ffpass-0.log` and `ffpass-0.log.mbtree` in the working directory; keep
  them until pass 2 finishes, then delete them.
- Verified on this build: pass 1 exit 0, pass 2 exit 0, output 13,519 bytes (`h264` 1280x720 + `aac`).

### B. One-pass h264_nvenc target-bitrate MP4 + AAC (requires an NVIDIA GPU + driver; cannot run on this machine)

```
ffmpeg -y -i input.mp4 -c:v h264_nvenc -preset p5 -b:v 5000k -maxrate 8000k -bufsize 10000k \
  -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart output.mp4
```

- On this machine `h264_nvenc` fails with `Cannot load nvcuda.dll` (no NVIDIA GPU/driver).

### C. Working hardware equivalent on this machine (Intel Quick Sync; verified end-to-end)

```
ffmpeg -y -i input.mp4 -c:v h264_qsv -b:v 5000k -maxrate 8000k -bufsize 10000k \
  -c:a aac -b:a 192k -movflags +faststart output.mp4
```

- Verified here: exit 0, produced valid `h264` + `aac` MP4 (`nb_frames=90`, duration 3.000000 s).

## 9. Cleanup

The downloaded zip, temp extraction folder, generated test inputs, hardware test logs, progress
capture, `test-out.mp4`, `twopass-out.mp4` and `qsv-out.mp4` were deleted after recording the results
above. Final contents of `D:\Projects\vc\engine\`: `bin\ffmpeg.exe`, `bin\ffprobe.exe`,
`BUILD_INFO.txt`, `licenses\`, `ENGINE_INFO.md`.
