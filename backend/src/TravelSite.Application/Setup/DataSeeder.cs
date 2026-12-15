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
        {
            await CreateSampleArticlesAsync(adminId);
            await AddSampleTranslationsAsync(adminId);
            await SampleReviews.SeedAsync(articles, adminId);
        }
    }

    private async Task AddSampleTranslationsAsync(long authorId)
    {
        foreach (var story in SampleStories.Items)
        {
            var translations = SampleTranslations.Items.Where(item => item.Slug == story.Slug).ToArray();
            if (translations.Length == 0) continue;

            var original = await articles.GetBySlugAsync(story.Slug, includeDraft: false, countView: false);
            if (original is null || original.Version != 1 || original.Title != story.Title) continue;

            foreach (var item in translations)
            {
                if (await articles.GetTranslationAsync(original.Id, item.Language) is not null) continue;

                var content = JsonSerializer.Serialize(new[]
                {
                    new { type = "paragraph", text = item.Opening },
                    new { type = "heading", text = item.Heading },
                    new { type = "paragraph", text = item.Suggestion },
                    new { type = "tip", text = item.Tip }
                });
                var draft = await articles.SaveTranslationAsync(original.Id, item.Language, item.Title, item.Summary,
                    content, original.Version, authorId, rowVer: null);
                await articles.SetTranslationPublishedAsync(original.Id, item.Language, true, authorId, draft.RowVer);
            }
        }
    }

    private async Task CreateSampleArticlesAsync(long authorId)
    {
        var current = await articles.ListAsync(null, null, null, null, publishedOnly: false, page: 1, pageSize: 8);
        if (current.Total == 0)
            await CreateSampleArticleAsync(authorId);

        if (current.Total > current.Items.Count || current.Items.Any(item =>
            item.Slug != "review-ho-tuyen-lam-da-lat" && !SampleStories.Items.Any(story => story.Slug == item.Slug)))
            return;

        var categories = (await articles.ListCategoriesAsync(includeInactive: true)).ToDictionary(c => c.Slug);
        var destinations = (await locations.ListAsync()).ToDictionary(l => l.Slug);
        foreach (var story in SampleStories.Items)
        {
            if (current.Items.Any(item => item.Slug == story.Slug))
                continue;
            if (!categories.TryGetValue(story.Category, out var category) || !destinations.TryGetValue(story.Location, out var destination))
                continue;

            var saved = await articles.SaveAsync(new ArticleSaveParams
            {
                Slug = story.Slug,
                Title = story.Title,
                TitleUnaccent = TextHelper.RemoveDiacritics(story.Title),
                Summary = story.Summary,
                ContentJson = JsonSerializer.Serialize(new[]
                {
                    new { type = "paragraph", text = story.Opening },
                    new { type = "heading", text = "Gợi ý cho chuyến đi" },
                    new { type = "paragraph", text = story.Suggestion },
                    new { type = "tip", text = "Kiểm tra giờ mở cửa và thời tiết địa phương trước khi khởi hành." }
                }),
                CoverImageUrl = $"/images/editorial/{story.Image}.webp",
                LocationId = destination.Id,
                CategoryId = category.Id,
                IsFeatured = story.Featured,
                EditorId = authorId,
                ChangeNote = "Tạo bài biên tập mẫu"
            });
            await articles.SetStatusAsync(saved.Id, 1, authorId);
            logger.LogInformation("Đã tạo bài biên tập mẫu {Slug}", saved.Slug);
        }
    }

    private async Task CreateSampleArticleAsync(long authorId)
    {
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
            CoverImageUrl = "/images/editorial/da-lat.webp",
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
