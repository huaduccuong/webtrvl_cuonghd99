-- Lấy bài viết để mở trong trình soạn (kèm RowVer để chống sửa đè).
CREATE OR ALTER PROCEDURE dbo.usp_Article_GetForEdit
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        a.Id, a.Slug, a.Title, a.Summary,
        CASE WHEN a.ReviewJson IS NULL THEN a.ContentJson ELSE COALESCE(b.ContentJson, N'[]') END AS ContentJson,
        a.CoverImageUrl,
        CASE WHEN b.ArticleId IS NULL THEN a.ReviewJson
            ELSE JSON_MODIFY(a.ReviewJson, '$.sources', JSON_QUERY(b.SourcesJson)) END AS ReviewJson,
        a.LocationId, a.GeoPoint.Lat AS Latitude, a.GeoPoint.Long AS Longitude,
        a.CategoryId, a.IsFeatured, a.Status, a.Version, a.PublishedAt, a.LastUpdatedAt,
        CONVERT(BINARY(8), a.EditVersion) AS RowVer
    FROM dbo.Articles_vch a
    LEFT JOIN dbo.ReviewArticleContent b ON b.ArticleId = a.Id
    WHERE a.Id = @Id;
END
