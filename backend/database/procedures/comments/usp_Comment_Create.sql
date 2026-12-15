-- Thêm bình luận: kiểm tra, ghi bình luận, tăng số đếm và tạo thông báo trong một transaction.
-- Trả lời một câu trả lời thì gắn về bình luận gốc (chỉ 2 cấp như Facebook).
CREATE OR ALTER PROCEDURE dbo.usp_Comment_Create
    @ArticleId BIGINT,
    @UserId    BIGINT,
    @ParentId  BIGINT = NULL,
    @Content   NVARCHAR(4000)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;   -- có lỗi là huỷ toàn bộ transaction

    IF NOT EXISTS (SELECT 1 FROM dbo.Articles_vch WHERE Id = @ArticleId AND Status = 1)
        THROW 50404, N'Bài viết không tồn tại', 1;

    IF LEN(LTRIM(RTRIM(@Content))) = 0
        THROW 50400, N'Nội dung bình luận không được để trống', 1;

    DECLARE @RootId BIGINT = NULL, @ReplyToUser BIGINT = NULL;

    IF @ParentId IS NOT NULL
    BEGIN
        SELECT @RootId = COALESCE(ParentId, Id), @ReplyToUser = UserId
        FROM dbo.Comments_vch
        WHERE Id = @ParentId AND ArticleId = @ArticleId AND Status = 1;

        IF @RootId IS NULL
            THROW 50404, N'Bình luận cần trả lời không tồn tại', 1;
    END

    DECLARE @Id BIGINT;

    BEGIN TRAN;
        INSERT dbo.Comments_vch (ArticleId, UserId, ParentId, Content)
        VALUES (@ArticleId, @UserId, @RootId, @Content);

        SET @Id = SCOPE_IDENTITY();

        UPDATE dbo.Articles_vch SET CommentCount = CommentCount + 1 WHERE Id = @ArticleId;

        IF @RootId IS NOT NULL
            UPDATE dbo.Comments_vch SET ReplyCount = ReplyCount + 1 WHERE Id = @RootId;

        IF @ReplyToUser IS NOT NULL AND @ReplyToUser <> @UserId
            INSERT dbo.Notifications_vch (UserId, Type, PayloadJson)
            VALUES (@ReplyToUser, 1, CONCAT(N'{"articleId":', @ArticleId, N',"commentId":', @Id, N'}'));
    COMMIT;

    -- Trả về bình luận vừa tạo để frontend hiện ngay
    SELECT
        c.Id, c.ParentId, c.Content, c.Status, c.LikeCount, c.ReplyCount, c.CreatedAt, c.EditedAt,
        u.Id AS UserId, u.DisplayName, u.AvatarUrl,
        CAST(0 AS BIT) AS LikedByMe
    FROM dbo.Comments_vch c
    JOIN dbo.Users_vch u ON u.Id = c.UserId
    WHERE c.Id = @Id;
END
