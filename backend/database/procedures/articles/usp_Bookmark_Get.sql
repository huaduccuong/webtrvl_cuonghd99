CREATE OR ALTER PROCEDURE dbo.usp_Bookmark_Get
    @UserId BIGINT,
    @ArticleId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CONVERT(BIT, CASE WHEN EXISTS (
        SELECT 1 FROM dbo.Bookmarks_vch WHERE UserId = @UserId AND ArticleId = @ArticleId
    ) THEN 1 ELSE 0 END);
END
