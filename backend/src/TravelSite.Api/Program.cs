using System.Text;
using System.Threading.RateLimiting;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;
using TravelSite.Api.Auth;
using TravelSite.Api.Contracts;
using TravelSite.Api.Infrastructure;
using TravelSite.Api.Middleware;
using TravelSite.Application;
using TravelSite.Application.Auth;
using TravelSite.Application.Common;
using TravelSite.Application.Localization;
using TravelSite.Application.Setup;
using TravelSite.Data;
using TravelSite.Data.Migrations;

var builder = WebApplication.CreateBuilder(args);
var config = builder.Configuration;

// ---------- Cấu hình ----------
builder.Services.Configure<JwtOptions>(config.GetSection("Jwt"));
builder.Services.Configure<SeedOptions>(config.GetSection("Seed"));
builder.Services.Configure<TranslationOptions>(config.GetSection("Translation"));

var jwt = config.GetSection("Jwt").Get<JwtOptions>() ?? new JwtOptions();
if (Encoding.UTF8.GetByteCount(jwt.Secret) < 32)
    throw new InvalidOperationException("Jwt:Secret phải dài tối thiểu 32 ký tự (đặt trong appsettings hoặc biến môi trường Jwt__Secret).");

// ---------- Các lớp của ứng dụng ----------
builder.Services.AddData(config);          // Repository, Dapper, tự dựng database
builder.Services.AddApplication();         // Service nghiệp vụ
builder.Services.AddSingleton<ITokenService, TokenService>();
builder.Services.AddHttpContextAccessor();
builder.Services.AddHttpClient("TikTokCatalog", client => client.Timeout = TimeSpan.FromSeconds(12))
    .ConfigurePrimaryHttpMessageHandler(() => new HttpClientHandler { AllowAutoRedirect = false });
builder.Services.AddMemoryCache();
builder.Services.AddHttpClient<TikTodayCatalog>(client =>
    {
        client.BaseAddress = new Uri("https://openapi.tiktoday.vn/product/v1/");
        client.Timeout = TimeSpan.FromSeconds(12);
    })
    .ConfigurePrimaryHttpMessageHandler(() => new HttpClientHandler { AllowAutoRedirect = false, UseCookies = false });
builder.Services.AddHttpClient(TikTokCreatorConnection.AuthClient, client => client.Timeout = TimeSpan.FromSeconds(12))
    .ConfigurePrimaryHttpMessageHandler(() => new HttpClientHandler { AllowAutoRedirect = false, UseCookies = false })
    .RemoveAllLoggers();
builder.Services.AddDataProtection().SetApplicationName("DauChan")
    .PersistKeysToFileSystem(new DirectoryInfo(Path.Combine(builder.Environment.ContentRootPath, "App_Data", "data-protection")));
builder.Services.AddScoped<TikTokCreatorConnection>();
builder.Services.AddScoped<ICurrentUser, CurrentUser>();

builder.Services
    .AddControllers()
    .AddJsonOptions(o => o.JsonSerializerOptions.Converters.Add(new UtcDateTimeConverter()))
    .ConfigureApiBehaviorOptions(o =>
    {
        // Dữ liệu gửi lên sai: trả { status: 400, message: "<lỗi đầu tiên>" } cho frontend hiển thị
        o.InvalidModelStateResponseFactory = context =>
        {
            var message = context.ModelState.Values
                .SelectMany(v => v.Errors)
                .Select(e => e.ErrorMessage)
                .FirstOrDefault(m => !string.IsNullOrWhiteSpace(m)) ?? "Dữ liệu không hợp lệ";
            return new BadRequestObjectResult(new ErrorResponse(400, message));
        };
    });

builder.Services.AddOpenApi();
builder.Services.AddRateLimiter(options =>
{
    options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
    options.AddPolicy("article-images", context => RateLimitPartition.GetFixedWindowLimiter(
        context.User.FindFirst("sub")?.Value ?? "unknown",
        _ => new FixedWindowRateLimiterOptions { PermitLimit = 12, Window = TimeSpan.FromMinutes(10), QueueLimit = 0 }));
});

// ---------- Đăng nhập bằng JWT ----------
builder.Services
    .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(o =>
    {
        o.MapInboundClaims = false;   // giữ nguyên tên claim: sub, role, perm
        o.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidIssuer = jwt.Issuer,
            ValidateAudience = true,
            ValidAudience = jwt.Audience,
            ValidateIssuerSigningKey = true,
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwt.Secret)),
            ValidateLifetime = true,
            ClockSkew = TimeSpan.FromSeconds(30),
            NameClaimType = "name",
            RoleClaimType = "role"
        };
    });

// ---------- Phân quyền: mỗi quyền là một policy ----------
builder.Services.AddAuthorization(o =>
{
    foreach (var permission in Permissions.All)
        o.AddPolicy(permission, policy => policy.RequireAuthenticatedUser().RequireClaim("perm", permission));
});

// ---------- CORS: chỉ cần khi frontend chạy khác tên miền với API ----------
var corsOrigins = config.GetSection("Cors:Origins").Get<string[]>() ?? [];
builder.Services.AddCors(o => o.AddPolicy("frontend", p => p
    .WithOrigins(corsOrigins)
    .AllowAnyHeader()
    .AllowAnyMethod()
    .AllowCredentials()));

var app = builder.Build();

// ---------- Tự tạo database, bảng, procedure, dữ liệu mẫu ----------
if (app.Services.GetRequiredService<IOptions<DatabaseOptions>>().Value.AutoMigrate)
{
    await app.Services.GetRequiredService<DatabaseMigrator>().MigrateAsync();

    using var scope = app.Services.CreateScope();
    await scope.ServiceProvider.GetRequiredService<DataSeeder>().SeedAsync();
}

app.UseMiddleware<ExceptionMiddleware>();

if (app.Environment.IsDevelopment())
    app.MapOpenApi();   // mô tả API tại /openapi/v1.json

var servesFrontend = app.Environment.WebRootFileProvider.GetFileInfo("index.html").Exists;
if (servesFrontend)
    app.UseStaticFiles();

if (corsOrigins.Length > 0)
    app.UseCors("frontend");

app.UseAuthentication();
app.UseAuthorization();
app.UseRateLimiter();

app.MapControllers();
app.MapGet("/health", () => Results.Ok(new { status = "ok" }));
if (servesFrontend)
{
    app.MapFallback("/api/{**path}", () => Results.NotFound());
    app.MapFallbackToFile("index.html");
}

app.Run();
