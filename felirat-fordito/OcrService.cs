using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
using Windows.Globalization;
using Windows.Graphics.Imaging;
using Windows.Media.Ocr;

namespace FeliratFordito;

/// <summary>A Windows beépített szövegfelismerője (OCR).</summary>
public sealed class OcrService
{
    private readonly OcrEngine? _engine;

    public bool Available => _engine != null;
    public bool IsEnglish { get; }
    public string LanguageName { get; }
    public int MaxDimension => (int)OcrEngine.MaxImageDimension;

    public OcrService()
    {
        try
        {
            var en = new Language("en-US");
            if (OcrEngine.IsLanguageSupported(en))
            {
                _engine = OcrEngine.TryCreateFromLanguage(en);
            }
            if (_engine == null)
            {
                foreach (var l in OcrEngine.AvailableRecognizerLanguages)
                {
                    if (l.LanguageTag.StartsWith("en", StringComparison.OrdinalIgnoreCase))
                    {
                        _engine = OcrEngine.TryCreateFromLanguage(l);
                        break;
                    }
                }
            }
            IsEnglish = _engine != null;
            _engine ??= OcrEngine.TryCreateFromUserProfileLanguages();
        }
        catch
        {
            _engine = null;
        }
        LanguageName = _engine?.RecognizerLanguage.DisplayName ?? "nincs";
    }

    public async Task<string> ReadAsync(Bitmap bmp)
    {
        if (_engine == null) return "";
        using var ms = new MemoryStream();
        bmp.Save(ms, ImageFormat.Bmp);
        ms.Position = 0;
        using var ras = ms.AsRandomAccessStream();
        var decoder = await BitmapDecoder.CreateAsync(ras);
        using var sb = await decoder.GetSoftwareBitmapAsync(BitmapPixelFormat.Bgra8, BitmapAlphaMode.Premultiplied);
        var result = await _engine.RecognizeAsync(sb);
        return string.Join("\n", result.Lines.Select(l => l.Text));
    }

    /// <summary>
    /// Felnagyítja a képet (jobb felismerés), és ha kérik, csak a világos (fehér) betűket hagyja meg:
    /// fekete betű fehér alapon – így a játék háttere nem zavarja az OCR-t.
    /// </summary>
    public static Bitmap Prepare(Bitmap src, bool whiteTextOnly, int threshold, int maxDim)
    {
        double scale = Math.Min(2.0, (double)maxDim / Math.Max(src.Width, src.Height));
        int w = Math.Max(1, (int)(src.Width * scale));
        int h = Math.Max(1, (int)(src.Height * scale));
        var dst = new Bitmap(w, h, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(dst))
        {
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.DrawImage(src, 0, 0, w, h);
        }
        if (!whiteTextOnly) return dst;

        var rect = new Rectangle(0, 0, w, h);
        var data = dst.LockBits(rect, ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
        try
        {
            int bytes = Math.Abs(data.Stride) * h;
            var buf = new byte[bytes];
            Marshal.Copy(data.Scan0, buf, 0, bytes);
            for (int i = 0; i + 3 < bytes; i += 4)
            {
                int b = buf[i], gr = buf[i + 1], r = buf[i + 2];
                int lum = (299 * r + 587 * gr + 114 * b) / 1000;
                byte v = lum >= threshold ? (byte)0 : (byte)255;
                buf[i] = v;
                buf[i + 1] = v;
                buf[i + 2] = v;
                buf[i + 3] = 255;
            }
            Marshal.Copy(buf, 0, data.Scan0, bytes);
        }
        finally
        {
            dst.UnlockBits(data);
        }
        return dst;
    }
}
