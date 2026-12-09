-- Tạo mới (@Id NULL) hoặc sửa bài viết. Mỗi lần lưu tăng Version và ghi một dòng ArticleRevisions.
-- Khi sửa phải gửi @RowVer lấy lúc mở bài: người khác đã lưu trước thì báo lỗi 409, không ghi đè.
CREATE OR ALTER PROCEDURE dbo.usp_Article_Save
    @Id            BIGINT         = NULL,
    @Slug          VARCHAR(200),
    @Title         NVARCHAR(300),
    @TitleUnaccent VARCHAR(300),
    @Summary       NVARCHAR(1000) = NULL,
    @ContentJson   NVARCHAR(MAX),
    @CoverImageUrl NVARCHAR(1000) = NULL,
    @LocationId    INT,
    @Latitude      FLOAT          = NULL,
    @Longitude     FLOAT          = NULL,
    @EditorId      BIGINT,
    @ChangeNote    NVARCHAR(500)  = NULL,
    @IsPublicNote  BIT            = 0,
    @RowVer        BINARY(8)      = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF ISJSON(@ContentJson) <> 1
        THROW 50400, N'Nội dung bài viết không đúng định dạng JSON', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Locations WHERE Id = @LocationId)
        THROW 50400, N'Khu vực không tồn tại', 1;

    IF EXISTS (SELECT 1 FROM dbo.Articles WHERE Slug = @Slug AND (@Id IS NULL OR Id <> @Id))
        THROW 50409, N'Đường dẫn (slug) này đã được dùng cho bài khác', 1;

    IF @Id IS NOT NULL AND @RowVer IS NULL
        THROW 50400, N'Thiếu RowVer khi sửa bài viết', 1;

    DECLARE @Geo GEOGRAPHY = NULL;
    IF @Latitude IS NOT NULL AND @Longitude IS NOT NULL
        SET @Geo = geography::Point(@Latitude, @Longitude, 4326);

    DECLARE @Version INT;

    BEGIN TRAN;

    IF @Id IS NULL
    BEGIN
        INSERT dbo.Articles (Slug, Title, TitleUnaccent, Summary, ContentJson, CoverImageUrl, LocationId, GeoPoint, AuthorId)
        VALUES (@Slug, @Title, @TitleUnaccent, @Summary, @ContentJson, @CoverImageUrl, @LocationId, @Geo, @EditorId);

        SET @Id = SCOPE_IDENTITY();
        SET @Version = 1;
    END
    ELSE
    BEGIN
        UPDATE dbo.Articles
        SET Slug          = @Slug,
            Title         = @Title,
            TitleUnaccent = @TitleUnaccent,
            Summary       = @Summary,
            ContentJson   = @ContentJson,
            CoverImageUrl = @CoverImageUrl,
            LocationId    = @LocationId,
            GeoPoint      = @Geo,
            LastUpdatedAt = SYSUTCDATETIME(),
            @Version      = Version = Version + 1
        WHERE Id = @Id AND RowVer = @RowVer;

        IF @@ROWCOUNT = 0
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.Articles WHERE Id = @Id)
                THROW 50404, N'Bài viết không tồn tại', 1;

            THROW 50409, N'Bài đã có người khác sửa. Hãy tải lại trang trước khi lưu.', 1;
        END
    END

    INSERT dbo.ArticleRevisions (ArticleId, Version, Title, ContentJson, EditorId, ChangeNote, IsPublicNote)
    VALUES (@Id, @Version, @Title, @ContentJson, @EditorId, @ChangeNote, @IsPublicNote);

    COMMIT;

    SELECT Id, Slug, Version, RowVer
    FROM dbo.Articles
    WHERE Id = @Id;
END
