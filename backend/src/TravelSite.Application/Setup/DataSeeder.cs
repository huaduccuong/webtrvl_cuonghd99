using System.Text.Json;
using Microsoft.AspNetCore.Identity;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using TravelSite.Application.Auth;
using TravelSite.Application.Common;
using TravelSite.Data.Repositories;

namespace TravelSite.Application.Setup;

public sealed class SeedOptions
{
    public string? AdminEmail { get; set; }
    public string? AdminPassword { get; set; }
    public string AdminDisplayName { get; set; } = "Quản trị viên";
    public bool CreateSampleArticle { get; set; } = true;
}

/// <summary>
/// Tạo dữ liệu khởi đầu cần mật khẩu băm bằng C# (SQL không tự làm được):
/// tài khoản admin đầu tiên và một bài viết mẫu để thử giao diện.
/// </summary>
public sealed class DataSeeder(
    UserRepository users,
    ArticleRepository articles,
    LocationRepository locations,
    PlaceRepository places,
    IPasswordHasher<AuthUser> passwordHasher,
    IOptions<SeedOptions> options,
    ILogger<DataSeeder> logger)
{
    public async Task SeedAsync()
    {
        var o = options.Value;
        if (string.IsNullOrWhiteSpace(o.AdminEmail) || string.IsNullOrWhiteSpace(o.AdminPassword))
        {
            logger.LogInformation("Bỏ qua tạo admin vì chưa cấu hình Seed:AdminEmail / Seed:AdminPassword");
            return;
        }

        var email = o.AdminEmail.Trim().ToLowerInvariant();
        var existing = await users.GetByEmailAsync(email);
        long adminId;

        if (existing is null)
        {
            var hash = passwordHasher.HashPassword(new AuthUser { Email = email }, o.AdminPassword);
            adminId = await users.CreateAsync(email, hash, o.AdminDisplayName, "admin");
            logger.LogInformation("Đã tạo tài khoản admin {Email}", email);
        }
        else
        {
            adminId = existing.Id;
        }

        if (o.CreateSampleArticle)
            await CreateSampleArticleAsync(adminId);
    }

    private async Task CreateSampleArticleAsync(long authorId)
    {
        var any = await articles.ListAsync(null, null, null, null, publishedOnly: false, page: 1, pageSize: 1);
        if (any.Total > 0) return;

        var daLat = (await locations.ListAsync()).FirstOrDefault(l => l.Slug == "da-lat");
        if (daLat is null) return;

        const double lat = 11.8925, lng = 108.4235;
        const string title = "Review hồ Tuyền Lâm, Đà Lạt (bài viết mẫu)";

        var content = JsonSerializer.Serialize(new object[]
        {
            new { type = "paragraph", text = "Đây là bài viết mẫu do hệ thống tạo để bạn thử giao diện đọc bài, chấm điểm và bình luận. Hãy sửa hoặc xoá bài này trong trang quản trị." },
            new { type = "heading", text = "Đi lại" },
            new { type = "paragraph", text = "Viết hướng dẫn đường đi, phương tiện phù hợp và thời gian di chuyển từ trung tâm thành phố." },
            new { type = "heading", text = "Nên làm gì" },
            new { type = "paragraph", text = "Liệt kê các hoạt động nổi bật, khung giờ đẹp và chi phí tham khảo." },
            new { type = "tip", text = "Mẹo: các con số như giá vé, giá phòng nên để ở bảng Places để cập nhật một chỗ là mọi bài đều đúng." }
        });

        var saved = await articles.SaveAsync(new ArticleSaveParams
        {
            Slug = "review-ho-tuyen-lam-da-lat",
            Title = title,
            TitleUnaccent = TextHelper.RemoveDiacritics(title),
            Summary = "Bài viết mẫu: cấu trúc một bài review địa điểm kèm khách sạn, dịch vụ gần đó.",
            ContentJson = content,
            LocationId = daLat.Id,
            Latitude = lat,
            Longitude = lng,
            EditorId = authorId,
            ChangeNote = "Tạo bài viết mẫu"
        });

        await articles.SetStatusAsync(saved.Id, 1, authorId);

        var nearby = await places.GetNearbyAsync(lat, lng, radiusKm: 10, type: null, top: 10);
        if (nearby.Count > 0)
        {
            var json = JsonSerializer.Serialize(nearby.Select(p => new { placeId = p.Id, relation = 1 }));
            await articles.SetPlacesAsync(saved.Id, json);
        }

        logger.LogInformation("Đã tạo bài viết mẫu {Slug}", saved.Slug);
    }
}
