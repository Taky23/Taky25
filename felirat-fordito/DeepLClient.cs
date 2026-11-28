using System.Text;
using System.Text.Json;

namespace FeliratFordito;

public sealed class DeepLException : Exception
{
    public int Code { get; }
    /// <summary>Olyan hiba, aminél nincs értelme tovább próbálkozni (rossz kulcs, elfogyott keret).</summary>
    public bool Fatal => Code is 401 or 403 or 456;

    public DeepLException(string message, int code) : base(message) => Code = code;
}

public sealed class DeepLClient
{
    private static readonly HttpClient Http = new() { Timeout = TimeSpan.FromSeconds(10) };
    private readonly string _key;

    public DeepLClient(string key) => _key = key.Trim();

    private string BaseUrl => _key.EndsWith(":fx", StringComparison.OrdinalIgnoreCase)
        ? "https://api-free.deepl.com"
        : "https://api.deepl.com";

    public async Task<string> TranslateAsync(string text)
    {
        using var req = new HttpRequestMessage(HttpMethod.Post, BaseUrl + "/v2/translate");
        var body = JsonSerializer.Serialize(new
        {
            text = new[] { text },
            source_lang = "EN",
            target_lang = "HU",
        });
        req.Content = new StringContent(body, Encoding.UTF8, "application/json");
        using var doc = await SendAsync(req);
        return doc.RootElement.GetProperty("translations")[0].GetProperty("text").GetString() ?? "";
    }

    public async Task<(long Used, long Limit)> UsageAsync()
    {
        using var req = new HttpRequestMessage(HttpMethod.Get, BaseUrl + "/v2/usage");
        using var doc = await SendAsync(req);
        var root = doc.RootElement;
        return (root.GetProperty("character_count").GetInt64(), root.GetProperty("character_limit").GetInt64());
    }

    private async Task<JsonDocument> SendAsync(HttpRequestMessage req)
    {
        if (_key.Length == 0) throw new DeepLException("Nincs megadva DeepL-kulcs.", 403);
        req.Headers.TryAddWithoutValidation("Authorization", "DeepL-Auth-Key " + _key);
        HttpResponseMessage res;
        try
        {
            res = await Http.SendAsync(req);
        }
        catch (Exception ex) when (ex is HttpRequestException or TaskCanceledException)
        {
            throw new DeepLException("Nem érem el a DeepL-t. Van internet?", 0);
        }
        using (res)
        {
            var json = await res.Content.ReadAsStringAsync();
            int code = (int)res.StatusCode;
            if (!res.IsSuccessStatusCode)
            {
                var msg = code switch
                {
                    401 or 403 => "Hibás DeepL-kulcs. Másold be újra a DeepL-fiókodból (Súgó, 1. lépés).",
                    456 => "Elfogyott a havi DeepL-keret. A következő hónap elején újraindul.",
                    429 => "Túl sok kérés egyszerre, kicsit lassítok…",
                    _ => $"DeepL-hiba ({code}).",
                };
                throw new DeepLException(msg, code);
            }
            return JsonDocument.Parse(json);
        }
    }
}
