CREATE OR ALTER PROCEDURE dbo.usp_Bookmark_Set
    @UserId BIGINT,
    @ArticleId BIGINT,
    @Saved BIT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @Saved = 0
        DELETE dbo.Bookmarks_vch WHERE UserId = @UserId AND ArticleId = @ArticleId;
    ELSE
    BEGIN
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM dbo.Articles_vch WITH (HOLDLOCK) WHERE Id = @ArticleId AND Status = 1)
            THROW 50404, N'Không tìm thấy bài viết', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Bookmarks_vch WITH (UPDLOCK, HOLDLOCK) WHERE UserId = @UserId AND ArticleId = @ArticleId)
            INSERT dbo.Bookmarks_vch (UserId, ArticleId) VALUES (@UserId, @ArticleId);
        COMMIT;
    END
END
