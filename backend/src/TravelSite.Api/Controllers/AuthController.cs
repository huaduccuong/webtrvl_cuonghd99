using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Options;
using TravelSite.Api.Auth;
using TravelSite.Api.Contracts;
using TravelSite.Application.Auth;
using TravelSite.Application.Common;

namespace TravelSite.Api.Controllers;

[ApiController]
[Route("api/v1/auth")]
public sealed class AuthController(AuthService auth, ICurrentUser currentUser, IOptions<JwtOptions> jwtOptions) : ControllerBase
{
    private const string RefreshCookie = "ts_refresh";
    private const string RefreshCookiePath = "/api/v1/auth";

    [HttpPost("register")]
    public async Task<ActionResult<AuthResponse>> Register(RegisterRequest req) =>
        Issue(await auth.RegisterAsync(req.Email, req.Password, req.DisplayName));

    [HttpPost("login")]
    public async Task<ActionResult<AuthResponse>> Login(LoginRequest req) =>
        Issue(await auth.LoginAsync(req.Email, req.Password));

    /// <summary>Đọc refresh token từ cookie, trả access token mới và đổi cookie mới.</summary>
    [HttpPost("refresh")]
    public async Task<ActionResult<AuthResponse>> Refresh()
    {
        try
        {
            return Issue(await auth.RefreshAsync(Request.Cookies[RefreshCookie]));
        }
        catch
        {
            ClearRefreshCookie();
            throw;
        }
    }

    [HttpPost("logout")]
    public async Task<IActionResult> Logout()
    {
        await auth.LogoutAsync(Request.Cookies[RefreshCookie]);
        ClearRefreshCookie();
        return NoContent();
    }

    /// <summary>Thông tin, vai trò và quyền mới nhất của người đang đăng nhập.</summary>
    [Authorize]
    [HttpGet("me")]
    public Task<UserAccess> Me() => auth.GetAccessAsync(currentUser.Id);

    private AuthResponse Issue(AuthResult result)
    {
        Response.Cookies.Append(RefreshCookie, result.RefreshToken, new CookieOptions
        {
            HttpOnly = true,
            Secure = jwtOptions.Value.CookieSecure,
            SameSite = SameSiteMode.Strict,
            Path = RefreshCookiePath,
            Expires = result.RefreshTokenExpiresAt
        });

        return new AuthResponse(result.AccessToken, result.AccessTokenExpiresAt, result.User);
    }

    private void ClearRefreshCookie() =>
        Response.Cookies.Delete(RefreshCookie, new CookieOptions
        {
            Path = RefreshCookiePath,
            Secure = jwtOptions.Value.CookieSecure,
            SameSite = SameSiteMode.Strict,
            HttpOnly = true
        });
}
