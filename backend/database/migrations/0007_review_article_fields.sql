ALTER TABLE dbo.Articles_vch ADD
    Introduction NVARCHAR(MAX) NULL,
    Pros NVARCHAR(MAX) NULL,
    Cons NVARCHAR(MAX) NULL,
    Verdict NVARCHAR(MAX) NULL,
    GalleryImagesJson NVARCHAR(MAX) NOT NULL CONSTRAINT DF_ReviewFields_Images DEFAULT N'[]',
    VideosJson NVARCHAR(MAX) NOT NULL CONSTRAINT DF_ReviewFields_Videos DEFAULT N'[]',
    AffiliateLinksJson NVARCHAR(MAX) NOT NULL CONSTRAINT DF_ReviewFields_Links DEFAULT N'[]',
    SourcesJson NVARCHAR(MAX) NOT NULL CONSTRAINT DF_ReviewFields_Sources DEFAULT N'[]',
    ExtraSectionsJson NVARCHAR(MAX) NOT NULL CONSTRAINT DF_ReviewFields_Extra DEFAULT N'[]',
    CONSTRAINT CK_ReviewFields_JsonArrays CHECK (
        ISJSON(GalleryImagesJson) = 1 AND LEFT(LTRIM(GalleryImagesJson), 1) = N'[' AND
        ISJSON(VideosJson) = 1 AND LEFT(LTRIM(VideosJson), 1) = N'[' AND
        ISJSON(AffiliateLinksJson) = 1 AND LEFT(LTRIM(AffiliateLinksJson), 1) = N'[' AND
        ISJSON(SourcesJson) = 1 AND LEFT(LTRIM(SourcesJson), 1) = N'[' AND
        ISJSON(ExtraSectionsJson) = 1 AND LEFT(LTRIM(ExtraSectionsJson), 1) = N'['
    );

EXEC(N'
CREATE FUNCTION dbo.ufn_ReviewArticleFields (@ContentJson NVARCHAR(MAX))
RETURNS TABLE
AS RETURN (
    SELECT
        MAX(CASE WHEN Kind = N''introduction'' THEN Body END) AS Introduction,
        MAX(CASE WHEN Kind = N''pros'' THEN Body END) AS Pros,
        MAX(CASE WHEN Kind = N''cons'' THEN Body END) AS Cons,
        MAX(CASE WHEN Kind = N''verdict'' THEN Body END) AS Verdict,
        CONCAT(N''['', STRING_AGG(CASE WHEN Kind = N''image'' THEN Block END, N'','')
            WITHIN GROUP (ORDER BY Position), N'']'') AS GalleryImagesJson,
        CONCAT(N''['', STRING_AGG(CASE WHEN Kind = N''video'' THEN Block END, N'','')
            WITHIN GROUP (ORDER BY Position), N'']'') AS VideosJson,
        CONCAT(N''['', STRING_AGG(CASE WHEN Kind = N''affiliate'' THEN Block END, N'','')
            WITHIN GROUP (ORDER BY Position), N'']'') AS AffiliateLinksJson,
        CONCAT(N''['', STRING_AGG(CASE WHEN Kind IS NULL OR Kind NOT IN
            (N''introduction'', N''pros'', N''cons'', N''verdict'', N''image'', N''video'', N''affiliate'')
            THEN Block END, N'','') WITHIN GROUP (ORDER BY Position), N'']'') AS ExtraSectionsJson
    FROM OPENJSON(@ContentJson) j
    CROSS APPLY OPENJSON(CASE WHEN j.type = 5 THEN j.value ELSE N''{}'' END)
        WITH (Kind NVARCHAR(40) ''$.type'', Body NVARCHAR(MAX) ''$.text'') fields
    CROSS APPLY (VALUES (TRY_CONVERT(INT, j.[key]), j.value)) ordered(Position, Block)
    WHERE j.type = 5 AND Position IS NOT NULL
);
');

DECLARE @Copy NVARCHAR(MAX) = N'
UPDATE a SET Introduction = f.Introduction, Pros = f.Pros, Cons = f.Cons, Verdict = f.Verdict,
    GalleryImagesJson = f.GalleryImagesJson, VideosJson = f.VideosJson,
    AffiliateLinksJson = f.AffiliateLinksJson, SourcesJson = COALESCE(JSON_QUERY(a.ReviewJson, ''$.sources''), N''[]''),
    ExtraSectionsJson = f.ExtraSectionsJson
FROM dbo.Articles_vch a
{join}
CROSS APPLY dbo.ufn_ReviewArticleFields({content}) f
WHERE a.ReviewJson IS NOT NULL;';

IF OBJECT_ID(N'dbo.ReviewArticleBlocks_vch', N'U') IS NOT NULL
BEGIN
    SET @Copy = REPLACE(REPLACE(@Copy, N'{join}', N'LEFT JOIN dbo.ReviewArticleContent old ON old.ArticleId = a.Id'),
        N'{content}', N'COALESCE(old.ContentJson, a.ContentJson)');
    EXEC sys.sp_executesql @Copy;
    DROP TABLE dbo.ReviewArticleBlocks_vch;
END
ELSE
BEGIN
    SET @Copy = REPLACE(REPLACE(@Copy, N'{join}', N''), N'{content}', N'a.ContentJson');
    EXEC sys.sp_executesql @Copy;
END;

EXEC(N'
CREATE OR ALTER VIEW dbo.ReviewArticleContent
AS
SELECT f.Id AS ArticleId, f.SourcesJson, content.ContentJson
FROM dbo.Articles_vch f
CROSS APPLY (
    SELECT CONCAT(N''['', STRING_AGG(block, N'','') WITHIN GROUP (ORDER BY section, position), N'']'') AS ContentJson
    FROM (
        SELECT s.section, 0 AS position,
            CONCAT(N''{"type":"'',
                s.kind, N''","text":"'',
                STRING_ESCAPE(s.body, ''json''), N''"}'') AS block
        FROM (VALUES (1, N''introduction'', f.Introduction), (2, N''pros'', f.Pros),
                     (3, N''cons'', f.Cons), (4, N''verdict'', f.Verdict)) s(section, kind, body)
        WHERE NULLIF(LTRIM(RTRIM(s.body)), N'''') IS NOT NULL
        UNION ALL
        SELECT groups.section, CONVERT(INT, j.[key]),
            CASE WHEN groups.kind IS NULL THEN j.value ELSE JSON_MODIFY(j.value, ''$.type'', groups.kind) END
        FROM (VALUES (5, NULL, f.ExtraSectionsJson), (6, N''image'', f.GalleryImagesJson),
                     (7, N''video'', f.VideosJson), (8, N''affiliate'', f.AffiliateLinksJson)) groups(section, kind, items)
        CROSS APPLY OPENJSON(groups.items) j
        WHERE j.type = 5
    ) parts
) content
WHERE f.ReviewJson IS NOT NULL;
');

EXEC(N'
CREATE TRIGGER dbo.tr_ReviewArticleFields_EditVersion
ON dbo.Articles_vch
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT (UPDATE(Introduction) OR UPDATE(Pros) OR UPDATE(Cons) OR UPDATE(Verdict)
        OR UPDATE(GalleryImagesJson) OR UPDATE(VideosJson) OR UPDATE(AffiliateLinksJson)
        OR UPDATE(SourcesJson) OR UPDATE(ExtraSectionsJson))
        RETURN;

    UPDATE a SET EditVersion = a.EditVersion + 1, LastUpdatedAt = SYSUTCDATETIME()
    FROM dbo.Articles_vch a
    INNER JOIN inserted i ON i.Id = a.Id
    WHERE i.ReviewJson IS NOT NULL;
END;
');