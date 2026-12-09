using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TravelSite.Api.Contracts;
using TravelSite.Application.Common;
using TravelSite.Application.Users;
using TravelSite.Data.Models;

namespace TravelSite.Api.Controllers.Admin;

/// <summary>Quản lý người dùng và phân quyền: chỉ người có quyền user.manage.</summary>
[ApiController]
[Authorize(Policy = Permissions.UserManage)]
[Route("api/v1/admin")]
public sealed class UsersAdminController(UserAdminService users) : ControllerBase
{
    [HttpGet("users")]
    public Task<PagedResult<UserListItem>> List(
        [FromQuery] string? q,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20) =>
        users.ListAsync(q, page, pageSize);

    [HttpGet("roles")]
    public Task<IReadOnlyList<RoleItem>> Roles() => users.ListRolesAsync();

    [HttpPut("users/{id:long}/roles")]
    public async Task<IActionResult> SetRoles(long id, SetRolesRequest req)
    {
        await users.SetRolesAsync(id, req.Roles);
        return NoContent();
    }

    [HttpPut("users/{id:long}/active")]
    public async Task<IActionResult> SetActive(long id, SetActiveRequest req)
    {
        await users.SetActiveAsync(id, req.IsActive);
        return NoContent();
    }
}
