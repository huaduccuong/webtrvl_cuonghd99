using System.Text.Json;
using TravelSite.Application.Common;

namespace TravelSite.Application.Articles;

public sealed record ReviewSource(string Title, string Url, string? Note);

public sealed record ReviewOffer(
    string Marketplace, string Title, string AffiliateUrl, string? Code, string? Terms,
    string? SourceUrl, DateTimeOffset? StartsAt, DateTimeOffset? EndsAt);

public sealed record ProductReview(string ProductName, IReadOnlyList<ReviewSource>? Sources, IReadOnlyList<ReviewOffer>? Offers)
{
    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web);

    internal string ToStorageJson()
    {
        if (Sources?.Count > 20 || Offers?.Count > 20)
            throw AppException.BadRequest("Mỗi bài có thể chứa tối đa 20 nguồn và 20 ưu đãi hoặc link mua");

        var sources = (Sources ?? []).Select(source =>
        {
            if (source is null) throw AppException.BadRequest("Nguồn tham khảo không hợp lệ");
            return new ReviewSource(
                Required(source.Title, 200, "Tên nguồn"),
                WebUrl(source.Url, "Link nguồn"),
                Optional(source.Note, 500, "Ghi chú nguồn"));
        }).ToArray();

        var offers = (Offers ?? []).Select(offer =>
        {
            if (offer is null || offer.Marketplace is not ("shopee" or "tiktok-shop"))
                throw AppException.BadRequest("Vui lòng chọn Shopee hoặc TikTok Shop cho link mua");
            var code = Optional(offer.Code, 80, "Mã voucher");
            if ((code is not null || offer.StartsAt is not null) && offer.EndsAt is null)
                throw AppException.BadRequest("Vui lòng nhập hạn kết thúc cho voucher hoặc ưu đãi có lịch");
            if (offer.StartsAt >= offer.EndsAt)
                throw AppException.BadRequest("Thời điểm kết thúc phải sau thời điểm bắt đầu");
            return new ReviewOffer(offer.Marketplace,
                Required(offer.Title, 200, "Tên ưu đãi hoặc link mua"),
                WebUrl(offer.AffiliateUrl, "Link affiliate"),
                code, Optional(offer.Terms, 500, "Điều kiện ưu đãi"),
                string.IsNullOrWhiteSpace(offer.SourceUrl) ? null : WebUrl(offer.SourceUrl, "Link nguồn ưu đãi"),
                offer.StartsAt?.ToUniversalTime(), offer.EndsAt?.ToUniversalTime());
        }).ToArray();

        return JsonSerializer.Serialize(new ProductReview(Required(ProductName, 200, "Tên sản phẩm"), sources, offers), JsonOptions);
    }

    private static string WebUrl(string? value, string field)
    {
        var url = Required(value, 2000, field);
        if (!Uri.TryCreate(url, UriKind.Absolute, out var uri)
            || uri.Scheme is not ("http" or "https") || uri.UserInfo.Length > 0 || uri.Host.Length == 0
            || url.Contains('\\') || url.Any(char.IsControl))
            throw AppException.BadRequest($"{field} phải là đường dẫn HTTP hoặc HTTPS hợp lệ");
        return url;
    }

    private static string Required(string? value, int max, string field) =>
        Optional(value, max, field) ?? throw AppException.BadRequest($"Vui lòng nhập {field.ToLowerInvariant()}");

    private static string? Optional(string? value, int max, string field)
    {
        var text = value?.Trim();
        if (text?.Length > max) throw AppException.BadRequest($"{field} dài tối đa {max} ký tự");
        return string.IsNullOrEmpty(text) ? null : text;
    }
}
