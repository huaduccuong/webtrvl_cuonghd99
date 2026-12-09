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
    int LocationId,
    double? Latitude,
    double? Longitude,
    string? ChangeNote,
    bool IsPublicNote,
    string? RowVer);

public sealed record ArticlePlaceInput(long PlaceId, byte Relation, string? Note);

public sealed class ArticleService(ArticleRepository articles, ICurrentUser currentUser)
{
    public Task<PagedResult<ArticleListItem>> ListPublishedAsync(string? location, string? q, int page, int pageSize) =>
        articles.ListAsync(location, CleanSearch(q), UnaccentSearch(q), null, true, page, pageSize);

    public Task<PagedResult<ArticleListItem>> ListForAdminAsync(string? q, byte? status, int page, int pageSize) =>
        articles.ListAsync(null, CleanSearch(q), UnaccentSearch(q), status, false, page, pageSize);

    public async Task<ArticleDetail> GetPublishedAsync(string slug) =>
        await articles.GetBySlugAsync(slug, includeDraft: false, countView: true)
        ?? throw AppException.NotFound("Không tìm thấy bài viết");

    public async Task<ArticleEditItem> GetForEditAsync(long id) =>
        await articles.GetForEditAsync(id)
        ?? throw AppException.NotFound("Không tìm thấy bài viết");

    public Task<ArticleSaveResult> CreateAsync(ArticleSaveCommand cmd) => SaveAsync(null, cmd);

    public Task<ArticleSaveResult> UpdateAsync(long id, ArticleSaveCommand cmd) => SaveAsync(id, cmd);

    public Task<ArticleStatusResult> SetStatusAsync(long id, byte status) =>
        articles.SetStatusAsync(id, status, currentUser.Id);

    public Task<IReadOnlyList<ArticleUpdateItem>> GetUpdatesAsync(long articleId) =>
        articles.GetUpdatesAsync(articleId);

    public Task SetPlacesAsync(long articleId, IEnumerable<ArticlePlaceInput> places)
    {
        var json = JsonSerializer.Serialize(places.Select(p => new { placeId = p.PlaceId, relation = p.Relation, note = p.Note }));
        return articles.SetPlacesAsync(articleId, json);
    }

    private async Task<ArticleSaveResult> SaveAsync(long? id, ArticleSaveCommand cmd)
    {
        if (cmd.Content.ValueKind != JsonValueKind.Array)
            throw AppException.BadRequest("Nội dung bài viết phải là một mảng các khối");

        var slug = TextHelper.Slugify(string.IsNullOrWhiteSpace(cmd.Slug) ? cmd.Title : cmd.Slug);
        if (slug.Length == 0)
            throw AppException.BadRequest("Không tạo được đường dẫn từ tiêu đề");

        byte[]? rowVer = null;
        if (id is not null)
        {
            if (string.IsNullOrEmpty(cmd.RowVer))
                throw AppException.BadRequest("Thiếu rowVer, hãy tải lại bài trước khi lưu");
            try { rowVer = Convert.FromBase64String(cmd.RowVer); }
            catch (FormatException) { throw AppException.BadRequest("rowVer không hợp lệ"); }
        }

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
            LocationId = cmd.LocationId,
            Latitude = cmd.Latitude,
            Longitude = cmd.Longitude,
            EditorId = currentUser.Id,
            ChangeNote = string.IsNullOrWhiteSpace(cmd.ChangeNote) ? null : cmd.ChangeNote.Trim(),
            IsPublicNote = cmd.IsPublicNote,
            RowVer = rowVer
        });
    }

    private static string? CleanSearch(string? q) =>
        string.IsNullOrWhiteSpace(q) ? null : q.Trim()[..Math.Min(q.Trim().Length, 200)];

    private static string? UnaccentSearch(string? q)
    {
        var text = TextHelper.RemoveDiacritics(q);
        return text.Length == 0 ? null : text[..Math.Min(text.Length, 200)];
    }
}
