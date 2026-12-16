using System.Data;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;
using Dapper;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.WebUtilities;
using Microsoft.Data.SqlClient;
using TravelSite.Data;

namespace TravelSite.Api.Infrastructure;

public sealed class TikTokCreatorConnection(
    IConfiguration configuration, DbConnectionFactory database, IHttpClientFactory clients,
    IDataProtectionProvider protection)
{
    public const string Scope = "creator.affiliate_collaboration.read";
    public const string CallbackPath = "/api/v1/tiktok/oauth/callback";
    public const string AuthClient = "TikTokCreatorAuth";
    private readonly IDataProtector _protector = protection.CreateProtector("DauChan.TikTok.CreatorTokens.v1");
    private string AppKey => configuration["TikTokCatalog:AppKey"]?.Trim() ?? "";
    private string? AppSecret => configuration["TikTokCatalog:AppSecret"]?.Trim();
    private string? ConfiguredToken => configuration["TikTokCatalog:CreatorAccessToken"]?.Trim();
    public bool IsConfigured => AppKey.Length is > 0 and <= 128 && !string.IsNullOrWhiteSpace(AppSecret);

    public async Task<bool> IsConnectedAsync(CancellationToken ct)
    {
        if (!IsConfigured) return false;
        if (!string.IsNullOrWhiteSpace(ConfiguredToken)) return true;
        await using var connection = database.Create();
        var tokens = await ReadTokens(connection, ct);
        return tokens is not null && (tokens.AccessExpiry > Now || tokens.RefreshExpiry > Now);
    }

    public async Task<string> StartAsync(string browserNonce, CancellationToken ct)
    {
        var state = Convert.ToHexStringLower(RandomNumberGenerator.GetBytes(32));
        await using var connection = database.Create();
        await connection.ExecuteAsync(Command("TikTokCreatorOAuth_Start", new
        {
            AppKey, StateHash = HashState(state, browserNonce)
        }, ct));
        return QueryHelpers.AddQueryString("https://shop.tiktok.com/alliance/creator/auth",
            new Dictionary<string, string?> { ["app_key"] = AppKey, ["state"] = state });
    }

    public async Task<string> CompleteAsync(string state, string browserNonce, string? code, CancellationToken ct)
    {
        await using var connection = database.Create();
        var consumed = await connection.ExecuteScalarAsync<int>(Command("TikTokCreatorOAuth_Consume", new
        {
            AppKey, StateHash = HashState(state, browserNonce)
        }, ct));
        if (consumed != 1) return "expired";
        if (string.IsNullOrWhiteSpace(code) || code.Length > 1024) return "cancelled";

        var (tokens, error) = await RequestTokens("get", "auth_code", code, "authorized_code");
        if (tokens is null) return error;
        await SaveTokens(connection, tokens, CancellationToken.None);
        return "connected";
    }

    public async Task<string?> AccessTokenAsync(CancellationToken ct)
    {
        if (!IsConfigured) return null;
        await using var connection = database.Create();
        var tokens = await ReadTokens(connection, ct);
        if (tokens is null || tokens.RefreshExpiry <= Now)
            return tokens is not null && tokens.AccessExpiry > Now ? tokens.AccessToken : ConfiguredToken;
        if (tokens.AccessExpiry > Now + 60) return tokens.AccessToken;

        // Khoá bản ghi trong lúc đổi refresh token. Các yêu cầu song song sẽ dùng cặp token mới.
        await connection.OpenAsync(ct);
        await using var transaction = (SqlTransaction)await connection.BeginTransactionAsync(ct);
        tokens = await ReadTokens(connection, ct, transaction);
        if (tokens is not null && tokens.AccessExpiry <= Now + 60 && tokens.RefreshExpiry > Now)
        {
            var (renewed, _) = await RequestTokens("refresh", "refresh_token", tokens.RefreshToken!, "refresh_token");
            if (renewed is not null && renewed.OpenId == tokens.OpenId)
            {
                await SaveTokens(connection, renewed, CancellationToken.None, transaction);
                tokens = renewed;
            }
        }
        await transaction.CommitAsync(CancellationToken.None);
        return tokens is not null && tokens.AccessExpiry > Now ? tokens.AccessToken : ConfiguredToken;
    }

    private async Task<CreatorTokens?> ReadTokens(SqlConnection connection, CancellationToken ct, SqlTransaction? transaction = null)
    {
        var encrypted = await connection.QuerySingleOrDefaultAsync<string>(Command("TikTokCreatorTokens_Read",
            new { AppKey, ForUpdate = transaction is not null }, ct, transaction));
        if (encrypted is null) return null;
        try
        {
            return JsonSerializer.Deserialize<CreatorTokens>(_protector.Unprotect(encrypted));
        }
        catch (CryptographicException)
        {
            return null;
        }
    }

    private Task SaveTokens(SqlConnection connection, CreatorTokens tokens, CancellationToken ct, SqlTransaction? transaction = null) =>
        connection.ExecuteAsync(Command("TikTokCreatorTokens_Save", new
        {
            AppKey, ProtectedTokens = _protector.Protect(JsonSerializer.Serialize(tokens))
        }, ct, transaction));

    private async Task<(CreatorTokens? Tokens, string Error)> RequestTokens(
        string action, string parameter, string credential, string grantType)
    {
        var url = QueryHelpers.AddQueryString("https://auth.tiktok-shops.com/api/v2/token/" + action,
            new Dictionary<string, string?>
            {
                ["app_key"] = AppKey, ["app_secret"] = AppSecret,
                [parameter] = credential, ["grant_type"] = grantType
            });
        try
        {
            using var response = await clients.CreateClient(AuthClient).GetAsync(url);
            if (!response.IsSuccessStatusCode) return (null, "provider-error");
            await using var stream = await response.Content.ReadAsStreamAsync();
            var reply = await JsonSerializer.DeserializeAsync<TokenReply>(stream);
            var tokens = reply?.Data;
            if (reply?.Code != 0 || tokens is null || tokens.UserType != 1 ||
                string.IsNullOrWhiteSpace(tokens.OpenId) || string.IsNullOrWhiteSpace(tokens.AccessToken) ||
                string.IsNullOrWhiteSpace(tokens.RefreshToken) || tokens.AccessExpiry <= Now ||
                tokens.RefreshExpiry <= Now)
                return (null, "provider-error");
            if (tokens.GrantedScopes?.Contains(Scope, StringComparer.Ordinal) != true)
                return (null, "missing-scope");
            return (tokens, "");
        }
        catch (Exception error) when (error is HttpRequestException or JsonException or IOException or OperationCanceledException)
        {
            // TikTok yêu cầu bí mật trong query string. Không chuyển tiếp lỗi chứa URL.
            return (null, "provider-error");
        }
    }

    private static long Now => DateTimeOffset.UtcNow.ToUnixTimeSeconds();
    private static string HashState(string state, string browserNonce) =>
        Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(state + ":" + browserNonce)));

    private static CommandDefinition Command(string procedure, object parameters, CancellationToken ct, SqlTransaction? transaction = null) =>
        new("dbo." + procedure, parameters, transaction, commandType: CommandType.StoredProcedure, cancellationToken: ct);

    private sealed record TokenReply(
        [property: JsonPropertyName("code")] int? Code,
        [property: JsonPropertyName("data")] CreatorTokens? Data);

    private sealed record CreatorTokens(
        [property: JsonPropertyName("access_token")] string? AccessToken,
        [property: JsonPropertyName("access_token_expire_in")] long AccessExpiry,
        [property: JsonPropertyName("refresh_token")] string? RefreshToken,
        [property: JsonPropertyName("refresh_token_expire_in")] long RefreshExpiry,
        [property: JsonPropertyName("open_id")] string? OpenId,
        [property: JsonPropertyName("user_type")] int UserType,
        [property: JsonPropertyName("granted_scopes")] string[]? GrantedScopes);
}
