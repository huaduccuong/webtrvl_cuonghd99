-- Đổi trạng thái bài: 0 nháp, 1 xuất bản, 2 lưu trữ.
-- Xuất bản thì ghi PublishedAt (lần đầu), cập nhật LastUpdatedAt và báo cho người đã lưu bài.
CREATE OR ALTER PROCEDURE dbo.usp_Article_SetStatus
    @Id       BIGINT,
    @Status   TINYINT,
    @EditorId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @Status NOT IN (0, 1, 2)
        THROW 50400, N'Trạng thái không hợp lệ', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Articles WHERE Id = @Id)
        THROW 50404, N'Bài viết không tồn tại', 1;

    BEGIN TRAN;
        UPDATE dbo.Articles
        SET Status        = @Status,
            PublishedAt   = CASE WHEN @Status = 1 AND PublishedAt IS NULL THEN SYSUTCDATETIME() ELSE PublishedAt END,
            LastUpdatedAt = CASE WHEN @Status = 1 THEN SYSUTCDATETIME() ELSE LastUpdatedAt END
        WHERE Id = @Id;

        IF @Status = 1
            INSERT dbo.Notifications (UserId, Type, PayloadJson)
            SELECT b.UserId, 2, CONCAT(N'{"articleId":', @Id, N'}')
            FROM dbo.Bookmarks b
            WHERE b.ArticleId = @Id AND b.UserId <> @EditorId;
    COMMIT;

    SELECT Id, Status, PublishedAt, LastUpdatedAt, RowVer
    FROM dbo.Articles
    WHERE Id = @Id;
END
