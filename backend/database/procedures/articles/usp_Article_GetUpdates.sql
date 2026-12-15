-- Nhật ký cập nhật công khai của một bài (các lần sửa có ghi chú cho người đọc).
CREATE OR ALTER PROCEDURE dbo.usp_Article_GetUpdates
    @ArticleId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Version, ChangeNote, CreatedAt
    FROM dbo.ArticleRevisions_vch
    WHERE ArticleId = @ArticleId
      AND IsPublicNote = 1
      AND ChangeNote IS NOT NULL
    ORDER BY Version DESC;
END
