using System.Data;
using Dapper;
using TravelSite.Data.Models;

namespace TravelSite.Data.Repositories;

public sealed class ArticleRepository(DbConnectionFactory db)
{
    private const CommandType Proc = CommandType.StoredProcedure;

    public async Task<PagedResult<ArticleListItem>> ListAsync(
        string? locationSlug, string? search, string? searchUnaccent,
        byte? status, bool publishedOnly, int page, int pageSize)
    {
        using var conn = db.Create();
        var rows = (await conn.QueryAsync<ArticleListItem>("dbo.usp_Article_List",
            new
            {
                LocationSlug = locationSlug,
                Search = search,
                SearchUnaccent = searchUnaccent,
                Status = status,
                PublishedOnly = publishedOnly,
                Page = page,
                PageSize = pageSize
            },
            commandType: Proc)).ToList();

        return new PagedResult<ArticleListItem>(rows, rows.FirstOrDefault()?.TotalCount ?? 0, page, pageSize);
    }

    public async Task<ArticleDetail?> GetBySlugAsync(string slug, bool includeDraft, bool countView)
    {
        using var conn = db.Create();
        using var result = await conn.QueryMultipleAsync("dbo.usp_Article_GetBySlug",
            new { Slug = slug, IncludeDraft = includeDraft, CountView = countView },
            commandType: Proc);

        // Procedure luôn trả đủ 3 bảng kết quả: bài viết, địa điểm, thẻ
        var article = await result.ReadSingleOrDefaultAsync<ArticleDetail>();
        var places = (await result.ReadAsync<ArticlePlace>()).ToList();
        var tags = (await result.ReadAsync<TagItem>()).ToList();

        if (article is null) return null;
        article.Places = places;
        article.Tags = tags;
        return article;
    }

    public async Task<ArticleEditItem?> GetForEditAsync(long id)
    {
        using var conn = db.Create();
        return await conn.QuerySingleOrDefaultAsync<ArticleEditItem>("dbo.usp_Article_GetForEdit",
            new { Id = id }, commandType: Proc);
    }

    public async Task<ArticleSaveResult> SaveAsync(ArticleSaveParams p)
    {
        using var conn = db.Create();
        return await conn.QuerySingleAsync<ArticleSaveResult>("dbo.usp_Article_Save", p, commandType: Proc);
    }

    public async Task<ArticleStatusResult> SetStatusAsync(long id, byte status, long editorId)
    {
        using var conn = db.Create();
        return await conn.QuerySingleAsync<ArticleStatusResult>("dbo.usp_Article_SetStatus",
            new { Id = id, Status = status, EditorId = editorId }, commandType: Proc);
    }

    public async Task<IReadOnlyList<ArticleUpdateItem>> GetUpdatesAsync(long articleId)
    {
        using var conn = db.Create();
        var rows = await conn.QueryAsync<ArticleUpdateItem>("dbo.usp_Article_GetUpdates",
            new { ArticleId = articleId }, commandType: Proc);
        return rows.ToList();
    }

    public async Task SetPlacesAsync(long articleId, string placesJson)
    {
        using var conn = db.Create();
        await conn.ExecuteAsync("dbo.usp_Article_SetPlaces",
            new { ArticleId = articleId, PlacesJson = placesJson }, commandType: Proc);
    }
}

/// <summary>Tham số của usp_Article_Save; tên thuộc tính = tên tham số procedure.</summary>
public sealed class ArticleSaveParams
{
    public long? Id { get; set; }
    public string Slug { get; set; } = "";
    public string Title { get; set; } = "";
    public string TitleUnaccent { get; set; } = "";
    public string? Summary { get; set; }
    public string ContentJson { get; set; } = "[]";
    public string? CoverImageUrl { get; set; }
    public int LocationId { get; set; }
    public double? Latitude { get; set; }
    public double? Longitude { get; set; }
    public long EditorId { get; set; }
    public string? ChangeNote { get; set; }
    public bool IsPublicNote { get; set; }
    public byte[]? RowVer { get; set; }
}
