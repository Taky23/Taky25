using System.Text;
using System.Text.RegularExpressions;

namespace FeliratFordito;

internal static class TextMatch
{
    /// <summary>Egy sorba rendezi az OCR szövegét, és javít pár tipikus félreolvasást.</summary>
    public static string Clean(string raw)
    {
        var s = raw.Replace('\r', ' ').Replace('\n', ' ').Replace('|', 'I');
        s = Regex.Replace(s, @"\s+", " ").Trim();
        return s;
    }

    /// <summary>Összehasonlításhoz: kisbetű, csak betűk/számok és szóközök.</summary>
    public static string Key(string s)
    {
        var sb = new StringBuilder(s.Length);
        foreach (var c in s.ToLowerInvariant())
        {
            if (char.IsLetterOrDigit(c)) sb.Append(c);
            else if (sb.Length > 0 && sb[^1] != ' ') sb.Append(' ');
        }
        return sb.ToString().Trim();
    }

    public static bool LooksLikeText(string s)
    {
        if (s.Length == 0) return false;
        int letters = 0;
        foreach (var c in s) if (char.IsLetter(c)) letters++;
        return letters >= 4 && letters >= s.Length * 0.5;
    }

    public static bool Similar(string a, string b)
    {
        var ka = Key(a);
        var kb = Key(b);
        if (ka.Length == 0 || kb.Length == 0) return ka == kb;
        if (ka == kb) return true;
        int d = Levenshtein(ka, kb);
        return 1.0 - (double)d / Math.Max(ka.Length, kb.Length) >= 0.85;
    }

    private static int Levenshtein(string a, string b)
    {
        var prev = new int[b.Length + 1];
        var cur = new int[b.Length + 1];
        for (int j = 0; j <= b.Length; j++) prev[j] = j;
        for (int i = 1; i <= a.Length; i++)
        {
            cur[0] = i;
            for (int j = 1; j <= b.Length; j++)
            {
                int cost = a[i - 1] == b[j - 1] ? 0 : 1;
                cur[j] = Math.Min(Math.Min(cur[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost);
            }
            (prev, cur) = (cur, prev);
        }
        return prev[b.Length];
    }
}
