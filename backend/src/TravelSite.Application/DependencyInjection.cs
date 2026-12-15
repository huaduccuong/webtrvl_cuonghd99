using Microsoft.AspNetCore.Identity;
using Microsoft.Extensions.DependencyInjection;
using TravelSite.Application.Articles;
using TravelSite.Application.Auth;
using TravelSite.Application.Comments;
using TravelSite.Application.Locations;
using TravelSite.Application.Localization;
using TravelSite.Application.Places;
using TravelSite.Application.Ratings;
using TravelSite.Application.Setup;
using TravelSite.Application.Users;

namespace TravelSite.Application;

public static class DependencyInjection
{
    public static IServiceCollection AddApplication(this IServiceCollection services)
    {
        // PasswordHasher của ASP.NET Core Identity: PBKDF2 + salt ngẫu nhiên, chuẩn và an toàn
        services.AddSingleton<IPasswordHasher<AuthUser>, PasswordHasher<AuthUser>>();

        services.AddScoped<AuthService>();
        services.AddScoped<ArticleService>();
        services.AddScoped<ArticleTranslationService>();
        services.AddHttpClient<LibreTranslateClient>(client => client.Timeout = TimeSpan.FromSeconds(45))
            .ConfigurePrimaryHttpMessageHandler(() => new HttpClientHandler { AllowAutoRedirect = false });
        services.AddScoped<CommentService>();
        services.AddScoped<RatingService>();
        services.AddScoped<PlaceService>();
        services.AddScoped<LocationService>();
        services.AddScoped<UserAdminService>();
        services.AddScoped<DataSeeder>();

        return services;
    }
}
