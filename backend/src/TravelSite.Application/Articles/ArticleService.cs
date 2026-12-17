using System.Text.Json;
using TravelSite.Application.Common;
using TravelSite.Data.Models;
using TravelSite.Data.Repositories;

namespace TravelSite.Application.Articles;

public sealed record ArticleSaveCommand(
    string Title,
    string? Slug,
    string? Summary,
    JsonElement Content,
    string? CoverImageUrl,
    int? LocationId,
    double? Latitude,
    double? Longitude,
    string? ChangeNote,
    bool IsPublicNote,
    string? RowVer,
    int? CategoryId,
    bool? IsFeatured,
    ProductReview? Review = null);

public sealed record ArticlePlaceInput(long PlaceId, byte Relation, string? Note);

public sealed class ArticleService(ArticleRepository articles, ICurrentUser currentUser)
{
    public Task<PagedResult<ArticleListItem>> ListPublishedAsync(
        string? location, string? q, string? category, bool featured, string? sort, int page, int pageSize, string? language = null,
        bool? reviewOnly = null, bool vouchersOnly = false, bool homeFeatured = false) =>
        articles.ListAsync(location, CleanSearch(q), UnaccentSearch(q), null, true, page, pageSize,
            category, featured, string.Equals(sort, "popular", StringComparison.OrdinalIgnoreCase),
            language: ArticleLocales.Match(language) ?? ArticleLocales.Original, reviewOnly: reviewOnly, vouchersOnly: vouchersOnly,
            homeFeatured: homeFeatured);

    public Task<PagedResult<ArticleListItem>> ListForAdminAsync(string? q, byte? status, string? category, int page, int pageSize, bool? reviewOnly = null) =>
        articles.ListAsync(null, CleanSearch(q), UnaccentSearch(q), status, false, page, pageSize, category, reviewOnly: reviewOnly);

    public Task<IReadOnlyList<CategoryItem>> ListCategoriesAsync(bool includeInactive = false) =>
        articles.ListCategoriesAsync(includeInactive);

    public async Task<CategoryItem> GetCategoryAsync(string slug) =>
        (await articles.ListCategoriesAsync(includeInactive: true, slug: slug)).SingleOrDefault()
        ?? throw AppException.NotFound("Không tìm thấy chuyên mục");

    public Task<CategoryItem> SaveCategoryAsync(int? id, string name, string? slug, string? description, int sortOrder, bool isActive, bool? isReviewCategory = null)
    {
        name = name.Trim();
        var normalizedSlug = id is null ? TextHelper.Slugify(string.IsNullOrWhiteSpace(slug) ? name : slug) : "";
        if (name.Length < 2 || (id is null && normalizedSlug.Length is < 1 or > 100))
            throw AppException.BadRequest("Tên hoặc đường dẫn chuyên mục không hợp lệ");

        return articles.SaveCategoryAsync(id, name, normalizedSlug,
            string.IsNullOrWhiteSpace(description) ? null : description.Trim(), sortOrder, isActive, isReviewCategory);
    }

    public Task<PagedResult<ArticleListItem>> ListBookmarksAsync(int page, int pageSize, string? language = null, string? q = null) =>
        articles.ListAsync(null, CleanSearch(q), UnaccentSearch(q), null, true, page, pageSize, bookmarkUserId: currentUser.Id,
            language: ArticleLocales.Match(language) ?? ArticleLocales.Original);

    public Task<bool> IsBookmarkedAsync(long id) => articles.IsBookmarkedAsync(currentUser.Id, id);

    public Task SetBookmarkAsync(long id, bool saved) => articles.SetBookmarkAsync(currentUser.Id, id, saved);

    public async Task<ArticleDetail> GetPublishedAsync(string slug, string? language = null) =>
        await articles.GetBySlugAsync(slug, includeDraft: false, countView: true, ArticleLocales.Match(language) ?? ArticleLocales.Original)
        ?? throw AppException.NotFound("Không tìm thấy bài viết");

    public async Task<ArticleEditItem> GetForEditAsync(long id) =>
        await articles.GetForEditAsync(id)
        ?? throw AppException.NotFound("Không tìm thấy bài viết");

    public Task<ArticleSaveResult> CreateAsync(ArticleSaveCommand cmd) => SaveAsync(null, cmd);

    public Task<ArticleSaveResult> UpdateAsync(long id, ArticleSaveCommand cmd) => SaveAsync(id, cmd);

    public Task<ArticleStatusResult> SetStatusAsync(long id, byte status, string? rowVer) =>
        articles.SetStatusAsync(id, status, currentUser.Id, rowVer is null ? null : ParseRowVer(rowVer));

    public Task<IReadOnlyList<ArticleUpdateItem>> GetUpdatesAsync(long articleId) =>
        articles.GetUpdatesAsync(articleId);

    public Task SetPlacesAsync(long articleId, IEnumerable<ArticlePlaceInput> places)
    {
        var json = JsonSerializer.Serialize(places.Select(p => new { placeId = p.PlaceId, relation = p.Relation, note = p.Note }));
        return articles.SetPlacesAsync(articleId, json);
    }

    private static string? BlockString(JsonElement block, string name) =>
        block.TryGetProperty(name, out var value) && value.ValueKind == JsonValueKind.String
            ? value.GetString() : null;

    private async Task<ArticleSaveResult> SaveAsync(long? id, ArticleSaveCommand cmd)
    {
        if (cmd.Content.ValueKind != JsonValueKind.Array)
            throw AppException.BadRequest("Nội dung bài viết phải là một mảng các khối");

        var reviewSections = new HashSet<string>();
        foreach (var block in cmd.Content.EnumerateArray())
        {
            if (block.ValueKind != JsonValueKind.Object)
                throw AppException.BadRequest("Mỗi khối nội dung phải là một đối tượng JSON");

            var type = BlockString(block, "type");
            if (type is "introduction" or "pros" or "cons" or "verdict")
            {
                if (!reviewSections.Add(type) || string.IsNullOrWhiteSpace(BlockString(block, "text")))
                    throw AppException.BadRequest("Mỗi mục đánh giá cần có nội dung và chỉ được gửi một lần");
            }
            if (type != "affiliate") continue;
            var text = BlockString(block, "text");
            var link = BlockString(block, "url");
            if (string.IsNullOrWhiteSpace(text) || text.Length > 160 || link is null || link.Length > 2000
                || !Uri.TryCreate(link, UriKind.Absolute, out var uri)
                || (uri.Scheme != Uri.UriSchemeHttps && uri.Scheme != Uri.UriSchemeHttp))
                throw AppException.BadRequest("Link affiliate cần nhãn tối đa 160 ký tự và địa chỉ HTTP hoặc HTTPS hợp lệ");
        }

        var slug = TextHelper.Slugify(string.IsNullOrWhiteSpace(cmd.Slug) ? cmd.Title : cmd.Slug);
        if (slug.Length == 0)
            throw AppException.BadRequest("Không tạo được đường dẫn từ tiêu đề");

        var rowVer = id is null ? null : ParseRowVer(cmd.RowVer);

        var unaccent = TextHelper.RemoveDiacritics(cmd.Title);

        return await articles.SaveAsync(new ArticleSaveParams
        {
            Id = id,
            Slug = slug,
            Title = cmd.Title.Trim(),
            TitleUnaccent = unaccent.Length > 300 ? unaccent[..300] : unaccent,
            Summary = string.IsNullOrWhiteSpace(cmd.Summary) ? null : cmd.Summary.Trim(),
            ContentJson = cmd.Content.GetRawText(),
            CoverImageUrl = string.IsNullOrWhiteSpace(cmd.CoverImageUrl) ? null : cmd.CoverImageUrl.Trim(),
            CategoryId = cmd.CategoryId,
            IsFeatured = cmd.IsFeatured,
            LocationId = cmd.Review is null ? cmd.LocationId : null,
            Latitude = cmd.Review is null ? cmd.Latitude : null,
            Longitude = cmd.Review is null ? cmd.Longitude : null,
            ReviewJson = cmd.Review?.ToStorageJson(),
            EditorId = currentUser.Id,
            ChangeNote = string.IsNullOrWhiteSpace(cmd.ChangeNote) ? null : cmd.ChangeNote.Trim(),
            IsPublicNote = cmd.IsPublicNote,
            RowVer = rowVer
        });
    }

    internal static byte[] ParseRowVer(string? value)
    {
        if (string.IsNullOrEmpty(value))
            throw AppException.BadRequest("Thiếu phiên bản, hãy tải lại bài trước khi lưu");
        try
        {
            var version = Convert.FromBase64String(value);
            if (version.Length == 8) return version;
        }
        catch (FormatException)
        {
            // Giá trị không đúng định dạng Base64.
        }
        throw AppException.BadRequest("Phiên bản biên tập không hợp lệ");
    }

    private static string? CleanSearch(string? q)
    {
        if (string.IsNullOrWhiteSpace(q)) return null;
        var text = string.Join(' ', q.Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries));
        return text[..Math.Min(text.Length, 200)].TrimEnd();
    }

    private static string? UnaccentSearch(string? q)
    {
        var text = TextHelper.RemoveDiacritics(q);
        return text.Length == 0 ? null : text[..Math.Min(text.Length, 200)];
    }
}
