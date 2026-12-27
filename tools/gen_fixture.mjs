// Generates a synthetic moving-noise clip for Hemostat's end-to-end tests.
// Usage: node tools/gen_fixture.mjs <ffmpeg.exe> <out.mp4> [seconds]
import { spawn } from "node:child_process";
const [, , ffmpeg, out, secsArg] = process.argv;
const seconds = Number(secsArg || "8");
const w = 960, h = 540, fps = 30, frames = seconds * fps;
const args = [
  "-hide_banner", "-loglevel", "error", "-y",
  "-f", "rawvideo", "-pix_fmt", "rgba", "-s", `${w}x${h}`, "-r", String(fps), "-i", "pipe:0",
  "-c:v", "libx264", "-preset", "veryfast", "-crf", "16", "-pix_fmt", "yuv420p",
  "-movflags", "+faststart", out,
];
const ff = spawn(ffmpeg, args, { stdio: ["pipe", "inherit", "inherit"] });
let seed = 0x12345678;
function rnd() { seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0; return seed; }
const buf = Buffer.alloc(w * h * 4);
let f = 0;
function writeFrame() {
  if (f >= frames) { ff.stdin.end(); return; }
  const t = f / frames;
  let p = 0;
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const n = (rnd() & 63) - 32;
      buf[p++] = Math.max(0, Math.min(255, ((x * 255 / w) + t * 160 + n) | 0));
      buf[p++] = Math.max(0, Math.min(255, ((y * 255 / h) + Math.sin((x + f * 4) * 0.02) * 60 + n) | 0));
      buf[p++] = Math.max(0, Math.min(255, ((((x ^ y) + f * 7) & 255) * 0.6 + 70 + n) | 0));
      buf[p++] = 255;
    }
  }
  f++;
  if (!ff.stdin.write(buf)) ff.stdin.once("drain", writeFrame);
  else setImmediate(writeFrame);
}
ff.on("exit", (code) => process.exit(code ?? 0));
writeFrame();
