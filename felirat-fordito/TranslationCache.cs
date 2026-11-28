using System.Text.Json;

namespace FeliratFordito;

/// <summary>Megjegyzi a már lefordított feliratokat, hogy ugyanazt ne kelljen újra kifizetni.</summary>
internal sealed class TranslationCache
{
    private readonly Dictionary<string, string> _map;
    private readonly string _path;
    private int _dirty;

    public TranslationCache(string dir)
    {
        _path = Path.Combine(dir, "forditasok.json");
        try
        {
            _map = File.Exists(_path)
                ? JsonSerializer.Deserialize<Dictionary<string, string>>(File.ReadAllText(_path)) ?? new()
                : new();
        }
        catch
        {
            _map = new();
        }
    }

    public int Count => _map.Count;

    public bool TryGet(string text, out string hu)
    {
        if (_map.TryGetValue(TextMatch.Key(text), out var v))
        {
            hu = v;
            return true;
        }
        hu = "";
        return false;
    }

    public void Add(string text, string hu)
    {
        _map[TextMatch.Key(text)] = hu;
        if (++_dirty >= 10) Save();
    }

    public void Clear()
    {
        _map.Clear();
        Save();
    }

    public void Save()
    {
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(_path)!);
            File.WriteAllText(_path, JsonSerializer.Serialize(_map));
            _dirty = 0;
        }
        catch
        {
            // nem kritikus
        }
    }
}
