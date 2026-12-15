CREATE OR ALTER PROCEDURE dbo.usp_ArticleTranslation_SetPublished
    @ArticleId BIGINT,
    @Language VARCHAR(12),
    @IsPublished BIT,
    @EditorId BIGINT,
    @RowVer BINARY(8)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRAN;

    DECLARE @CurrentSourceVersion INT, @DraftSourceVersion INT, @CurrentRowVer BINARY(8), @ArticleStatus TINYINT;
    SELECT @CurrentSourceVersion = Version, @ArticleStatus = Status
    FROM dbo.Articles_vch WITH (UPDLOCK) WHERE Id = @ArticleId;
    SELECT @DraftSourceVersion = DraftSourceVersion, @CurrentRowVer = RowVer FROM dbo.ArticleTranslations_vch
    WHERE ArticleId = @ArticleId AND Language = @Language;

    IF @DraftSourceVersion IS NULL
        THROW 50404, N'Không tìm thấy bản dịch', 1;
    IF @CurrentRowVer <> @RowVer
        THROW 50409, N'Bản dịch đã thay đổi. Hãy tải lại trước khi đổi trạng thái.', 1;
    IF @IsPublished = 1 AND @ArticleStatus <> 1
        THROW 50409, N'Hãy xuất bản bài gốc trước khi xuất bản bản dịch.', 1;
    IF @IsPublished = 1 AND @DraftSourceVersion <> @CurrentSourceVersion
        THROW 50409, N'Bản dịch dựa trên phiên bản cũ của bài gốc. Hãy cập nhật và lưu lại.', 1;

    UPDATE dbo.ArticleTranslations_vch
    SET PublishedTitle = CASE WHEN @IsPublished = 1 THEN DraftTitle END,
        PublishedSummary = CASE WHEN @IsPublished = 1 THEN DraftSummary END,
        PublishedContentJson = CASE WHEN @IsPublished = 1 THEN DraftContentJson END,
        PublishedSourceVersion = CASE WHEN @IsPublished = 1 THEN DraftSourceVersion END,
        EditorId = @EditorId, UpdatedAt = SYSUTCDATETIME()
    WHERE ArticleId = @ArticleId AND Language = @Language;

    EXEC dbo.usp_ArticleTranslation_Get @ArticleId, @Language;
    COMMIT;
END
