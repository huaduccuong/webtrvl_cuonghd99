namespace TravelSite.Api.Auth;

public sealed class JwtOptions
{
    public string Issuer { get; set; } = "travelsite-api";
    public string Audience { get; set; } = "travelsite-web";

    /// <summary>Khoá ký token, tối thiểu 32 ký tự. Môi trường thật phải đặt qua biến môi trường Jwt__Secret.</summary>
    public string Secret { get; set; } = "";

    public int AccessTokenMinutes { get; set; } = 15;
    public int RefreshTokenDays { get; set; } = 30;

    /// <summary>Cookie refresh chỉ gửi qua HTTPS. Tắt khi chạy thử bằng http trên máy.</summary>
    public bool CookieSecure { get; set; } = true;
}
