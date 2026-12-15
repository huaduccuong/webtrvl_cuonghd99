using System.Net;
using Microsoft.AspNetCore.Mvc;
using TravelSite.Application.Common;

namespace TravelSite.Api.Controllers;

[ApiController]
[Route("api/v1/localization")]
public sealed class LocalizationController(IConfiguration configuration) : ControllerBase
{
    [HttpGet("suggestion")]
    [ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
    public IActionResult Suggest()
    {
        var country = ReadTrustedCountry();
        var language = ArticleLocales.ForCountry(country)
            ?? Request.GetTypedHeaders().AcceptLanguage
                .Where(item => item.Quality.GetValueOrDefault(1) > 0)
                .OrderByDescending(item => item.Quality.GetValueOrDefault(1))
                .Select(item => ArticleLocales.Match(item.Value.Value))
                .FirstOrDefault(item => item is not null);

        return Ok(new { country, language });
    }

    private string? ReadTrustedCountry()
    {
        var header = configuration["Localization:CountryHeader"];
        var address = HttpContext.Connection.RemoteIpAddress;
        if (string.IsNullOrWhiteSpace(header) || address is null) return null;

        var trusted = configuration.GetSection("Localization:TrustedProxyAddresses").Get<string[]>() ?? [];
        var matchingProxy = trusted.Any(value => IPAddress.TryParse(value, out var configured)
            && Normalize(configured).Equals(Normalize(address)));
        if (!matchingProxy || !Request.Headers.TryGetValue(header, out var value) || value.Count != 1)
            return null;

        var country = value[0]?.Trim().ToUpperInvariant();
        return country is { Length: 2 } && country.All(char.IsAsciiLetter)
            && country is not ("XX" or "ZZ" or "T1") ? country : null;
    }

    private static IPAddress Normalize(IPAddress address) => address.IsIPv4MappedToIPv6 ? address.MapToIPv4() : address;
}
