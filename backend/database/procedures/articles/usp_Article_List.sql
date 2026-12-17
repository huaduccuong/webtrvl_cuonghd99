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

    SELECT a.Id, b.CreatedAt AS SavedAt, 0 AS SearchRank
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
      ));

    IF @Search IS NOT NULL
    BEGIN
        DECLARE @Phrase NVARCHAR(200) = REPLACE(LOWER(@Search), N'đ', N'd');
        DECLARE @Words TABLE (Word NVARCHAR(200) COLLATE Latin1_General_100_CI_AI PRIMARY KEY);
        INSERT @Words SELECT DISTINCT value COLLATE Latin1_General_100_CI_AI
        FROM STRING_SPLIT(@Phrase, N' ') WHERE value <> N'';

        UPDATE m SET SearchRank = CASE
            WHEN CHARINDEX(@Phrase, s.NameAndTitle COLLATE Latin1_General_100_CI_AI) > 0 THEN 3
            WHEN NOT EXISTS (
                SELECT 1 FROM @Words w WHERE CHARINDEX(w.Word, s.NameAndTitle COLLATE Latin1_General_100_CI_AI) = 0
            ) THEN 2
            WHEN NOT EXISTS (
                SELECT 1 FROM @Words w WHERE CHARINDEX(w.Word, s.SearchText COLLATE Latin1_General_100_CI_AI) = 0
            ) THEN 1 ELSE 0 END
        FROM #Matches m
        JOIN dbo.Articles_vch a ON a.Id = m.Id
        LEFT JOIN dbo.Locations_vch l ON l.Id = a.LocationId
        LEFT JOIN dbo.Categories_vch c ON c.Id = a.CategoryId
        LEFT JOIN dbo.ArticleTranslations_vch tr ON tr.ArticleId = a.Id AND tr.Language = @Language AND tr.PublishedTitle IS NOT NULL
        OUTER APPLY (
            SELECT STRING_AGG(CONVERT(nvarchar(max), CONCAT_WS(N' ', item.Text, item.Caption)), N' ') AS BodyText
            FROM (
                SELECT Text, Caption FROM OPENJSON(a.ContentJson) WITH (Text nvarchar(max) '$.text', Caption nvarchar(500) '$.caption')
                UNION ALL
                SELECT Text, Caption FROM OPENJSON(tr.PublishedContentJson) WITH (Text nvarchar(max) '$.text', Caption nvarchar(500) '$.caption')
            ) item
        ) body
        OUTER APPLY (
            SELECT STRING_AGG(CONVERT(nvarchar(max), CONCAT_WS(N' ', offer.Title, offer.Code, offer.Terms)), N' ') AS OfferText
            FROM OPENJSON(a.ReviewJson, '$.offers')
            WITH (Title nvarchar(200) '$.title', Code nvarchar(80) '$.code', Terms nvarchar(500) '$.terms',
                StartsAt varchar(40) '$.startsAt', EndsAt varchar(40) '$.endsAt') offer
            WHERE @VouchersOnly = 0 OR (TRY_CONVERT(datetimeoffset, offer.EndsAt) > @Now
                AND (offer.StartsAt IS NULL OR TRY_CONVERT(datetimeoffset, offer.StartsAt) <= @Now))
        ) offers
        CROSS APPLY (SELECT CONCAT_WS(N' ', a.Title, tr.PublishedTitle,
            JSON_VALUE(a.ReviewJson, '$.productName')) AS NameAndTitle) labels
        CROSS APPLY (SELECT
            REPLACE(LOWER(labels.NameAndTitle), N'đ', N'd') AS NameAndTitle,
            REPLACE(LOWER(CONCAT_WS(N' ', labels.NameAndTitle, a.Summary, tr.PublishedSummary, c.Name, l.Name,
                body.BodyText, offers.OfferText)), N'đ', N'd') AS SearchText
        ) s;
        DELETE FROM #Matches WHERE SearchRank = 0;
    END

    DECLARE @Total INT = (SELECT COUNT(*) FROM #Matches);
    DECLARE @Offset BIGINT = (CONVERT(BIGINT, @Page) - 1) * @PageSize;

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
            SELECT TOP (@PageSize) Id FROM Ranked
            ORDER BY CASE WHEN IsFeatured = 1 AND FeatureRank <= 3 THEN 0 ELSE 1 END, PublishedAt DESC, LastUpdatedAt DESC, Id DESC
        )
        DELETE m FROM #Matches m
        LEFT JOIN Chosen c ON c.Id = m.Id
        WHERE (@Page = 1 AND c.Id IS NULL) OR (@Page > 1 AND c.Id IS NOT NULL);
        IF @Page > 1 SET @Offset = @Offset - @PageSize;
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
        CASE WHEN @MostViewed = 0 AND @Search IS NOT NULL THEN m.SearchRank END DESC,
        CASE WHEN @PublishedOnly = 1 THEN a.PublishedAt END DESC,
        a.LastUpdatedAt DESC, a.Id DESC
    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    SELECT @Total;
END
