CREATE OR ALTER PROCEDURE dbo.usp_ArticleTranslation_Save
    @ArticleId BIGINT,
    @Language VARCHAR(12),
    @Title NVARCHAR(300),
    @Summary NVARCHAR(1000),
    @ContentJson NVARCHAR(MAX),
    @SourceVersion INT,
    @EditorId BIGINT,
    @RowVer BINARY(8) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRAN;

    DECLARE @CurrentSourceVersion INT, @CurrentRowVer BINARY(8);
    SELECT @CurrentSourceVersion = Version FROM dbo.Articles_vch WITH (UPDLOCK) WHERE Id = @ArticleId;
    IF @CurrentSourceVersion IS NULL
        THROW 50404, N'Không tìm thấy bài gốc', 1;
    IF @CurrentSourceVersion <> @SourceVersion
        THROW 50409, N'Bài gốc đã thay đổi. Hãy tải lại bài và đối chiếu bản dịch.', 1;

    SELECT @CurrentRowVer = RowVer FROM dbo.ArticleTranslations_vch
    WHERE ArticleId = @ArticleId AND Language = @Language;

    IF @CurrentRowVer IS NULL AND @RowVer IS NULL
        INSERT dbo.ArticleTranslations_vch (ArticleId, Language, DraftTitle, DraftSummary, DraftContentJson, DraftSourceVersion, EditorId)
        VALUES (@ArticleId, @Language, @Title, @Summary, @ContentJson, @SourceVersion, @EditorId);
    ELSE
    BEGIN
        IF @CurrentRowVer IS NULL OR @RowVer IS NULL OR @CurrentRowVer <> @RowVer
            THROW 50409, N'Bản dịch đã thay đổi. Hãy tải lại trước khi lưu.', 1;

        UPDATE dbo.ArticleTranslations_vch
        SET DraftTitle = @Title, DraftSummary = @Summary, DraftContentJson = @ContentJson,
            DraftSourceVersion = @SourceVersion, EditorId = @EditorId, UpdatedAt = SYSUTCDATETIME()
        WHERE ArticleId = @ArticleId AND Language = @Language;
    END

    EXEC dbo.usp_ArticleTranslation_Get @ArticleId, @Language;
    COMMIT;
END
