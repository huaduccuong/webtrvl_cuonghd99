using System.Data;
using Dapper;
using TravelSite.Data.Models;

namespace TravelSite.Data.Repositories;

public sealed class ArticleRepository(DbConnectionFactory db)
{
    private const CommandType Proc = CommandType.StoredProcedure;

    public async Task<PagedResult<ArticleListItem>> ListAsync(
        string? locationSlug, string? search, string? searchUnaccent,
        byte? status, bool publishedOnly, int page, int pageSize,
        string? categorySlug = null, bool featuredOnly = false, bool mostViewed = false, long? bookmarkUserId = null,
        string language = "vi", bool? reviewOnly = null, bool vouchersOnly = false, bool homeFeatured = false)
    {
        page = Math.Max(1, page);
        pageSize = pageSize is >= 1 and <= 100 ? pageSize : 12;
        using var conn = db.Create();
        using var result = await conn.QueryMultipleAsync("dbo.usp_Article_List",
            new
            {
                LocationSlug = locationSlug,
                Search = search,
                SearchUnaccent = searchUnaccent,
                Status = status,
                PublishedOnly = publishedOnly,
                Page = page,
                PageSize = pageSize,
                CategorySlug = categorySlug,
                FeaturedOnly = featuredOnly,
                MostViewed = mostViewed,
                BookmarkUserId = bookmarkUserId,
                Language = language,
                ReviewOnly = reviewOnly,
                VouchersOnly = vouchersOnly,
                HomeFeatured = homeFeatured
            },
            commandType: Proc);

        var rows = (await result.ReadAsync<ArticleListItem>()).ToList();
        return new PagedResult<ArticleListItem>(rows, await result.ReadSingleAsync<int>(), page, pageSize);
    }

    public async Task<ArticleDetail?> GetBySlugAsync(string slug, bool includeDraft, bool countView, string language = "vi")
    {
        using var conn = db.Create();
        using var result = await conn.QueryMultipleAsync("dbo.usp_Article_GetBySlug",
            new { Slug = slug, IncludeDraft = includeDraft, CountView = countView, Language = language },
            commandType: Proc);

        var article = await result.ReadSingleOrDefaultAsync<ArticleDetail>();
        var places = (await result.ReadAsync<ArticlePlace>()).ToList();
        var tags = (await result.ReadAsync<TagItem>()).ToList();
        var languages = await result.ReadAsync<string>();

        if (article is null) return null;
        article.Places = places;
        article.Tags = tags;
        article.AvailableLanguages = ["vi", .. languages];
        return article;
    }

    public async Task<ArticleTranslationItem?> GetTranslationAsync(long articleId, string language)
    {
        using var conn = db.Create();
        return await conn.QuerySingleOrDefaultAsync<ArticleTranslationItem>("dbo.usp_ArticleTranslation_Get",
            new { ArticleId = articleId, Language = language }, commandType: Proc);
    }

    public async Task<ArticleTranslationItem> SaveTranslationAsync(long articleId, string language, string title, string? summary,
        string contentJson, int sourceVersion, long editorId, byte[]? rowVer)
    {
        using var conn = db.Create();
        return await conn.QuerySingleAsync<ArticleTranslationItem>("dbo.usp_ArticleTranslation_Save",
            new { ArticleId = articleId, Language = language, Title = title, Summary = summary,
                ContentJson = contentJson, SourceVersion = sourceVersion, EditorId = editorId, RowVer = rowVer }, commandType: Proc);
    }

    public async Task<ArticleTranslationItem> SetTranslationPublishedAsync(long articleId, string language, bool isPublished,
        long editorId, byte[] rowVer)
    {
        using var conn = db.Create();
        return await conn.QuerySingleAsync<ArticleTranslationItem>("dbo.usp_ArticleTranslation_SetPublished",
            new { ArticleId = articleId, Language = language, IsPublished = isPublished, EditorId = editorId, RowVer = rowVer }, commandType: Proc);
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

    public async Task<ArticleStatusResult> SetStatusAsync(long id, byte status, long editorId, byte[]? rowVer = null)
    {
        using var conn = db.Create();
        return await conn.QuerySingleAsync<ArticleStatusResult>("dbo.usp_Article_SetStatus",
            new { Id = id, Status = status, EditorId = editorId, RowVer = rowVer }, commandType: Proc);
    }

    public async Task<IReadOnlyList<CategoryItem>> ListCategoriesAsync(bool includeInactive = false, string? slug = null)
    {
        using var conn = db.Create();
        return (await conn.QueryAsync<CategoryItem>("dbo.usp_Category_List",
            new { IncludeInactive = includeInactive, Slug = slug }, commandType: Proc)).AsList();
    }

    public async Task<CategoryItem> SaveCategoryAsync(int? id, string name, string slug, string? description, int sortOrder, bool isActive, bool? isReviewCategory)
    {
        using var conn = db.Create();
        return await conn.QuerySingleAsync<CategoryItem>("dbo.usp_Category_Save",
            new { Id = id, Name = name, Slug = slug, Description = description, SortOrder = sortOrder, IsActive = isActive,
                IsReviewCategory = isReviewCategory }, commandType: Proc);
    }

    public async Task<bool> IsBookmarkedAsync(long userId, long articleId)
    {
        using var conn = db.Create();
        return await conn.QuerySingleAsync<bool>("dbo.usp_Bookmark_Get",
            new { UserId = userId, ArticleId = articleId }, commandType: Proc);
    }

    public async Task SetBookmarkAsync(long userId, long articleId, bool saved)
    {
        using var conn = db.Create();
        await conn.ExecuteAsync("dbo.usp_Bookmark_Set",
            new { UserId = userId, ArticleId = articleId, Saved = saved }, commandType: Proc);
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
    public int? CategoryId { get; set; }
    public bool? IsFeatured { get; set; }
    public int? LocationId { get; set; }
    public string? ReviewJson { get; set; }
    public double? Latitude { get; set; }
    public double? Longitude { get; set; }
    public long EditorId { get; set; }
    public string? ChangeNote { get; set; }
    public bool IsPublicNote { get; set; }
    public byte[]? RowVer { get; set; }
}
