namespace FeliratFordito;

/// <summary>Átlátszó, mindig felül lévő, átkattintható sáv a magyar felirattal.</summary>
public sealed class OverlayForm : Form
{
    private const int Pad = 14;
    private const TextFormatFlags Flags =
        TextFormatFlags.WordBreak | TextFormatFlags.HorizontalCenter | TextFormatFlags.NoPrefix;

    private string _text = "";
    private Font _font = new("Segoe UI", 22, FontStyle.Bold);
    private Rectangle _region = new(100, 800, 1000, 100);
    private string _position = "above";

    public OverlayForm()
    {
        FormBorderStyle = FormBorderStyle.None;
        ShowInTaskbar = false;
        TopMost = true;
        StartPosition = FormStartPosition.Manual;
        BackColor = Color.FromArgb(14, 10, 24);
        DoubleBuffered = true;
        Opacity = 0.85;
    }

    protected override bool ShowWithoutActivation => true;

    protected override CreateParams CreateParams
    {
        get
        {
            var cp = base.CreateParams;
            // LAYERED | TRANSPARENT (átkattintható) | TOOLWINDOW | NOACTIVATE | TOPMOST
            cp.ExStyle |= 0x80000 | 0x20 | 0x80 | 0x08000000 | 0x8;
            return cp;
        }
    }

    protected override void OnHandleCreated(EventArgs e)
    {
        base.OnHandleCreated(e);
        // Saját magunkat ne olvassuk vissza a képernyőről.
        Native.SetWindowDisplayAffinity(Handle, Native.WDA_EXCLUDEFROMCAPTURE);
    }

    public void Apply(Settings s)
    {
        _font.Dispose();
        _font = new Font("Segoe UI", s.FontSize, FontStyle.Bold);
        Opacity = Math.Clamp(s.BackgroundOpacity / 100.0, 0.3, 0.99);
        _region = s.Region;
        _position = s.Position;
        if (Visible) Relayout();
        Invalidate();
    }

    public void ShowText(string text)
    {
        _text = text;
        Relayout();
        if (!Visible) Show();
        Invalidate();
    }

    public void HideText()
    {
        if (Visible) Hide();
    }

    private void Relayout()
    {
        var screen = Screen.FromRectangle(_region).Bounds;
        int width = Math.Clamp(_region.Width, Math.Min(360, screen.Width), screen.Width);
        var size = TextRenderer.MeasureText(_text, _font, new Size(width - Pad * 2, int.MaxValue), Flags);
        int height = size.Height + Pad * 2;
        int x = Math.Clamp(_region.X + (_region.Width - width) / 2, screen.Left, screen.Right - width);
        int y;
        switch (_position)
        {
            case "over":
                if (height < _region.Height) { y = _region.Y; height = _region.Height; }
                else y = _region.Bottom - height;
                break;
            case "below":
                y = _region.Bottom + 6;
                break;
            default:
                y = _region.Y - height - 6;
                break;
        }
        y = Math.Clamp(y, screen.Top, Math.Max(screen.Top, screen.Bottom - height));
        Bounds = new Rectangle(x, y, width, height);
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        base.OnPaint(e);
        var area = new Size(Width - Pad * 2, Height - Pad * 2);
        var size = TextRenderer.MeasureText(_text, _font, new Size(area.Width, int.MaxValue), Flags);
        int top = Pad + Math.Max(0, (area.Height - size.Height) / 2);
        TextRenderer.DrawText(e.Graphics, _text, _font,
            new Rectangle(Pad, top, area.Width, size.Height), Color.White, Flags);
    }

    protected override void Dispose(bool disposing)
    {
        if (disposing) _font.Dispose();
        base.Dispose(disposing);
    }
}
