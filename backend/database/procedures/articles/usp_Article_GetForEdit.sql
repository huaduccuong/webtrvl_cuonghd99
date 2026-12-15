-- Lấy bài viết để mở trong trình soạn (kèm RowVer để chống sửa đè).
CREATE OR ALTER PROCEDURE dbo.usp_Article_GetForEdit
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        a.Id, a.Slug, a.Title, a.Summary, a.ContentJson, a.CoverImageUrl, a.ReviewJson,
        a.LocationId, a.GeoPoint.Lat AS Latitude, a.GeoPoint.Long AS Longitude,
        a.CategoryId, a.IsFeatured, a.Status, a.Version, a.PublishedAt, a.LastUpdatedAt,
        CONVERT(BINARY(8), a.EditVersion) AS RowVer
    FROM dbo.Articles_vch a
    WHERE a.Id = @Id;
END
