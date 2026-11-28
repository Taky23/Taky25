using System.Text.Json;

namespace FeliratFordito;

public sealed class Settings
{
    public string DeepLKey { get; set; } = "";
    public int RegionX { get; set; }
    public int RegionY { get; set; }
    public int RegionW { get; set; }
    public int RegionH { get; set; }
    /// <summary>above | over | below</summary>
    public string Position { get; set; } = "above";
    public int FontSize { get; set; } = 22;
    public int BackgroundOpacity { get; set; } = 85;
    public bool WhiteTextFilter { get; set; } = true;
    public int Threshold { get; set; } = 165;
    public int IntervalMs { get; set; } = 350;

    public static string Dir =>
        Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "FeliratFordito");

    private static string FilePath => Path.Combine(Dir, "beallitasok.json");

    public bool HasRegion => RegionW >= 20 && RegionH >= 10;

    public Rectangle Region
    {
        get => new(RegionX, RegionY, RegionW, RegionH);
        set { RegionX = value.X; RegionY = value.Y; RegionW = value.Width; RegionH = value.Height; }
    }

    public static Settings Load()
    {
        try
        {
            if (File.Exists(FilePath))
                return JsonSerializer.Deserialize<Settings>(File.ReadAllText(FilePath)) ?? new Settings();
        }
        catch
        {
            // sérült fájl: alapértékek
        }
        return new Settings();
    }

    public void Save()
    {
        try
        {
            Directory.CreateDirectory(Dir);
            File.WriteAllText(FilePath, JsonSerializer.Serialize(this, new JsonSerializerOptions { WriteIndented = true }));
        }
        catch
        {
            // nem kritikus
        }
    }
}
