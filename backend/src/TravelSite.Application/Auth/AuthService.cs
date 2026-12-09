using System.Security.Cryptography;
using System.Text;
using Microsoft.AspNetCore.Identity;
using TravelSite.Application.Common;
using TravelSite.Data.Repositories;

namespace TravelSite.Application.Auth;

/// <summary>Kiểu dùng cho PasswordHasher (Identity yêu cầu một kiểu "user").</summary>
public sealed class AuthUser
{
    public long Id { get; init; }
    public string Email { get; init; } = "";
}

/// <summary>Thông tin đăng nhập trả cho frontend: ai, có vai trò nào, quyền nào.</summary>
public sealed record UserAccess(
    long Id,
    string Email,
    string DisplayName,
    string? AvatarUrl,
    IReadOnlyList<string> Roles,
    IReadOnlyList<string> Permissions);

public sealed record AuthResult(
    string AccessToken,
    DateTime AccessTokenExpiresAt,
    string RefreshToken,
    DateTime RefreshTokenExpiresAt,
    UserAccess User);

/// <summary>Tạo access token (JWT). Cài đặt nằm ở project Api vì dùng thư viện JWT của ASP.NET Core.</summary>
public interface ITokenService
{
    (string Token, DateTime ExpiresAt) CreateAccessToken(UserAccess user);
    TimeSpan RefreshTokenLifetime { get; }
}

public sealed class AuthService(
    UserRepository users,
    RefreshTokenRepository refreshTokens,
    ITokenService tokenService,
    IPasswordHasher<AuthUser> passwordHasher)
{
    public async Task<AuthResult> RegisterAsync(string email, string password, string displayName)
    {
        email = NormalizeEmail(email);
        var hash = passwordHasher.HashPassword(new AuthUser { Email = email }, password);
        var userId = await users.CreateAsync(email, hash, displayName.Trim());
        return await IssueTokensAsync(userId);
    }

    public async Task<AuthResult> LoginAsync(string email, string password)
    {
        email = NormalizeEmail(email);
        var user = await users.GetByEmailAsync(email)
                   ?? throw AppException.Unauthorized("Email hoặc mật khẩu không đúng");

        var result = passwordHasher.VerifyHashedPassword(
            new AuthUser { Id = user.Id, Email = user.Email }, user.PasswordHash, password);

        if (result == PasswordVerificationResult.Failed)
            throw AppException.Unauthorized("Email hoặc mật khẩu không đúng");

        if (!user.IsActive)
            throw AppException.Forbidden("Tài khoản đã bị khoá");

        await users.UpdateLastLoginAsync(user.Id);
        return await IssueTokensAsync(user.Id);
    }

    /// <summary>Đổi refresh token cũ lấy cặp token mới (token cũ bị thu hồi ngay).</summary>
    public async Task<AuthResult> RefreshAsync(string? refreshToken)
    {
        if (string.IsNullOrEmpty(refreshToken))
            throw AppException.Unauthorized("Chưa đăng nhập");

        var newRefreshToken = GenerateRefreshToken();
        var refreshExpiresAt = DateTime.UtcNow.Add(tokenService.RefreshTokenLifetime);

        var userId = await refreshTokens.RotateAsync(Hash(refreshToken), Hash(newRefreshToken), refreshExpiresAt);

        var access = await GetAccessAsync(userId);
        var (accessToken, accessExpiresAt) = tokenService.CreateAccessToken(access);
        return new AuthResult(accessToken, accessExpiresAt, newRefreshToken, refreshExpiresAt, access);
    }

    public async Task LogoutAsync(string? refreshToken)
    {
        if (!string.IsNullOrEmpty(refreshToken))
            await refreshTokens.RevokeAsync(Hash(refreshToken));
    }

    /// <summary>Đọc thông tin, vai trò và quyền mới nhất của người dùng từ database.</summary>
    public async Task<UserAccess> GetAccessAsync(long userId)
    {
        var profile = await users.GetByIdAsync(userId)
                      ?? throw AppException.Unauthorized("Tài khoản không tồn tại");

        if (!profile.IsActive)
            throw AppException.Forbidden("Tài khoản đã bị khoá");

        var roles = await users.GetRolesAsync(userId);
        var permissions = await users.GetPermissionsAsync(userId);

        return new UserAccess(profile.Id, profile.Email, profile.DisplayName, profile.AvatarUrl, roles, permissions);
    }

    private async Task<AuthResult> IssueTokensAsync(long userId)
    {
        var access = await GetAccessAsync(userId);
        var (accessToken, accessExpiresAt) = tokenService.CreateAccessToken(access);

        var refreshToken = GenerateRefreshToken();
        var refreshExpiresAt = DateTime.UtcNow.Add(tokenService.RefreshTokenLifetime);
        await refreshTokens.CreateAsync(userId, Hash(refreshToken), refreshExpiresAt);

        return new AuthResult(accessToken, accessExpiresAt, refreshToken, refreshExpiresAt, access);
    }

    /// <summary>Chuỗi ngẫu nhiên 64 byte, mã hoá base64url (an toàn khi để trong cookie).</summary>
    private static string GenerateRefreshToken() =>
        Convert.ToBase64String(RandomNumberGenerator.GetBytes(64))
            .Replace('+', '-').Replace('/', '_').TrimEnd('=');

    /// <summary>Database chỉ lưu SHA-256 của refresh token, lộ database cũng không dùng lại được token.</summary>
    private static string Hash(string token) =>
        Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(token))).ToLowerInvariant();

    private static string NormalizeEmail(string email) => email.Trim().ToLowerInvariant();
}
