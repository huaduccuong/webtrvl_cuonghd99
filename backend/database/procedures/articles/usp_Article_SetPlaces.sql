-- Gắn danh sách khách sạn, dịch vụ vào bài viết (thay toàn bộ danh sách cũ).
-- @PlacesJson: [{"placeId":1,"relation":1,"note":"..."}, ...]; thứ tự trong mảng = thứ tự hiển thị.
-- Khoảng cách được tự tính từ toạ độ bài viết.
CREATE OR ALTER PROCEDURE dbo.usp_Article_SetPlaces
    @ArticleId  BIGINT,
    @PlacesJson NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF ISJSON(@PlacesJson) <> 1
        THROW 50400, N'Danh sách địa điểm không đúng định dạng JSON', 1;

    DECLARE @Geo GEOGRAPHY;
    SELECT @Geo = GeoPoint FROM dbo.Articles_vch WHERE Id = @ArticleId;
    IF @@ROWCOUNT = 0
        THROW 50404, N'Bài viết không tồn tại', 1;

    DECLARE @Items TABLE (PlaceId BIGINT PRIMARY KEY, Relation TINYINT, Note NVARCHAR(500), Position INT);

    INSERT @Items (PlaceId, Relation, Note, Position)
    SELECT j.PlaceId, ISNULL(j.Relation, 1), j.Note, MIN(CAST(k.[key] AS INT))
    FROM OPENJSON(@PlacesJson) k
    CROSS APPLY OPENJSON(k.value) WITH (
        PlaceId  BIGINT        '$.placeId',
        Relation TINYINT       '$.relation',
        Note     NVARCHAR(500) '$.note'
    ) j
    WHERE j.PlaceId IS NOT NULL
    GROUP BY j.PlaceId, j.Relation, j.Note;

    IF EXISTS (SELECT 1 FROM @Items i WHERE NOT EXISTS (SELECT 1 FROM dbo.Places_vch p WHERE p.Id = i.PlaceId))
        THROW 50400, N'Có địa điểm không tồn tại', 1;

    BEGIN TRAN;
        DELETE dbo.ArticlePlaces_vch WHERE ArticleId = @ArticleId;

        INSERT dbo.ArticlePlaces_vch (ArticleId, PlaceId, Relation, DistanceKm, Note, Position)
        SELECT
            @ArticleId, i.PlaceId, i.Relation,
            CASE WHEN @Geo IS NULL THEN NULL ELSE ROUND(p.GeoPoint.STDistance(@Geo) / 1000.0, 1) END,
            i.Note, i.Position
        FROM @Items i
        JOIN dbo.Places_vch p ON p.Id = i.PlaceId;
    COMMIT;
END
