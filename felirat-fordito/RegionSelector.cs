namespace FeliratFordito;

/// <summary>Teljes képernyős, sötétített réteg, amin egérrel kijelölöd a felirat helyét.</summary>
public sealed class RegionSelector : Form
{
    private Point _start;
    private Rectangle _sel;
    private bool _drag;

    public Rectangle Result { get; private set; }

    public RegionSelector()
    {
        FormBorderStyle = FormBorderStyle.None;
        StartPosition = FormStartPosition.Manual;
        Bounds = SystemInformation.VirtualScreen;
        TopMost = true;
        ShowInTaskbar = false;
        BackColor = Color.Black;
        Opacity = 0.5;
        DoubleBuffered = true;
        Cursor = Cursors.Cross;
        KeyPreview = true;
    }

    protected override void OnShown(EventArgs e)
    {
        base.OnShown(e);
        Activate();
    }

    protected override void OnKeyDown(KeyEventArgs e)
    {
        if (e.KeyCode == Keys.Escape)
        {
            DialogResult = DialogResult.Cancel;
            Close();
        }
        base.OnKeyDown(e);
    }

    protected override void OnMouseDown(MouseEventArgs e)
    {
        if (e.Button != MouseButtons.Left) return;
        _drag = true;
        _start = e.Location;
        _sel = new Rectangle(e.Location, Size.Empty);
    }

    protected override void OnMouseMove(MouseEventArgs e)
    {
        if (!_drag) return;
        _sel = Norm(_start, e.Location);
        Invalidate();
    }

    protected override void OnMouseUp(MouseEventArgs e)
    {
        if (!_drag) return;
        _drag = false;
        _sel = Norm(_start, e.Location);
        if (_sel.Width >= 20 && _sel.Height >= 10)
        {
            Result = new Rectangle(PointToScreen(_sel.Location), _sel.Size);
            DialogResult = DialogResult.OK;
            Close();
        }
        else
        {
            Invalidate();
        }
    }

    private static Rectangle Norm(Point a, Point b) =>
        Rectangle.FromLTRB(Math.Min(a.X, b.X), Math.Min(a.Y, b.Y), Math.Max(a.X, b.X), Math.Max(a.Y, b.Y));

    protected override void OnPaint(PaintEventArgs e)
    {
        base.OnPaint(e);
        var prim = RectangleToClient(Screen.PrimaryScreen!.Bounds);
        const string msg =
            "Húzd át az egeret a felirat területén (inkább legyen nagyobb, mint kisebb: 2–3 sor magas, teljes szélesség).\n" +
            "Amint felengeded a gombot, kész.   Mégse: Esc";
        using var f = new Font("Segoe UI", 16, FontStyle.Bold);
        TextRenderer.DrawText(e.Graphics, msg, f,
            new Rectangle(prim.X + 40, prim.Y + 40, prim.Width - 80, 120),
            Color.White, TextFormatFlags.HorizontalCenter | TextFormatFlags.WordBreak);

        if (_sel.Width > 0 && _sel.Height > 0)
        {
            using var b = new SolidBrush(Color.FromArgb(90, 90, 90));
            e.Graphics.FillRectangle(b, _sel);
            using var p = new Pen(Color.Yellow, 3);
            e.Graphics.DrawRectangle(p, _sel);
        }
    }
}
