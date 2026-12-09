-- Danh sách bài viết, lọc theo khu vực (gồm cả điểm đến con của một vùng) và từ khoá.
-- @PublishedOnly = 1: trang công khai; 0: màn quản trị (thấy cả nháp).
-- @SearchUnaccent: từ khoá đã bỏ dấu, chữ thường (C# xử lý) để tìm không dấu.
CREATE OR ALTER PROCEDURE dbo.usp_Article_List
    @LocationSlug   VARCHAR(200)  = NULL,
    @Search         NVARCHAR(200) = NULL,
    @SearchUnaccent VARCHAR(200)  = NULL,
    @Status         TINYINT       = NULL,
    @PublishedOnly  BIT           = 1,
    @Page           INT           = 1,
    @PageSize       INT           = 12
AS
BEGIN
    SET NOCOUNT ON;

    IF @Page < 1 SET @Page = 1;
    IF @PageSize NOT BETWEEN 1 AND 100 SET @PageSize = 12;
    IF @Search = N'' SET @Search = NULL;
    IF @SearchUnaccent = '' SET @SearchUnaccent = NULL;
    IF @PublishedOnly = 1 SET @Status = 1;

    DECLARE @LocationId INT = NULL;
    IF @LocationSlug IS NOT NULL AND @LocationSlug <> ''
    BEGIN
        SELECT @LocationId = Id FROM dbo.Locations WHERE Slug = @LocationSlug;
        IF @LocationId IS NULL
            THROW 50404, N'Khu vực không tồn tại', 1;
    END

    SELECT
        a.Id, a.Slug, a.Title, a.Summary, a.CoverImageUrl, a.Status,
        a.PublishedAt, a.LastUpdatedAt, a.RatingAvg, a.RatingCount, a.CommentCount, a.ViewCount,
        l.Name AS LocationName, l.Slug AS LocationSlug,
        u.DisplayName AS AuthorName,
        COUNT(*) OVER () AS TotalCount
    FROM dbo.Articles a
    JOIN dbo.Locations l ON l.Id = a.LocationId
    JOIN dbo.Users u     ON u.Id = a.AuthorId
    WHERE (@Status IS NULL OR a.Status = @Status)
      AND (@LocationId IS NULL OR a.LocationId = @LocationId OR l.ParentId = @LocationId)
      AND (@Search IS NULL
           OR a.Title LIKE N'%' + @Search + N'%'
           OR (@SearchUnaccent IS NOT NULL AND a.TitleUnaccent LIKE '%' + @SearchUnaccent + '%'))
    ORDER BY
        CASE WHEN @PublishedOnly = 1 THEN a.PublishedAt END DESC,
        a.LastUpdatedAt DESC
    OFFSET (@Page - 1) * @PageSize ROWS
    FETCH NEXT @PageSize ROWS ONLY;
END
