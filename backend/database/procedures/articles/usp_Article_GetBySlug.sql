-- Chi tiết công khai, địa điểm, thẻ và danh sách ngôn ngữ đã xuất bản.
CREATE OR ALTER PROCEDURE dbo.usp_Article_GetBySlug
    @Slug         VARCHAR(200),
    @IncludeDraft BIT = 0,
    @CountView    BIT = 1,
    @Language     VARCHAR(12) = 'vi'
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Id BIGINT;
    SELECT @Id = Id
    FROM dbo.Articles_vch
    WHERE Slug = @Slug AND (@IncludeDraft = 1 OR Status = 1);

    IF @Id IS NOT NULL AND @CountView = 1
        UPDATE dbo.Articles_vch SET ViewCount = ViewCount + 1 WHERE Id = @Id;

    -- 1. Bài viết
    SELECT
        a.Id, a.Slug, COALESCE(tr.PublishedTitle, a.Title) AS Title,
        CASE WHEN tr.Language IS NULL THEN a.Summary ELSE tr.PublishedSummary END AS Summary,
        COALESCE(tr.PublishedContentJson,
            CASE WHEN a.ReviewJson IS NULL THEN a.ContentJson ELSE COALESCE(b.ContentJson, N'[]') END) AS ContentJson,
        COALESCE(tr.Language, 'vi') AS ContentLanguage,
        CONVERT(BIT, CASE WHEN tr.PublishedSourceVersion < a.Version THEN 1 ELSE 0 END) AS IsTranslationOutdated,
        a.CoverImageUrl, a.Status, a.Version,
        CASE WHEN b.ArticleId IS NULL THEN a.ReviewJson
            ELSE JSON_MODIFY(a.ReviewJson, '$.sources', JSON_QUERY(b.SourcesJson)) END AS ReviewJson,
        a.PublishedAt, a.LastUpdatedAt, a.LastReviewedAt,
        a.RatingAvg, a.RatingCount, a.CommentCount, a.ViewCount,
        a.GeoPoint.Lat AS Latitude, a.GeoPoint.Long AS Longitude,
        l.Id AS LocationId, l.Name AS LocationName, l.Slug AS LocationSlug,
        c.Name AS CategoryName, c.Slug AS CategorySlug,
        u.DisplayName AS AuthorName
    FROM dbo.Articles_vch a
    LEFT JOIN dbo.ReviewArticleContent b ON b.ArticleId = a.Id
    LEFT JOIN dbo.Locations_vch l ON l.Id = a.LocationId
    JOIN dbo.Users_vch u     ON u.Id = a.AuthorId
    LEFT JOIN dbo.Categories_vch c ON c.Id = a.CategoryId
    LEFT JOIN dbo.ArticleTranslations_vch tr ON tr.ArticleId = a.Id AND tr.Language = @Language AND tr.PublishedTitle IS NOT NULL
    WHERE a.Id = @Id AND (@IncludeDraft = 1 OR a.Status = 1);

    -- 2. Khách sạn, dịch vụ gắn với bài
    SELECT
        p.Id, p.Type, p.Name, p.Slug, p.Address, p.StarRating, p.PriceFrom, p.PriceTo, p.BookingUrl,
        ap.Relation, ap.DistanceKm, ap.Note
    FROM dbo.ArticlePlaces_vch ap
    JOIN dbo.Places_vch p ON p.Id = ap.PlaceId
    WHERE ap.ArticleId = @Id AND p.IsActive = 1
    ORDER BY ap.Position, ap.DistanceKm;

    -- 3. Thẻ
    SELECT t.Name, t.Slug
    FROM dbo.ArticleTags_vch at
    JOIN dbo.Tags_vch t ON t.Id = at.TagId
    WHERE at.ArticleId = @Id
    ORDER BY t.Name;

    SELECT tr.Language
    FROM dbo.ArticleTranslations_vch tr
    JOIN dbo.Articles_vch a ON a.Id = tr.ArticleId AND a.Status = 1
    WHERE tr.ArticleId = @Id AND tr.PublishedTitle IS NOT NULL
    ORDER BY tr.Language;
END
