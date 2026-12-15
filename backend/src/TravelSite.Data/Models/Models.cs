using System.Text.Json;
using System.Text.Json.Serialization;

namespace TravelSite.Data.Models;

// Các class nhận kết quả trả về từ stored procedure.
// Tên thuộc tính trùng tên cột để Dapper tự map. Kiểu C# khớp kiểu SQL:
// TINYINT -> byte, INT -> int, BIGINT -> long, DECIMAL -> decimal, FLOAT -> double, BIT -> bool.

public sealed record PagedResult<T>(IReadOnlyList<T> Items, int Total, int Page, int PageSize);

// ---------- Người dùng ----------
public sealed class UserRecord
{
    public long Id { get; set; }
    public string Email { get; set; } = "";
    public string PasswordHash { get; set; } = "";
    public string DisplayName { get; set; } = "";
    public string? AvatarUrl { get; set; }
    public bool IsActive { get; set; }
}

public sealed class UserProfile
{
    public long Id { get; set; }
    public string Email { get; set; } = "";
    public string DisplayName { get; set; } = "";
    public string? AvatarUrl { get; set; }
    public bool IsActive { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? LastLoginAt { get; set; }
}

public sealed class UserListItem
{
    public long Id { get; set; }
    public string Email { get; set; } = "";
    public string DisplayName { get; set; } = "";
    public bool IsActive { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? LastLoginAt { get; set; }
    public string? Roles { get; set; }
    [JsonIgnore] public int TotalCount { get; set; }

    public string[] RoleList => string.IsNullOrEmpty(Roles) ? [] : Roles.Split(',');
}

public sealed class RoleItem
{
    public int Id { get; set; }
    public string Code { get; set; } = "";
    public string Name { get; set; } = "";
    public string? Permissions { get; set; }
}

// ---------- Khu vực ----------
public sealed class LocationItem
{
    public int Id { get; set; }
    public int? ParentId { get; set; }
    public string Name { get; set; } = "";
    public string Slug { get; set; } = "";
    public byte Type { get; set; }
    public decimal? Latitude { get; set; }
    public decimal? Longitude { get; set; }
}

// ---------- Bài viết ----------
public sealed class CategoryItem
{
    public bool IsReviewCategory { get; set; }
    public int Id { get; set; }
    public string Name { get; set; } = "";
    public string Slug { get; set; } = "";
    public string? Description { get; set; }
    public int SortOrder { get; set; }
    public bool IsActive { get; set; }
}

public sealed class ArticleListItem
{
    public bool IsReview { get; set; }
    public long Id { get; set; }
    public string Slug { get; set; } = "";
    public string Title { get; set; } = "";
    public string? Summary { get; set; }
    public string? CoverImageUrl { get; set; }
    public byte Status { get; set; }
    public DateTime? PublishedAt { get; set; }
    public DateTime LastUpdatedAt { get; set; }
    public decimal RatingAvg { get; set; }
    public int RatingCount { get; set; }
    public int CommentCount { get; set; }
    public long ViewCount { get; set; }
    public string? LocationName { get; set; }
    public string? LocationSlug { get; set; }
    public string AuthorName { get; set; } = "";
    public string? CategoryName { get; set; }
    public string? CategorySlug { get; set; }
    public string ContentLanguage { get; set; } = "vi";
    public bool IsFeatured { get; set; }
}

public sealed class ArticleDetail
{
    [JsonIgnore] public string? ReviewJson { get; set; }
    public JsonElement? Review => ReviewJson is null ? null : JsonHelper.Parse(ReviewJson);
    public long Id { get; set; }
    public string Slug { get; set; } = "";
    public string Title { get; set; } = "";
    public string? Summary { get; set; }
    [JsonIgnore] public string ContentJson { get; set; } = "[]";
    public string? CoverImageUrl { get; set; }
    public byte Status { get; set; }
    public int Version { get; set; }
    public DateTime? PublishedAt { get; set; }
    public DateTime LastUpdatedAt { get; set; }
    public DateTime? LastReviewedAt { get; set; }
    public decimal RatingAvg { get; set; }
    public int RatingCount { get; set; }
    public int CommentCount { get; set; }
    public long ViewCount { get; set; }
    public double? Latitude { get; set; }
    public double? Longitude { get; set; }
    public int? LocationId { get; set; }
    public string? LocationName { get; set; }
    public string? LocationSlug { get; set; }
    public string AuthorName { get; set; } = "";
    public string? CategoryName { get; set; }
    public string? CategorySlug { get; set; }
    public string ContentLanguage { get; set; } = "vi";
    public bool IsTranslationOutdated { get; set; }
    public IReadOnlyList<string> AvailableLanguages { get; set; } = ["vi"];

    /// <summary>Nội dung bài dạng mảng khối JSON, trả thẳng cho frontend.</summary>
    public JsonElement Content => JsonHelper.Parse(ContentJson);

    public List<ArticlePlace> Places { get; set; } = [];
    public List<TagItem> Tags { get; set; } = [];
}

public sealed class ArticleTranslationItem
{
    public string Language { get; set; } = "";
    public string Title { get; set; } = "";
    public string? Summary { get; set; }
    [JsonIgnore] public string ContentJson { get; set; } = "[]";
    public int SourceVersion { get; set; }
    public int? PublishedSourceVersion { get; set; }
    public DateTime UpdatedAt { get; set; }
    public byte[] RowVer { get; set; } = [];
    public JsonElement Content => JsonHelper.Parse(ContentJson);
}

public sealed class ArticlePlace
{
    public long Id { get; set; }
    public byte Type { get; set; }
    public string Name { get; set; } = "";
    public string Slug { get; set; } = "";
    public string? Address { get; set; }
    public byte? StarRating { get; set; }
    public decimal? PriceFrom { get; set; }
    public decimal? PriceTo { get; set; }
    public string? BookingUrl { get; set; }
    public byte Relation { get; set; }
    public decimal? DistanceKm { get; set; }
    public string? Note { get; set; }
}

public sealed class TagItem
{
    public string Name { get; set; } = "";
    public string Slug { get; set; } = "";
}

public sealed class ArticleEditItem
{
    [JsonIgnore] public string? ReviewJson { get; set; }
    public JsonElement? Review => ReviewJson is null ? null : JsonHelper.Parse(ReviewJson);
    public long Id { get; set; }
    public string Slug { get; set; } = "";
    public string Title { get; set; } = "";
    public string? Summary { get; set; }
    [JsonIgnore] public string ContentJson { get; set; } = "[]";
    public string? CoverImageUrl { get; set; }
    public int? LocationId { get; set; }
    public int? CategoryId { get; set; }
    public bool IsFeatured { get; set; }
    public double? Latitude { get; set; }
    public double? Longitude { get; set; }
    public byte Status { get; set; }
    public int Version { get; set; }
    public DateTime? PublishedAt { get; set; }
    public DateTime LastUpdatedAt { get; set; }
    public byte[] RowVer { get; set; } = [];

    public JsonElement Content => JsonHelper.Parse(ContentJson);
}

public sealed class ArticleSaveResult
{
    public long Id { get; set; }
    public string Slug { get; set; } = "";
    public int Version { get; set; }
    public byte[] RowVer { get; set; } = [];
}

public sealed class ArticleStatusResult
{
    public long Id { get; set; }
    public byte Status { get; set; }
    public DateTime? PublishedAt { get; set; }
    public DateTime LastUpdatedAt { get; set; }
    public byte[] RowVer { get; set; } = [];
}

public sealed class ArticleUpdateItem
{
    public int Version { get; set; }
    public string ChangeNote { get; set; } = "";
    public DateTime CreatedAt { get; set; }
}

// ---------- Địa điểm ----------
public sealed class NearbyPlace
{
    public long Id { get; set; }
    public byte Type { get; set; }
    public string Name { get; set; } = "";
    public string Slug { get; set; } = "";
    public string? Address { get; set; }
    public byte? StarRating { get; set; }
    public decimal? PriceFrom { get; set; }
    public decimal? PriceTo { get; set; }
    public string? BookingUrl { get; set; }
    public double Latitude { get; set; }
    public double Longitude { get; set; }
    public double DistanceKm { get; set; }
}

// ---------- Đánh giá ----------
public sealed class RatingSummary
{
    public decimal Average { get; set; }
    public int Count { get; set; }
    public byte? MyScore { get; set; }
    public int Star1 { get; set; }
    public int Star2 { get; set; }
    public int Star3 { get; set; }
    public int Star4 { get; set; }
    public int Star5 { get; set; }
}

// ---------- Bình luận ----------
public sealed class CommentItem
{
    public long Id { get; set; }
    public long? ParentId { get; set; }
    public string Content { get; set; } = "";
    public byte Status { get; set; }
    public int LikeCount { get; set; }
    public int ReplyCount { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? EditedAt { get; set; }
    public long UserId { get; set; }
    public string DisplayName { get; set; } = "";
    public string? AvatarUrl { get; set; }
    public bool LikedByMe { get; set; }
    public List<CommentItem> Replies { get; set; } = [];
}

public sealed class CommentPage
{
    public List<CommentItem> Items { get; set; } = [];

    /// <summary>Truyền vào beforeId để tải trang tiếp theo; null = đã hết.</summary>
    public long? NextCursor { get; set; }
}

public sealed class LikeResult
{
    public int LikeCount { get; set; }
    public bool LikedByMe { get; set; }
}

public sealed class ModerationComment
{
    public long Id { get; set; }
    public long? ParentId { get; set; }
    public string Content { get; set; } = "";
    public string DisplayName { get; set; } = "";
    public string ArticleTitle { get; set; } = "";
    public string ArticleSlug { get; set; } = "";
    public byte ArticleStatus { get; set; }
    public DateTime CreatedAt { get; set; }
    public int LikeCount { get; set; }
}

public sealed record ModerationPage(IReadOnlyList<ModerationComment> Items, long? NextCursor);

internal static class JsonHelper
{
    public static JsonElement Parse(string json)
    {
        using var doc = JsonDocument.Parse(string.IsNullOrWhiteSpace(json) ? "[]" : json);
        return doc.RootElement.Clone();
    }
}
