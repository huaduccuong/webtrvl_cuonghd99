-- Xoá mềm bình luận (Status = 3). Chủ bình luận hoặc người có quyền kiểm duyệt mới xoá được.
CREATE OR ALTER PROCEDURE dbo.usp_Comment_Delete
    @CommentId   BIGINT,
    @UserId      BIGINT,
    @CanModerate BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OwnerId BIGINT, @ArticleId BIGINT, @ParentId BIGINT, @Status TINYINT;

    SELECT @OwnerId = UserId, @ArticleId = ArticleId, @ParentId = ParentId, @Status = Status
    FROM dbo.Comments_vch
    WHERE Id = @CommentId;

    IF @OwnerId IS NULL OR @Status = 3
        THROW 50404, N'Bình luận không tồn tại', 1;

    IF @OwnerId <> @UserId AND @CanModerate = 0
        THROW 50403, N'Bạn không có quyền xoá bình luận này', 1;

    BEGIN TRAN;
        UPDATE dbo.Comments_vch SET @Status = Status, Status = 3
        WHERE Id = @CommentId AND Status <> 3;

        IF @@ROWCOUNT = 0
            THROW 50404, N'Bình luận không tồn tại', 1;

        IF @Status = 1
        BEGIN
            UPDATE dbo.Articles_vch SET CommentCount = CommentCount - 1
            WHERE Id = @ArticleId AND CommentCount > 0;

            IF @ParentId IS NOT NULL
                UPDATE dbo.Comments_vch SET ReplyCount = ReplyCount - 1
                WHERE Id = @ParentId AND ReplyCount > 0;
        END
    COMMIT;
END
