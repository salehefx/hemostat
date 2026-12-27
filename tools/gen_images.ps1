Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class FixtureGen {
    static Bitmap MakePhoto(int w, int h, int seed) {
        var bmp = new Bitmap(w, h, PixelFormat.Format24bppRgb);
        var rect = new Rectangle(0, 0, w, h);
        var data = bmp.LockBits(rect, ImageLockMode.WriteOnly, PixelFormat.Format24bppRgb);
        byte[] buf = new byte[data.Stride * h];
        var rnd = new Random(seed);
        // keep noise cheap: build 2x2 noise tiles blended with smooth gradients
        int nw = 512, nh = 512;
        byte[] nr = new byte[nw * nh], ng = new byte[nw * nh], nb = new byte[nw * nh];
        rnd.NextBytes(nr); rnd.NextBytes(ng); rnd.NextBytes(nb);
        for (int y = 0; y < h; y++) {
            double fy = (double)y / h;
            int row = y * data.Stride;
            for (int x = 0; x < w; x++) {
                double fx = (double)x / w;
                // sky -> sea -> warm foreground gradient
                double r, g, b;
                if (fy < 0.55) {
                    double t = fy / 0.55;
                    r = 30 + 150 * t; g = 70 + 110 * t; b = 170 - 30 * t;
                } else {
                    double t = (fy - 0.55) / 0.45;
                    r = 180 - 80 * t; g = 180 - 90 * t; b = 140 - 100 * t;
                }
                // sun glow
                double dx = fx - 0.72, dy = fy - 0.28;
                double d2 = dx * dx + dy * dy;
                double glow = Math.Exp(-d2 * 60.0);
                r += 80 * glow; g += 60 * glow; b += 20 * glow;
                // hills silhouette
                double ridge = 0.62 + 0.06 * Math.Sin(fx * 9.0) + 0.03 * Math.Sin(fx * 23.0 + 1.3);
                if (fy > ridge) { r *= 0.35; g *= 0.42; b *= 0.38; }
                int ix = x & (nw - 1), iy = y & (nh - 1);
                int idx = iy * nw + ix;
                // periodic noise field (tiled 512px, bilinear-ish via averaging neighbors to hide tiling)
                double n = ((nr[idx] + nr[(ix + 1) & (nw - 1) + iy * nw] + nr[ix + ((iy + 1) & (nh - 1)) * nw]) / 3.0 - 127.5) * 0.42;
                r += n + (ng[idx] - 127.5) * 0.08;
                g += n;
                b += n + (nb[idx] - 127.5) * 0.10;
                int o = row + x * 3;
                buf[o] = Clamp(b); buf[o + 1] = Clamp(g); buf[o + 2] = Clamp(r);
            }
        }
        Marshal.Copy(buf, 0, data.Scan0, buf.Length);
        bmp.UnlockBits(data);
        return bmp;
    }
    static byte Clamp(double v) { int i = (int)v; if (i < 0) return 0; if (i > 255) return 255; return (byte)i; }

    static Bitmap MakeUI(int w, int h, int seed, bool alpha) {
        var bmp = new Bitmap(w, h, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(bmp)) {
            g.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
            g.Clear(alpha ? Color.Transparent : Color.FromArgb(255, 14, 14, 18));
            var rnd = new Random(seed);
            if (alpha) {
                using (var b = new System.Drawing.Drawing2D.LinearGradientBrush(new Rectangle(0, 0, w, h), Color.FromArgb(235, 220, 40, 80), Color.FromArgb(90, 40, 60, 200), 45f))
                    g.FillEllipse(b, 80, 60, w - 160, h - 120);
            } else {
                using (var b = new System.Drawing.SolidBrush(Color.FromArgb(255, 15, 15, 18))) g.FillRectangle(b, 0, 0, w, h);
            }
            var fonts = new[] { "Segoe UI", "Consolas", "Segoe UI Semibold" };
            for (int i = 0; i < 160; i++) {
                int c = rnd.Next(0, 5);
                Color col = c == 0 ? Color.FromArgb(230, 40, 60) : c == 1 ? Color.FromArgb(90, 200, 140) : c == 2 ? Color.FromArgb(240, 200, 90) : c == 3 ? Color.FromArgb(220, 220, 230) : Color.FromArgb(110, 150, 230);
                using (var b = new SolidBrush(col))
                using (var f = new Font(fonts[rnd.Next(fonts.Length)], rnd.Next(14, 46), rnd.Next(2) == 0 ? FontStyle.Regular : FontStyle.Bold))
                    g.DrawString("Hemostat " + (i * 37 % 1000), f, b, rnd.Next(0, w - 260), rnd.Next(0, h - 60));
                if (i % 3 == 0)
                    using (var p = new Pen(col, rnd.Next(2, 7)))
                        g.DrawRectangle(p, rnd.Next(0, w - 120), rnd.Next(0, h - 120), rnd.Next(30, 110), rnd.Next(30, 110));
            }
            // deterministic pixel dither to inflate PNG size like a real photo capture
            for (int y = 0; y < h; y += 3) for (int x = 0; x < w; x += 3) {
                if (rnd.Next(3) == 0) bmp.SetPixel(x, y, Color.FromArgb(alpha ? (byte)rnd.Next(120, 255) : (byte)255, (byte)rnd.Next(256), (byte)rnd.Next(256), (byte)rnd.Next(256)));
            }
        }
        return bmp;
    }

    public static void Run(string dir) {
        System.IO.Directory.CreateDirectory(dir);
        using (var photo = MakePhoto(3000, 2000, 1234)) SaveJpeg(photo, System.IO.Path.Combine(dir, "photo-large.jpg"), 92);
        using (var ui = MakeUI(2200, 1400, 77, false)) ui.Save(System.IO.Path.Combine(dir, "shot-large.png"), ImageFormat.Png);
        using (var al = MakeUI(1400, 1000, 99, true)) al.Save(System.IO.Path.Combine(dir, "alpha-large.png"), ImageFormat.Png);
        // small jpeg well under the 500 KB preset (already fits path)
        using (var small = MakePhoto(640, 427, 5)) SaveJpeg(small, System.IO.Path.Combine(dir, "small.jpg"), 70);
    }
    static void SaveJpeg(Bitmap bmp, string path, long quality) {
        var enc = Array.Find(ImageCodecInfo.GetImageEncoders(), e => e.MimeType == "image/jpeg");
        var ps = new EncoderParameters(1);
        ps.Param[0] = new EncoderParameter(System.Drawing.Imaging.Encoder.Quality, quality);
        bmp.Save(path, enc, ps);
    }
}
"@
[FixtureGen]::Run("D:\Projects\vc\tests\fixtures\images")
Get-ChildItem "D:\Projects\vc\tests\fixtures\images" | Select-Object Name, Length | Format-Table -AutoSize | Out-String
