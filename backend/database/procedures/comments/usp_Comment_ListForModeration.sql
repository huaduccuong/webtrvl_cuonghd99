CREATE OR ALTER PROCEDURE dbo.usp_Comment_ListForModeration
    @BeforeId BIGINT = NULL,
    @PageSize INT = 20
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@PageSize)
        c.Id, c.ParentId, c.Content, c.CreatedAt, c.LikeCount,
        a.Title AS ArticleTitle, a.Slug AS ArticleSlug, a.Status AS ArticleStatus,
        u.DisplayName
    FROM dbo.Comments_vch c
    JOIN dbo.Articles_vch a ON a.Id = c.ArticleId
    JOIN dbo.Users_vch u ON u.Id = c.UserId
    WHERE c.Status = 1 AND (@BeforeId IS NULL OR c.Id < @BeforeId)
    ORDER BY c.Id DESC;
END
