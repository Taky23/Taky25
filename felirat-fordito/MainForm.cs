using System.Diagnostics;
using System.Drawing.Imaging;
using System.Globalization;

namespace FeliratFordito;

public sealed class MainForm : Form
{
    private const int HotkeyToggle = 1;
    private const int HotkeyRegion = 2;

    private readonly Settings _s = Settings.Load();
    private readonly OcrService _ocr = new();
    private readonly TranslationCache _cache = new(Settings.Dir);
    private readonly OverlayForm _overlay = new();
    private readonly System.Windows.Forms.Timer _timer = new();
    private static readonly CultureInfo Hu = CultureInfo.GetCultureInfo("hu-HU");

    private bool _running;
    private bool _busy;
    private bool _selecting;
    private string _candidate = "";
    private string _shown = "";
    private DateTime _lastSeen = DateTime.MinValue;
    private long _sessionChars;

    private readonly TextBox _key = new() { Width = 380, UseSystemPasswordChar = true };
    private readonly CheckBox _showKey = new() { Text = "Mutasd", AutoSize = true, Margin = new Padding(6, 6, 0, 0) };
    private readonly Label _keyInfo = Lbl("");
    private readonly Label _regionInfo = Lbl("");
    private readonly ComboBox _pos = new() { DropDownStyle = ComboBoxStyle.DropDownList, Width = 300 };
    private readonly NumericUpDown _fontSize = new() { Minimum = 10, Maximum = 72, Width = 70 };
    private readonly NumericUpDown _opacity = new() { Minimum = 30, Maximum = 100, Width = 70 };
    private readonly CheckBox _filter = new() { Text = "Csak a világos (fehér) betűket olvassa (ajánlott)", AutoSize = true };
    private readonly NumericUpDown _threshold = new() { Minimum = 60, Maximum = 250, Width = 70 };
    private readonly Button _startBtn = new() { AutoSize = true, Padding = new Padding(16, 6, 16, 6) };
    private readonly Label _status = Lbl("");
    private readonly Label _ocrInfo = Lbl("");
    private readonly ListBox _log = new() { Width = 640, Height = 150, HorizontalScrollbar = true };
    private readonly PictureBox _preview = new()
    {
        Width = 640, Height = 80, SizeMode = PictureBoxSizeMode.Zoom, BorderStyle = BorderStyle.FixedSingle,
        BackColor = Color.White,
    };

    public MainForm()
    {
        Text = "Felirat Fordító – angol felirat magyarul";
        Font = new Font("Segoe UI", 10f);
        ClientSize = new Size(700, 820);
        MinimumSize = new Size(560, 500);
        StartPosition = FormStartPosition.CenterScreen;

        var tabs = new TabControl { Dock = DockStyle.Fill };
        var main = new TabPage("Beállítások");
        var help = new TabPage("Súgó / útmutató");
        tabs.TabPages.Add(main);
        tabs.TabPages.Add(help);
        Controls.Add(tabs);

        help.Controls.Add(new TextBox
        {
            Multiline = true, ReadOnly = true, ScrollBars = ScrollBars.Vertical, Dock = DockStyle.Fill,
            Text = HelpText.Text.Replace("\n", "\r\n"), Font = new Font("Segoe UI", 10.5f), BackColor = Color.White,
        });

        var flow = new FlowLayoutPanel
        {
            Dock = DockStyle.Fill, FlowDirection = FlowDirection.TopDown, WrapContents = false,
            AutoScroll = true, Padding = new Padding(14, 10, 14, 10),
        };
        main.Controls.Add(flow);

        // 1. DeepL
        var checkBtn = Btn("Kulcs ellenőrzése", async (_, _) => await CheckKeyAsync());
        flow.Controls.Add(Header("1. DeepL-kulcs"));
        flow.Controls.Add(Row(_key, _showKey, checkBtn));
        flow.Controls.Add(_keyInfo);

        // 2. Terület
        flow.Controls.Add(Header("2. A felirat helye a képernyőn"));
        var gtaBtn = Btn("GTA V Enhanced (sztorimód) – automatikus beállítás", (_, _) => ApplyGtaPreset());
        gtaBtn.Font = new Font("Segoe UI", 10f, FontStyle.Bold);
        flow.Controls.Add(Row(gtaBtn));
        flow.Controls.Add(Row(Btn("Terület kijelölése kézzel  (Ctrl+Alt+R)", (_, _) => SelectRegion()), _regionInfo));

        // 3. Megjelenés
        flow.Controls.Add(Header("3. Megjelenés"));
        _pos.Items.AddRange(new object[] { "Az angol felirat fölött", "Az angol felirat helyén (eltakarja)", "Az angol felirat alatt" });
        flow.Controls.Add(Row(Lbl("Hol jelenjen meg:", top: 6), _pos));
        flow.Controls.Add(Row(Lbl("Betűméret:", top: 6), _fontSize, Lbl("Háttér átlátszatlansága (%):", top: 6), _opacity));
        flow.Controls.Add(Row(_filter, Lbl("Fényesség-küszöb:", top: 6), _threshold));

        // 4. Indítás
        flow.Controls.Add(Header("4. Indítás"));
        _startBtn.Font = new Font("Segoe UI", 12f, FontStyle.Bold);
        _startBtn.Click += (_, _) => Toggle();
        flow.Controls.Add(Row(_startBtn, Btn("Próba egy képpel", async (_, _) => await TestOnceAsync())));
        flow.Controls.Add(_status);
        flow.Controls.Add(_ocrInfo);

        flow.Controls.Add(Header("Amit a program lát (próbánál és futás közben)"));
        flow.Controls.Add(_preview);
        flow.Controls.Add(Header("Legutóbbi fordítások"));
        flow.Controls.Add(_log);
        flow.Controls.Add(Row(
            Btn("Fordítás-memória törlése", (_, _) => { _cache.Clear(); SetStatus("A fordítás-memória törölve."); }),
            Btn("Beállítások mappa megnyitása", (_, _) => OpenFolder())));

        LoadValues();
        HookEvents();

        _timer.Tick += OnTick;
        UpdateStartButton();
        UpdateOcrInfo();
        SetStatus(_s.DeepLKey.Length == 0
            ? "Kezdd a Súgó fülön, vagy add meg a DeepL-kulcsot (1. lépés)."
            : "Kész. Indítás: Ctrl+Alt+T (játék közben is működik).");
    }

    // ---------- felépítés ----------

    private static Label Lbl(string text, bool bold = false, int top = 0) => new()
    {
        Text = text, AutoSize = true, MaximumSize = new Size(640, 0),
        Margin = new Padding(3, top, 3, 3),
        Font = bold ? new Font("Segoe UI", 11f, FontStyle.Bold) : null,
    };

    private static Label Header(string text)
    {
        var l = Lbl(text, bold: true);
        l.Margin = new Padding(0, 14, 0, 4);
        l.ForeColor = Color.FromArgb(120, 30, 90);
        return l;
    }

    private static Button Btn(string text, EventHandler onClick)
    {
        var b = new Button { Text = text, AutoSize = true, Padding = new Padding(6, 2, 6, 2) };
        b.Click += onClick;
        return b;
    }

    private static FlowLayoutPanel Row(params Control[] controls)
    {
        var p = new FlowLayoutPanel
        {
            AutoSize = true, FlowDirection = FlowDirection.LeftToRight, WrapContents = true,
            Margin = new Padding(0, 2, 0, 2), MaximumSize = new Size(660, 0),
        };
        p.Controls.AddRange(controls);
        return p;
    }

    private void LoadValues()
    {
        _key.Text = _s.DeepLKey;
        _pos.SelectedIndex = _s.Position switch { "over" => 1, "below" => 2, _ => 0 };
        _fontSize.Value = Math.Clamp(_s.FontSize, 10, 72);
        _opacity.Value = Math.Clamp(_s.BackgroundOpacity, 30, 100);
        _filter.Checked = _s.WhiteTextFilter;
        _threshold.Value = Math.Clamp(_s.Threshold, 60, 250);
        _threshold.Enabled = _s.WhiteTextFilter;
        UpdateRegionInfo();
        _overlay.Apply(_s);
    }

    private void HookEvents()
    {
        _showKey.CheckedChanged += (_, _) => _key.UseSystemPasswordChar = !_showKey.Checked;
        _key.TextChanged += (_, _) => { _s.DeepLKey = _key.Text.Trim(); _s.Save(); };
        _pos.SelectedIndexChanged += (_, _) =>
        {
            _s.Position = _pos.SelectedIndex switch { 1 => "over", 2 => "below", _ => "above" };
            SaveAndApply();
        };
        _fontSize.ValueChanged += (_, _) => { _s.FontSize = (int)_fontSize.Value; SaveAndApply(); };
        _opacity.ValueChanged += (_, _) => { _s.BackgroundOpacity = (int)_opacity.Value; SaveAndApply(); };
        _filter.CheckedChanged += (_, _) =>
        {
            _s.WhiteTextFilter = _filter.Checked;
            _threshold.Enabled = _filter.Checked;
            SaveAndApply();
        };
        _threshold.ValueChanged += (_, _) => { _s.Threshold = (int)_threshold.Value; SaveAndApply(); };
    }

    private void SaveAndApply()
    {
        _s.Save();
        _overlay.Apply(_s);
    }

    // ---------- gyorsbillentyűk ----------

    protected override void OnHandleCreated(EventArgs e)
    {
        base.OnHandleCreated(e);
        uint mods = Native.MOD_CONTROL | Native.MOD_ALT | Native.MOD_NOREPEAT;
        bool ok1 = Native.RegisterHotKey(Handle, HotkeyToggle, mods, (uint)Keys.T);
        bool ok2 = Native.RegisterHotKey(Handle, HotkeyRegion, mods, (uint)Keys.R);
        if (!ok1 || !ok2)
            BeginInvoke(new Action(() => SetStatus("Figyelem: a Ctrl+Alt+T / Ctrl+Alt+R gyorsbillentyűt egy másik program már használja. A gombok működnek.", true)));
    }

    protected override void WndProc(ref Message m)
    {
        if (m.Msg == Native.WM_HOTKEY)
        {
            int id = m.WParam.ToInt32();
            if (id == HotkeyToggle) Toggle();
            else if (id == HotkeyRegion) SelectRegion();
        }
        base.WndProc(ref m);
    }

    protected override void OnFormClosing(FormClosingEventArgs e)
    {
        _timer.Stop();
        Native.UnregisterHotKey(Handle, HotkeyToggle);
        Native.UnregisterHotKey(Handle, HotkeyRegion);
        _s.Save();
        _cache.Save();
        _overlay.Close();
        base.OnFormClosing(e);
    }

    // ---------- műveletek ----------

    private void Toggle()
    {
        if (_running)
        {
            _timer.Stop();
            _running = false;
            _overlay.HideText();
            UpdateStartButton();
            SetStatus("Leállítva.");
            return;
        }
        if (string.IsNullOrWhiteSpace(_s.DeepLKey))
        {
            SetStatus("Előbb add meg a DeepL-kulcsot (1. lépés).", true);
            return;
        }
        if (!_s.HasRegion)
        {
            SetStatus("Előbb jelöld ki a felirat helyét (2. lépés, Ctrl+Alt+R).", true);
            return;
        }
        if (!_ocr.Available)
        {
            SetStatus("Nincs elérhető szövegfelismerő a Windowsban. Lásd: Súgó, 3. lépés.", true);
            return;
        }
        _overlay.Apply(_s);
        _candidate = "";
        _shown = "";
        _timer.Interval = Math.Max(150, _s.IntervalMs);
        _timer.Start();
        _running = true;
        UpdateStartButton();
        SetStatus("Fut. A magyar felirat a játék fölött jelenik meg. Leállítás: Ctrl+Alt+T");
    }

    private void SelectRegion()
    {
        if (_selecting) return;
        _selecting = true;
        bool wasRunning = _running;
        if (wasRunning) { _timer.Stop(); _overlay.HideText(); }
        try
        {
            using var sel = new RegionSelector();
            if (sel.ShowDialog() == DialogResult.OK)
            {
                _s.Region = sel.Result;
                _s.Save();
                _overlay.Apply(_s);
                UpdateRegionInfo();
                SetStatus("Terület elmentve. Próbáld ki a „Próba egy képpel” gombbal, amikor felirat van a képernyőn.");
            }
        }
        finally
        {
            _selecting = false;
            _candidate = "";
            _shown = "";
            if (wasRunning) _timer.Start();
        }
    }

    /// <summary>
    /// GTA V (Enhanced és Legacy): a felirat és a küldetés-szöveg alul középen jelenik meg.
    /// A minitérkép a bal alsó sarokban van, ezért 18%-tól indul a terület.
    /// </summary>
    private void ApplyGtaPreset()
    {
        var b = Screen.PrimaryScreen!.Bounds;
        _s.Region = new Rectangle(
            b.X + (int)(b.Width * 0.18),
            b.Y + (int)(b.Height * 0.80),
            (int)(b.Width * 0.64),
            (int)(b.Height * 0.16));
        _s.WhiteTextFilter = true;
        _s.Threshold = 165;
        _s.Position = "above";
        _s.Save();
        _filter.Checked = true;
        _threshold.Value = 165;
        _pos.SelectedIndex = 0;
        _overlay.Apply(_s);
        UpdateRegionInfo();
        _candidate = "";
        _shown = "";
        SetStatus("GTA V beállítás kész: a program a képernyő alsó közepét figyeli. " +
                  "Ha egy feliratnál a „Próba egy képpel” nem találja a szöveget, jelöld ki kézzel (Ctrl+Alt+R).");
    }

    private async Task CheckKeyAsync()
    {
        _keyInfo.ForeColor = SystemColors.ControlText;
        _keyInfo.Text = "Ellenőrzés…";
        try
        {
            var (used, limit) = await new DeepLClient(_s.DeepLKey).UsageAsync();
            _keyInfo.ForeColor = Color.DarkGreen;
            _keyInfo.Text = $"A kulcs működik. Ebben a hónapban felhasználva: {used.ToString("N0", Hu)} / {limit.ToString("N0", Hu)} karakter.";
        }
        catch (DeepLException ex)
        {
            _keyInfo.ForeColor = Color.Firebrick;
            _keyInfo.Text = ex.Message;
        }
    }

    private async Task TestOnceAsync()
    {
        if (!_s.HasRegion)
        {
            SetStatus("Előbb jelöld ki a felirat helyét (2. lépés).", true);
            return;
        }
        if (_busy) return;
        _busy = true;
        try
        {
            var text = await ReadRegionAsync();
            if (!TextMatch.LooksLikeText(text))
            {
                SetStatus(text.Length == 0
                    ? "Nem találtam szöveget a kijelölt területen. Legyen felirat a képernyőn, vagy próbáld kisebb fényesség-küszöbbel."
                    : $"Ezt olvastam, de nem tűnik feliratnak: „{text}”", true);
                return;
            }
            if (string.IsNullOrWhiteSpace(_s.DeepLKey))
            {
                SetStatus($"Felismert szöveg: „{text}”. A fordításhoz add meg a DeepL-kulcsot.");
                return;
            }
            var hu = await TranslateAsync(text);
            SetStatus($"Működik!  „{text}”  →  „{hu}”");
            _overlay.ShowText(hu);
            await Task.Delay(4000);
            if (!_running) _overlay.HideText();
        }
        catch (DeepLException ex)
        {
            SetStatus(ex.Message, true);
        }
        catch (Exception ex)
        {
            SetStatus("Hiba: " + ex.Message, true);
        }
        finally
        {
            _busy = false;
        }
    }

    private async void OnTick(object? sender, EventArgs e)
    {
        if (_busy || !_running) return;
        _busy = true;
        try
        {
            var text = await ReadRegionAsync();
            if (!TextMatch.LooksLikeText(text))
            {
                _candidate = "";
                if (_shown.Length > 0 && (DateTime.Now - _lastSeen).TotalMilliseconds > 900)
                {
                    _overlay.HideText();
                    _shown = "";
                }
                return;
            }
            _lastSeen = DateTime.Now;
            if (TextMatch.Similar(text, _shown)) return;

            // Csak akkor fordítunk, ha két olvasás egymás után ugyanazt adja (nem félig megjelent szöveg).
            if (!TextMatch.Similar(text, _candidate))
            {
                _candidate = text;
                return;
            }

            _shown = text;
            var hu = await TranslateAsync(text);
            if (_running && _shown == text) _overlay.ShowText(hu);
        }
        catch (DeepLException ex)
        {
            SetStatus(ex.Message, true);
            if (ex.Fatal && _running) Toggle();
        }
        catch (Exception ex)
        {
            SetStatus("Hiba: " + ex.Message, true);
        }
        finally
        {
            _busy = false;
        }
    }

    private async Task<string> ReadRegionAsync()
    {
        var r = _s.Region;
        using var shot = new Bitmap(r.Width, r.Height, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(shot))
            g.CopyFromScreen(r.X, r.Y, 0, 0, r.Size, CopyPixelOperation.SourceCopy);

        var prep = OcrService.Prepare(shot, _s.WhiteTextFilter, _s.Threshold, _ocr.MaxDimension);
        var old = _preview.Image;
        _preview.Image = prep;
        old?.Dispose();
        return TextMatch.Clean(await _ocr.ReadAsync(prep));
    }

    private async Task<string> TranslateAsync(string text)
    {
        if (_cache.TryGet(text, out var cached))
        {
            AddLog(text, cached, fromCache: true);
            return cached;
        }
        var hu = await new DeepLClient(_s.DeepLKey).TranslateAsync(text);
        _cache.Add(text, hu);
        _sessionChars += text.Length;
        AddLog(text, hu, fromCache: false);
        return hu;
    }

    // ---------- kijelzés ----------

    private void AddLog(string en, string hu, bool fromCache)
    {
        _log.Items.Insert(0, $"{(fromCache ? "[memória] " : "")}{en}  →  {hu}");
        while (_log.Items.Count > 200) _log.Items.RemoveAt(_log.Items.Count - 1);
        if (_running)
            SetStatus($"Fut.  Most fordított karakterek: {_sessionChars.ToString("N0", Hu)}  ·  Memóriában: {_cache.Count.ToString("N0", Hu)} felirat");
    }

    private void SetStatus(string text, bool error = false)
    {
        _status.ForeColor = error ? Color.Firebrick : Color.FromArgb(30, 30, 30);
        _status.Text = text;
    }

    private void UpdateStartButton()
    {
        _startBtn.Text = _running ? "■  LEÁLLÍTÁS  (Ctrl+Alt+T)" : "▶  INDÍTÁS  (Ctrl+Alt+T)";
        _startBtn.BackColor = _running ? Color.FromArgb(255, 220, 230) : Color.FromArgb(220, 250, 235);
    }

    private void UpdateRegionInfo()
    {
        _regionInfo.Margin = new Padding(8, 6, 3, 3);
        _regionInfo.Text = _s.HasRegion
            ? $"Kijelölve: {_s.RegionW}×{_s.RegionH} képpont ({_s.RegionX}, {_s.RegionY})"
            : "Még nincs kijelölve.";
    }

    private void UpdateOcrInfo()
    {
        if (!_ocr.Available)
        {
            _ocrInfo.ForeColor = Color.Firebrick;
            _ocrInfo.Text = "Nincs szövegfelismerő a Windowsban. Telepítsd az angol OCR-t (Súgó, 3. lépés).";
        }
        else if (!_ocr.IsEnglish)
        {
            _ocrInfo.ForeColor = Color.DarkOrange;
            _ocrInfo.Text = $"Szövegfelismerő: {_ocr.LanguageName}. Az angolhoz jobb lenne az angol OCR (Súgó, 3. lépés).";
        }
        else
        {
            _ocrInfo.ForeColor = Color.DarkGreen;
            _ocrInfo.Text = $"Szövegfelismerő: {_ocr.LanguageName} ✓";
        }
    }

    private static void OpenFolder()
    {
        Directory.CreateDirectory(Settings.Dir);
        Process.Start(new ProcessStartInfo("explorer.exe", Settings.Dir) { UseShellExecute = true });
    }
}
