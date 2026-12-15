-- Chấm điểm hoặc sửa điểm cho bài viết, rồi tính lại điểm trung bình trong cùng transaction.
CREATE OR ALTER PROCEDURE dbo.usp_Rating_Upsert
    @ArticleId BIGINT,
    @UserId    BIGINT,
    @Score     TINYINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @Score NOT BETWEEN 1 AND 5
        THROW 50400, N'Điểm phải từ 1 đến 5', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Articles_vch WHERE Id = @ArticleId AND Status = 1)
        THROW 50404, N'Bài viết không tồn tại', 1;

    BEGIN TRAN;
        UPDATE dbo.Ratings_vch WITH (UPDLOCK, SERIALIZABLE)
        SET Score = @Score, UpdatedAt = SYSUTCDATETIME()
        WHERE ArticleId = @ArticleId AND UserId = @UserId;

        IF @@ROWCOUNT = 0
            INSERT dbo.Ratings_vch (ArticleId, UserId, Score) VALUES (@ArticleId, @UserId, @Score);

        UPDATE a
        SET RatingCount = s.Cnt,
            RatingAvg   = s.AvgScore
        FROM dbo.Articles_vch a
        CROSS APPLY (
            SELECT COUNT(*) AS Cnt,
                   CAST(ISNULL(AVG(CAST(r.Score AS DECIMAL(5,2))), 0) AS DECIMAL(3,2)) AS AvgScore
            FROM dbo.Ratings_vch r
            WHERE r.ArticleId = a.Id
        ) s
        WHERE a.Id = @ArticleId;
    COMMIT;

    EXEC dbo.usp_Rating_GetSummary @ArticleId = @ArticleId, @UserId = @UserId;
END
