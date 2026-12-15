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
    @LocationId    INT            = NULL,
    @Latitude      FLOAT          = NULL,
    @Longitude     FLOAT          = NULL,
    @EditorId      BIGINT,
    @ChangeNote    NVARCHAR(500)  = NULL,
    @IsPublicNote  BIT            = 0,
    @RowVer        BINARY(8)      = NULL,
    @CategoryId    INT            = NULL,
    @IsFeatured    BIT            = NULL,
    @ReviewJson    NVARCHAR(MAX)  = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF ISJSON(@ContentJson) <> 1
        THROW 50400, N'Nội dung bài viết không đúng định dạng JSON', 1;

    IF @LocationId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Locations_vch WHERE Id = @LocationId)
        THROW 50400, N'Khu vực không tồn tại', 1;

    IF @Id IS NULL AND @ReviewJson IS NULL AND @LocationId IS NULL
        THROW 50400, N'Vui lòng chọn khu vực cho bài du lịch', 1;

    IF @CategoryId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Categories_vch WHERE Id = @CategoryId)
        THROW 50400, N'Chuyên mục không tồn tại', 1;

    IF EXISTS (SELECT 1 FROM dbo.Articles_vch WHERE Slug = @Slug AND (@Id IS NULL OR Id <> @Id))
        THROW 50409, N'Đường dẫn (slug) này đã được dùng cho bài khác', 1;

    IF @Id IS NOT NULL AND @RowVer IS NULL
        THROW 50400, N'Thiếu RowVer khi sửa bài viết', 1;

    DECLARE @Geo GEOGRAPHY = NULL;
    IF @Latitude IS NOT NULL AND @Longitude IS NOT NULL
        SET @Geo = geography::Point(@Latitude, @Longitude, 4326);

    DECLARE @Version INT, @SubmittedReview BIT = CASE WHEN @ReviewJson IS NULL THEN 0 ELSE 1 END;

    BEGIN TRAN;

    IF @Id IS NULL
    BEGIN
        INSERT dbo.Articles_vch (Slug, Title, TitleUnaccent, Summary, ContentJson, CoverImageUrl, LocationId, GeoPoint, AuthorId, CategoryId, IsFeatured, ReviewJson)
        VALUES (@Slug, @Title, @TitleUnaccent, @Summary, @ContentJson, @CoverImageUrl, @LocationId, @Geo, @EditorId, @CategoryId, COALESCE(@IsFeatured, 0), @ReviewJson);

        SET @Id = SCOPE_IDENTITY();
        SET @Version = 1;
    END
    ELSE
    BEGIN
        DECLARE @ExistingReview NVARCHAR(MAX), @CurrentStatus TINYINT, @CurrentVersion BIGINT;
        SELECT @ExistingReview = CASE WHEN a.ReviewJson IS NULL THEN NULL
                   ELSE JSON_MODIFY(a.ReviewJson, '$.sources', JSON_QUERY(a.SourcesJson)) END,
               @CurrentStatus = a.Status, @CurrentVersion = a.EditVersion
        FROM dbo.Articles_vch a WITH (UPDLOCK)
        WHERE a.Id = @Id;

        IF @CurrentStatus IS NULL
            THROW 50404, N'Bài viết không tồn tại', 1;
        IF @CurrentVersion <> CONVERT(BIGINT, @RowVer)
            THROW 50409, N'Bài đã có người khác sửa. Hãy tải lại trang trước khi lưu.', 1;

        SET @ReviewJson = COALESCE(@ReviewJson, @ExistingReview);
        IF @ReviewJson IS NULL AND @LocationId IS NULL
            THROW 50400, N'Vui lòng chọn khu vực cho bài du lịch', 1;
        IF @CurrentStatus = 1 AND @ReviewJson IS NOT NULL
            AND (NOT EXISTS (SELECT 1 FROM OPENJSON(@ReviewJson, '$.sources'))
                OR NOT EXISTS (SELECT 1 FROM OPENJSON(@ContentJson)))
            THROW 50400, N'Bài review công khai cần có nội dung và ít nhất một nguồn tham khảo', 1;

        UPDATE dbo.Articles_vch
        SET Slug          = @Slug,
            Title         = @Title,
            TitleUnaccent = @TitleUnaccent,
            Summary       = @Summary,
            ContentJson   = @ContentJson,
            CoverImageUrl = @CoverImageUrl,
            CategoryId    = CASE WHEN @SubmittedReview = 0 THEN COALESCE(@CategoryId, CategoryId) ELSE @CategoryId END,
            IsFeatured    = COALESCE(@IsFeatured, IsFeatured),
            LocationId    = @LocationId,
            GeoPoint      = @Geo,
            ReviewJson    = @ReviewJson,
            LastUpdatedAt = SYSUTCDATETIME(),
            @Version      = Version = Version + 1,
            EditVersion   = EditVersion + 1
        WHERE Id = @Id;
    END

    IF @ReviewJson IS NOT NULL
    BEGIN
        DECLARE @SourcesJson NVARCHAR(MAX) = COALESCE(JSON_QUERY(@ReviewJson, '$.sources'), N'[]');
        UPDATE a SET Introduction = source.Introduction, Pros = source.Pros,
            Cons = source.Cons, Verdict = source.Verdict,
            GalleryImagesJson = source.GalleryImagesJson, VideosJson = source.VideosJson,
            AffiliateLinksJson = source.AffiliateLinksJson, SourcesJson = @SourcesJson,
            ExtraSectionsJson = source.ExtraSectionsJson
        FROM dbo.Articles_vch a
        CROSS APPLY dbo.ufn_ReviewArticleFields(@ContentJson) source
        WHERE a.Id = @Id;
    END

    INSERT dbo.ArticleRevisions_vch (ArticleId, Version, Title, ContentJson, EditorId, ChangeNote, IsPublicNote, ReviewJson)
    VALUES (@Id, @Version, @Title, @ContentJson, @EditorId, @ChangeNote, @IsPublicNote, @ReviewJson);

    SELECT Id, Slug, Version, CONVERT(BINARY(8), EditVersion) AS RowVer
    FROM dbo.Articles_vch
    WHERE Id = @Id;
    COMMIT;
END
