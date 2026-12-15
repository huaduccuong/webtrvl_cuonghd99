using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using TravelSite.Data.Migrations;
using TravelSite.Data.Repositories;

namespace TravelSite.Data;

public static class DependencyInjection
{
    public static IServiceCollection AddData(this IServiceCollection services, IConfiguration configuration)
    {
        var connectionString = configuration.GetConnectionString("Default");
        if (string.IsNullOrWhiteSpace(connectionString))
            throw new InvalidOperationException("Thiếu ConnectionStrings:Default trong appsettings.");

        services.Configure<DatabaseOptions>(o =>
        {
            o.ConnectionString = connectionString;
            o.AutoMigrate = configuration.GetValue("Database:AutoMigrate", true);
            o.CreateIfMissing = configuration.GetValue("Database:CreateIfMissing", true);
        });

        services.AddSingleton<DbConnectionFactory>();
        services.AddSingleton<DatabaseMigrator>();

        services.AddScoped<UserRepository>();
        services.AddScoped<RefreshTokenRepository>();
        services.AddScoped<LocationRepository>();
        services.AddScoped<ArticleRepository>();
        services.AddScoped<HomeLayoutRepository>();
        services.AddScoped<PlaceRepository>();
        services.AddScoped<RatingRepository>();
        services.AddScoped<CommentRepository>();

        return services;
    }
}
