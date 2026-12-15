-- Thích / bỏ thích một bình luận. Trả về số lượt thích mới và trạng thái của người dùng.
CREATE OR ALTER PROCEDURE dbo.usp_Comment_ToggleLike
    @CommentId BIGINT,
    @UserId    BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Comments_vch WHERE Id = @CommentId AND Status = 1)
        THROW 50404, N'Bình luận không tồn tại', 1;

    DECLARE @Liked BIT;

    BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM dbo.CommentReactions_vch WITH (UPDLOCK, SERIALIZABLE)
                   WHERE CommentId = @CommentId AND UserId = @UserId)
        BEGIN
            DELETE dbo.CommentReactions_vch WHERE CommentId = @CommentId AND UserId = @UserId;
            UPDATE dbo.Comments_vch SET LikeCount = LikeCount - 1 WHERE Id = @CommentId AND LikeCount > 0;
            SET @Liked = 0;
        END
        ELSE
        BEGIN
            INSERT dbo.CommentReactions_vch (CommentId, UserId) VALUES (@CommentId, @UserId);
            UPDATE dbo.Comments_vch SET LikeCount = LikeCount + 1 WHERE Id = @CommentId;
            SET @Liked = 1;
        END
    COMMIT;

    SELECT LikeCount, @Liked AS LikedByMe
    FROM dbo.Comments_vch
    WHERE Id = @CommentId;
END
