using System.Security.Claims;
using TravelSite.Application.Common;

namespace TravelSite.Api.Auth;

/// <summary>Đọc người dùng hiện tại từ access token của request.</summary>
public sealed class CurrentUser(IHttpContextAccessor accessor) : ICurrentUser
{
    private ClaimsPrincipal? Principal => accessor.HttpContext?.User;

    public bool IsAuthenticated => Principal?.Identity?.IsAuthenticated == true;

    public long Id =>
        long.TryParse(Principal?.FindFirst("sub")?.Value, out var id)
            ? id
            : throw AppException.Unauthorized("Bạn cần đăng nhập");

    public bool HasPermission(string permission) => Principal?.HasClaim("perm", permission) == true;
}
