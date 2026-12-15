-- Đổi trạng thái bài: 0 nháp, 1 xuất bản, 2 lưu trữ.
-- Xuất bản thì ghi PublishedAt (lần đầu), cập nhật LastUpdatedAt và báo cho người đã lưu bài.
CREATE OR ALTER PROCEDURE dbo.usp_Article_SetStatus
    @Id       BIGINT,
    @Status   TINYINT,
    @EditorId BIGINT,
    @RowVer   BINARY(8) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @Status NOT IN (0, 1, 2)
        THROW 50400, N'Trạng thái không hợp lệ', 1;

    BEGIN TRAN;
    DECLARE @CurrentStatus TINYINT, @CurrentVersion BIGINT, @ReviewJson NVARCHAR(MAX), @ContentJson NVARCHAR(MAX);
    SELECT @CurrentStatus = Status, @CurrentVersion = EditVersion, @ReviewJson = ReviewJson, @ContentJson = ContentJson
    FROM dbo.Articles_vch WITH (UPDLOCK) WHERE Id = @Id;

    IF @CurrentStatus IS NULL
        THROW 50404, N'Bài viết không tồn tại', 1;

    IF @RowVer IS NOT NULL AND @CurrentVersion <> CONVERT(BIGINT, @RowVer)
        THROW 50409, N'Bài đã có người khác sửa. Hãy tải lại trang trước khi đổi trạng thái.', 1;

    IF @Status = 1 AND @ReviewJson IS NOT NULL
        AND (NOT EXISTS (SELECT 1 FROM OPENJSON(@ReviewJson, '$.sources'))
            OR NOT EXISTS (SELECT 1 FROM OPENJSON(@ContentJson)))
        THROW 50400, N'Bài review công khai cần có nội dung và ít nhất một nguồn tham khảo', 1;

    IF @Status <> @CurrentStatus
    BEGIN
        UPDATE dbo.Articles_vch
        SET Status        = @Status,
            PublishedAt   = CASE WHEN @Status = 1 AND PublishedAt IS NULL THEN SYSUTCDATETIME() ELSE PublishedAt END,
            LastUpdatedAt = SYSUTCDATETIME(),
            EditVersion   = EditVersion + 1
        WHERE Id = @Id;

        IF @Status = 1
            INSERT dbo.Notifications_vch (UserId, Type, PayloadJson)
            SELECT b.UserId, 2, CONCAT(N'{"articleId":', @Id, N'}')
            FROM dbo.Bookmarks_vch b
            WHERE b.ArticleId = @Id AND b.UserId <> @EditorId;
    END

    SELECT Id, Status, PublishedAt, LastUpdatedAt, CONVERT(BINARY(8), EditVersion) AS RowVer
    FROM dbo.Articles_vch
    WHERE Id = @Id;
    COMMIT;
END
