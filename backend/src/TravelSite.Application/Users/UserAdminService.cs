using TravelSite.Application.Common;
using TravelSite.Data.Models;
using TravelSite.Data.Repositories;

namespace TravelSite.Application.Users;

public sealed class UserAdminService(UserRepository users, ICurrentUser currentUser)
{
    public Task<PagedResult<UserListItem>> ListAsync(string? search, int page, int pageSize) =>
        users.ListAsync(string.IsNullOrWhiteSpace(search) ? null : search.Trim(), page, pageSize);

    public Task<IReadOnlyList<RoleItem>> ListRolesAsync() => users.ListRolesAsync();

    public Task SetRolesAsync(long userId, IReadOnlyList<string> roleCodes) =>
        users.SetRolesAsync(userId, roleCodes, currentUser.Id);

    public Task SetActiveAsync(long userId, bool isActive) =>
        users.SetActiveAsync(userId, isActive, currentUser.Id);
}
