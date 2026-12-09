using System.Data;
using Dapper;

namespace TravelSite.Data.Repositories;

public sealed class RefreshTokenRepository(DbConnectionFactory db)
{
    private const CommandType Proc = CommandType.StoredProcedure;

    public async Task CreateAsync(long userId, string tokenHash, DateTime expiresAtUtc)
    {
        using var conn = db.Create();
        await conn.ExecuteAsync("dbo.usp_RefreshToken_Create",
            new { UserId = userId, TokenHash = tokenHash, ExpiresAt = expiresAtUtc }, commandType: Proc);
    }

    /// <summary>Đổi token cũ lấy token mới. Trả về UserId; token không hợp lệ thì procedure báo lỗi 401.</summary>
    public async Task<long> RotateAsync(string oldTokenHash, string newTokenHash, DateTime newExpiresAtUtc)
    {
        using var conn = db.Create();
        return await conn.ExecuteScalarAsync<long>("dbo.usp_RefreshToken_Rotate",
            new { TokenHash = oldTokenHash, NewTokenHash = newTokenHash, NewExpiresAt = newExpiresAtUtc },
            commandType: Proc);
    }

    public async Task RevokeAsync(string tokenHash)
    {
        using var conn = db.Create();
        await conn.ExecuteAsync("dbo.usp_RefreshToken_Revoke", new { TokenHash = tokenHash }, commandType: Proc);
    }
}
