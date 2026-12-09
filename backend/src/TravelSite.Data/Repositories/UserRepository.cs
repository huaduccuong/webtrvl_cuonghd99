using System.Data;
using Dapper;
using TravelSite.Data.Models;

namespace TravelSite.Data.Repositories;

public sealed class UserRepository(DbConnectionFactory db)
{
    private const CommandType Proc = CommandType.StoredProcedure;

    public async Task<long> CreateAsync(string email, string passwordHash, string displayName, string roleCode = "user")
    {
        using var conn = db.Create();
        return await conn.ExecuteScalarAsync<long>("dbo.usp_User_Create",
            new { Email = email, PasswordHash = passwordHash, DisplayName = displayName, RoleCode = roleCode },
            commandType: Proc);
    }

    public async Task<UserRecord?> GetByEmailAsync(string email)
    {
        using var conn = db.Create();
        return await conn.QuerySingleOrDefaultAsync<UserRecord>("dbo.usp_User_GetByEmail",
            new { Email = email }, commandType: Proc);
    }

    public async Task<UserProfile?> GetByIdAsync(long userId)
    {
        using var conn = db.Create();
        return await conn.QuerySingleOrDefaultAsync<UserProfile>("dbo.usp_User_GetById",
            new { UserId = userId }, commandType: Proc);
    }

    public async Task<IReadOnlyList<string>> GetPermissionsAsync(long userId)
    {
        using var conn = db.Create();
        var rows = await conn.QueryAsync<string>("dbo.usp_User_GetPermissions",
            new { UserId = userId }, commandType: Proc);
        return rows.ToList();
    }

    public async Task<IReadOnlyList<string>> GetRolesAsync(long userId)
    {
        using var conn = db.Create();
        var rows = await conn.QueryAsync<string>("dbo.usp_User_GetRoles",
            new { UserId = userId }, commandType: Proc);
        return rows.ToList();
    }

    public async Task UpdateLastLoginAsync(long userId)
    {
        using var conn = db.Create();
        await conn.ExecuteAsync("dbo.usp_User_UpdateLastLogin", new { UserId = userId }, commandType: Proc);
    }

    public async Task<PagedResult<UserListItem>> ListAsync(string? search, int page, int pageSize)
    {
        using var conn = db.Create();
        var rows = (await conn.QueryAsync<UserListItem>("dbo.usp_User_List",
            new { Search = search, Page = page, PageSize = pageSize }, commandType: Proc)).ToList();
        return new PagedResult<UserListItem>(rows, rows.FirstOrDefault()?.TotalCount ?? 0, page, pageSize);
    }

    public async Task SetRolesAsync(long userId, IEnumerable<string> roleCodes, long actorId)
    {
        using var conn = db.Create();
        await conn.ExecuteAsync("dbo.usp_User_SetRoles",
            new { UserId = userId, RoleCodes = string.Join(',', roleCodes), ActorId = actorId },
            commandType: Proc);
    }

    public async Task SetActiveAsync(long userId, bool isActive, long actorId)
    {
        using var conn = db.Create();
        await conn.ExecuteAsync("dbo.usp_User_SetActive",
            new { UserId = userId, IsActive = isActive, ActorId = actorId }, commandType: Proc);
    }

    public async Task<IReadOnlyList<RoleItem>> ListRolesAsync()
    {
        using var conn = db.Create();
        var rows = await conn.QueryAsync<RoleItem>("dbo.usp_Role_List", commandType: Proc);
        return rows.ToList();
    }
}
