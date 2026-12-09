-- Chi tiết bài viết cho trang công khai. Trả về 3 bảng kết quả:
--   1. Bài viết   2. Khách sạn, dịch vụ gắn với bài   3. Thẻ
-- Luôn trả đủ 3 bảng (rỗng nếu không thấy bài) để C# đọc ổn định.
CREATE OR ALTER PROCEDURE dbo.usp_Article_GetBySlug
    @Slug         VARCHAR(200),
    @IncludeDraft BIT = 0,
    @CountView    BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Id BIGINT;
    SELECT @Id = Id
    FROM dbo.Articles
    WHERE Slug = @Slug AND (@IncludeDraft = 1 OR Status = 1);

    IF @Id IS NOT NULL AND @CountView = 1
        UPDATE dbo.Articles SET ViewCount = ViewCount + 1 WHERE Id = @Id;

    -- 1. Bài viết
    SELECT
        a.Id, a.Slug, a.Title, a.Summary, a.ContentJson, a.CoverImageUrl, a.Status, a.Version,
        a.PublishedAt, a.LastUpdatedAt, a.LastReviewedAt,
        a.RatingAvg, a.RatingCount, a.CommentCount, a.ViewCount,
        a.GeoPoint.Lat AS Latitude, a.GeoPoint.Long AS Longitude,
        l.Id AS LocationId, l.Name AS LocationName, l.Slug AS LocationSlug,
        u.DisplayName AS AuthorName
    FROM dbo.Articles a
    JOIN dbo.Locations l ON l.Id = a.LocationId
    JOIN dbo.Users u     ON u.Id = a.AuthorId
    WHERE a.Id = @Id;

    -- 2. Khách sạn, dịch vụ gắn với bài
    SELECT
        p.Id, p.Type, p.Name, p.Slug, p.Address, p.StarRating, p.PriceFrom, p.PriceTo, p.BookingUrl,
        ap.Relation, ap.DistanceKm, ap.Note
    FROM dbo.ArticlePlaces ap
    JOIN dbo.Places p ON p.Id = ap.PlaceId
    WHERE ap.ArticleId = @Id AND p.IsActive = 1
    ORDER BY ap.Position, ap.DistanceKm;

    -- 3. Thẻ
    SELECT t.Name, t.Slug
    FROM dbo.ArticleTags at
    JOIN dbo.Tags t ON t.Id = at.TagId
    WHERE at.ArticleId = @Id
    ORDER BY t.Name;
END
