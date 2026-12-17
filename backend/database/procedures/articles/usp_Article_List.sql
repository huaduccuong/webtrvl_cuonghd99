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
    @PageSize       INT           = 12,
    @CategorySlug   VARCHAR(100)  = NULL,
    @FeaturedOnly   BIT           = 0,
    @MostViewed     BIT           = 0,
    @BookmarkUserId BIGINT        = NULL,
    @Language       VARCHAR(12)   = 'vi',
    @ReviewOnly     BIT           = NULL,
    @VouchersOnly   BIT           = 0,
    @HomeFeatured   BIT           = 0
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
        SELECT @LocationId = Id FROM dbo.Locations_vch WHERE Slug = @LocationSlug;
        IF @LocationId IS NULL
            THROW 50404, N'Khu vực không tồn tại', 1;
    END

    DECLARE @Now DATETIMEOFFSET = TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00');

    SELECT a.Id, b.CreatedAt AS SavedAt
    INTO #Matches
    FROM dbo.Articles_vch a
    LEFT JOIN dbo.Locations_vch l ON l.Id = a.LocationId
    LEFT JOIN dbo.Categories_vch c ON c.Id = a.CategoryId
    LEFT JOIN dbo.Bookmarks_vch b ON b.ArticleId = a.Id AND b.UserId = @BookmarkUserId
    LEFT JOIN dbo.ArticleTranslations_vch tr ON tr.ArticleId = a.Id AND tr.Language = @Language AND tr.PublishedTitle IS NOT NULL
    WHERE (@Status IS NULL OR a.Status = @Status)
      AND (@LocationId IS NULL OR a.LocationId = @LocationId OR l.ParentId = @LocationId)
      AND (@CategorySlug IS NULL OR c.Slug = @CategorySlug)
      AND (@FeaturedOnly = 0 OR a.IsFeatured = 1)
      AND (@BookmarkUserId IS NULL OR b.ArticleId IS NOT NULL)
      AND (@ReviewOnly IS NULL OR @ReviewOnly = CONVERT(BIT, CASE WHEN a.ReviewJson IS NULL THEN 0 ELSE 1 END))
      AND (@VouchersOnly = 0 OR EXISTS (
          SELECT 1 FROM OPENJSON(a.ReviewJson, '$.offers')
          WITH (StartsAt VARCHAR(40) '$.startsAt', EndsAt VARCHAR(40) '$.endsAt') offer
          WHERE TRY_CONVERT(DATETIMEOFFSET, offer.EndsAt) > @Now
            AND (offer.StartsAt IS NULL OR TRY_CONVERT(DATETIMEOFFSET, offer.StartsAt) <= @Now)
      ))
      AND (@Search IS NULL
           OR CHARINDEX(@Search, a.Title) > 0
           OR CHARINDEX(@Search, a.Summary COLLATE Latin1_General_100_CI_AI) > 0
           OR CHARINDEX(@Search, tr.PublishedTitle COLLATE Latin1_General_100_CI_AI) > 0
           OR CHARINDEX(@Search, tr.PublishedSummary COLLATE Latin1_General_100_CI_AI) > 0
           OR CHARINDEX(@Search, l.Name COLLATE Latin1_General_100_CI_AI) > 0
           OR CHARINDEX(@Search, JSON_VALUE(a.ReviewJson, '$.productName') COLLATE Latin1_General_100_CI_AI) > 0
           OR (@SearchUnaccent IS NOT NULL AND CHARINDEX(@SearchUnaccent, a.TitleUnaccent) > 0));

    DECLARE @Total INT = @@ROWCOUNT;

    IF @HomeFeatured = 1
    BEGIN
        -- Chọn tối đa ba bài nổi bật, rồi lấp phần còn lại bằng các bài mới.
        -- Thứ tự hiển thị được quyết định riêng ở SELECT cuối theo ngày xuất bản.
        ;WITH Ranked AS (
            SELECT a.Id, a.IsFeatured, a.PublishedAt, a.LastUpdatedAt,
                ROW_NUMBER() OVER (
                    PARTITION BY a.IsFeatured
                    ORDER BY a.PublishedAt DESC, a.LastUpdatedAt DESC, a.Id DESC
                ) AS FeatureRank
            FROM #Matches m
            JOIN dbo.Articles_vch a ON a.Id = m.Id
        ),
        Chosen AS (
            SELECT TOP (@PageSize) Id
            FROM Ranked
            ORDER BY CASE WHEN IsFeatured = 1 AND FeatureRank <= 3 THEN 0 ELSE 1 END,
                PublishedAt DESC, LastUpdatedAt DESC, Id DESC
        )
        DELETE m FROM #Matches m
        WHERE NOT EXISTS (SELECT 1 FROM Chosen WHERE Chosen.Id = m.Id);
        SELECT @Total = COUNT(*) FROM #Matches;
    END

    SELECT
        a.Id, a.Slug, COALESCE(tr.PublishedTitle, a.Title) AS Title,
        CASE WHEN tr.Language IS NULL THEN a.Summary ELSE tr.PublishedSummary END AS Summary,
        COALESCE(tr.Language, 'vi') AS ContentLanguage, a.CoverImageUrl, a.Status, a.IsFeatured,
        a.PublishedAt, a.LastUpdatedAt, a.RatingAvg, a.RatingCount, a.CommentCount, a.ViewCount,
        l.Name AS LocationName, l.Slug AS LocationSlug,
        c.Name AS CategoryName, c.Slug AS CategorySlug,
        u.DisplayName AS AuthorName,
        CONVERT(BIT, CASE WHEN a.ReviewJson IS NULL THEN 0 ELSE 1 END) AS IsReview
    FROM #Matches m
    JOIN dbo.Articles_vch a ON a.Id = m.Id
    LEFT JOIN dbo.Locations_vch l ON l.Id = a.LocationId
    JOIN dbo.Users_vch u     ON u.Id = a.AuthorId
    LEFT JOIN dbo.Categories_vch c ON c.Id = a.CategoryId
    LEFT JOIN dbo.ArticleTranslations_vch tr ON tr.ArticleId = a.Id AND tr.Language = @Language AND tr.PublishedTitle IS NOT NULL
    WHERE @PublishedOnly = 0 OR a.Status = 1
    ORDER BY
        m.SavedAt DESC,
        CASE WHEN @MostViewed = 1 THEN a.ViewCount END DESC,
        CASE WHEN @PublishedOnly = 1 THEN a.PublishedAt END DESC,
        a.LastUpdatedAt DESC, a.Id DESC
    OFFSET (CONVERT(BIGINT, @Page) - 1) * @PageSize ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    SELECT @Total;
END
