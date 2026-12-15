CREATE OR ALTER PROCEDURE dbo.usp_ArticleTranslation_Get
    @ArticleId BIGINT,
    @Language VARCHAR(12)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Language, DraftTitle AS Title, DraftSummary AS Summary, DraftContentJson AS ContentJson,
        DraftSourceVersion AS SourceVersion, PublishedSourceVersion, UpdatedAt, RowVer
    FROM dbo.ArticleTranslations_vch
    WHERE ArticleId = @ArticleId AND Language = @Language;
END
