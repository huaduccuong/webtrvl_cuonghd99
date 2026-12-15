-- Danh sách bình luận của một bài, mới nhất trước, phân trang theo con trỏ (@BeforeId).
-- Trả về 2 bảng: 1. bình luận gốc của trang này   2. toàn bộ câu trả lời của các bình luận gốc đó.
-- Bình luận gốc đã xoá nhưng còn câu trả lời vẫn hiện (nội dung để trống) để không vỡ chuỗi.
CREATE OR ALTER PROCEDURE dbo.usp_Comment_List
    @ArticleId BIGINT,
    @BeforeId  BIGINT = NULL,
    @PageSize  INT    = 20,
    @ViewerId  BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @PageSize NOT BETWEEN 1 AND 50 SET @PageSize = 20;

    DECLARE @Roots TABLE (Id BIGINT PRIMARY KEY);

    INSERT @Roots (Id)
    SELECT TOP (@PageSize) c.Id
    FROM dbo.Comments_vch c
    WHERE c.ArticleId = @ArticleId
      AND c.ParentId IS NULL
      AND (c.Status = 1 OR (c.Status = 3 AND c.ReplyCount > 0))
      AND (@BeforeId IS NULL OR c.Id < @BeforeId)
    ORDER BY c.Id DESC;

    -- 1. Bình luận gốc
    SELECT
        c.Id, c.ParentId,
        CASE WHEN c.Status = 3 THEN N'' ELSE c.Content END AS Content,
        c.Status, c.LikeCount, c.ReplyCount, c.CreatedAt, c.EditedAt,
        u.Id AS UserId, u.DisplayName, u.AvatarUrl,
        CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.CommentReactions_vch cr
                               WHERE cr.CommentId = c.Id AND cr.UserId = @ViewerId)
                  THEN 1 ELSE 0 END AS BIT) AS LikedByMe
    FROM dbo.Comments_vch c
    JOIN @Roots r       ON r.Id = c.Id
    JOIN dbo.Users_vch u    ON u.Id = c.UserId
    ORDER BY c.Id DESC;

    -- 2. Câu trả lời
    SELECT
        c.Id, c.ParentId, c.Content, c.Status, c.LikeCount, c.ReplyCount, c.CreatedAt, c.EditedAt,
        u.Id AS UserId, u.DisplayName, u.AvatarUrl,
        CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.CommentReactions_vch cr
                               WHERE cr.CommentId = c.Id AND cr.UserId = @ViewerId)
                  THEN 1 ELSE 0 END AS BIT) AS LikedByMe
    FROM dbo.Comments_vch c
    JOIN @Roots r    ON r.Id = c.ParentId
    JOIN dbo.Users_vch u ON u.Id = c.UserId
    WHERE c.Status = 1
    ORDER BY c.Id ASC;
END
