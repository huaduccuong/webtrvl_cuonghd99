namespace TravelSite.Application.Common;

public static class ArticleLocales
{
    public const string Original = "vi";

    public static string? Match(string? tag)
    {
        var baseLanguage = tag?.Trim().Split('-', 2)[0].ToLowerInvariant();
        return baseLanguage switch
        {
            "vi" or "en" or "ja" or "ko" or "th" => baseLanguage,
            "zh" => "zh-Hans",
            _ => null
        };
    }

    public static string? ForCountry(string? country) => country?.ToUpperInvariant() switch
    {
        "VN" => "vi",
        "JP" => "ja",
        "KR" => "ko",
        "CN" => "zh-Hans",
        "TH" => "th",
        "US" or "GB" or "AU" or "NZ" or "IE" or "SG" => "en",
        _ => null
    };
}
