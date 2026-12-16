using System.Security.Cryptography;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TravelSite.Api.Infrastructure;
using TravelSite.Application.Common;

namespace TravelSite.Api.Controllers.Admin;

[ApiController]
public sealed class TikTokCreatorOAuthController(TikTokCreatorConnection connection, IWebHostEnvironment environment) : ControllerBase
{
    private const string CookieName = "DauChan.TikTokOAuth";
    private const string AdminPath = "/admin/bo-suu-tap-tiktok";

    [Authorize(Policy = Permissions.ArticleManage)]
    [HttpGet("api/v1/admin/tiktok-products/connection")]
    [ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
    public async Task<IActionResult> Status([FromServices] TikTodayCatalog tikToday, CancellationToken ct) => Ok(new
    {
        configured = connection.IsConfigured,
        connected = !tikToday.IsConfigured && await connection.IsConnectedAsync(ct),
        tikTodayConfigured = tikToday.IsConfigured
    });

    [Authorize(Policy = Permissions.UserManage)]
    [HttpPost("api/v1/admin/tiktok-products/connection")]
    [ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
    public async Task<IActionResult> Start(CancellationToken ct)
    {
        if (!connection.IsConfigured)
            return Problem(statusCode: 503, detail: "Cần cấu hình App Key và App Secret của TikTok Shop trên máy chủ.");

        var nonce = Convert.ToHexStringLower(RandomNumberGenerator.GetBytes(32));
        var url = await connection.StartAsync(nonce, ct);
        var options = OAuthCookie();
        options.MaxAge = TimeSpan.FromMinutes(15);
        Response.Cookies.Append(CookieName, nonce, options);
        return Ok(new { url });
    }

    [AllowAnonymous]
    [HttpGet(TikTokCreatorConnection.CallbackPath)]
    [ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
    public async Task<IActionResult> Callback([FromQuery] string? state, [FromQuery] string? code, CancellationToken ct)
    {
        Response.Headers["Referrer-Policy"] = "no-referrer";
        if (state?.Length != 64 || !state.All(char.IsAsciiHexDigit) ||
            !Request.Cookies.TryGetValue(CookieName, out var nonce) || nonce.Length != 64)
            return LocalRedirect(AdminPath + "?tiktok=expired");

        Response.Cookies.Delete(CookieName, OAuthCookie());
        if (!connection.IsConfigured) return LocalRedirect(AdminPath + "?tiktok=not-configured");
        var outcome = await connection.CompleteAsync(state, nonce, code, ct);
        return LocalRedirect(AdminPath + "?tiktok=" + outcome);
    }

    private CookieOptions OAuthCookie() => new()
    {
        Path = TikTokCreatorConnection.CallbackPath,
        HttpOnly = true,
        Secure = !environment.IsDevelopment() || Request.IsHttps,
        SameSite = SameSiteMode.Lax
    };
}
