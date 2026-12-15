-- Điểm trung bình, số lượt, phân bố 1-5 sao và điểm của chính người đang xem (nếu có).
CREATE OR ALTER PROCEDURE dbo.usp_Rating_GetSummary
    @ArticleId BIGINT,
    @UserId    BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        a.RatingAvg   AS Average,
        a.RatingCount AS [Count],
        (SELECT r2.Score FROM dbo.Ratings_vch r2 WHERE r2.ArticleId = a.Id AND r2.UserId = @UserId) AS MyScore,
        ISNULL(SUM(CASE WHEN r.Score = 1 THEN 1 ELSE 0 END), 0) AS Star1,
        ISNULL(SUM(CASE WHEN r.Score = 2 THEN 1 ELSE 0 END), 0) AS Star2,
        ISNULL(SUM(CASE WHEN r.Score = 3 THEN 1 ELSE 0 END), 0) AS Star3,
        ISNULL(SUM(CASE WHEN r.Score = 4 THEN 1 ELSE 0 END), 0) AS Star4,
        ISNULL(SUM(CASE WHEN r.Score = 5 THEN 1 ELSE 0 END), 0) AS Star5
    FROM dbo.Articles_vch a
    LEFT JOIN dbo.Ratings_vch r ON r.ArticleId = a.Id
    WHERE a.Id = @ArticleId
    GROUP BY a.Id, a.RatingAvg, a.RatingCount;
END
