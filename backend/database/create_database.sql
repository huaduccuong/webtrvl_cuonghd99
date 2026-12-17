-- =============================================================
-- create_database.sql  (FILE TỰ SINH, đừng sửa tay)
-- Tạo database TravelSite đầy đủ: bảng, stored procedure, dữ liệu mẫu.
-- Mở trong SSMS và bấm F5. Chạy được trên SQL Server 2019 trở lên.
-- Tài khoản admin được API tạo ở lần chạy đầu (cần băm mật khẩu bằng C#).
-- Sinh lại bằng: python build_create_script.py
-- =============================================================
IF DB_ID(N'TravelSite') IS NULL CREATE DATABASE [TravelSite];
GO
USE [TravelSite];
GO
SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;
IF OBJECT_ID(N'dbo.SchemaVersions', N'U') IS NOT NULL
BEGIN
    IF OBJECT_ID(N'dbo.SchemaVersions_vch', N'U') IS NOT NULL
        THROW 50000, N'Có hai bảng lịch sử migration.', 1;
    EXEC sys.sp_rename N'dbo.SchemaVersions', N'SchemaVersions_vch', N'OBJECT';
END;
IF OBJECT_ID(N'dbo.SchemaVersions_vch', N'U') IS NULL
    CREATE TABLE dbo.SchemaVersions_vch (
        ScriptName NVARCHAR(255) NOT NULL CONSTRAINT PK_SchemaVersions PRIMARY KEY,
        AppliedAt  DATETIME2(3)  NOT NULL CONSTRAINT DF_SchemaVersions_AppliedAt DEFAULT (SYSUTCDATETIME())
    );
GO
-- >>> migrations/0001_create_tables.sql
IF NOT EXISTS (SELECT 1 FROM dbo.SchemaVersions_vch WHERE ScriptName = N'migrations/0001_create_tables.sql')
BEGIN
    BEGIN TRANSACTION;
    EXEC (N'-- =============================================================
-- 0001_create_tables.sql
-- Tạo toàn bộ bảng cho website du lịch (SQL Server 2019 trở lên)
-- Script này chỉ chạy MỘT lần; lịch sử lưu trong dbo.SchemaVersions
-- =============================================================

-- ---------- Người dùng và phân quyền ----------
CREATE TABLE dbo.Users (
    Id           BIGINT IDENTITY(1,1) CONSTRAINT PK_Users PRIMARY KEY,
    Email        NVARCHAR(256)  NOT NULL CONSTRAINT UQ_Users_Email UNIQUE,
    PasswordHash NVARCHAR(500)  NOT NULL,
    DisplayName  NVARCHAR(100)  NOT NULL,
    AvatarUrl    NVARCHAR(1000) NULL,
    IsActive     BIT            NOT NULL CONSTRAINT DF_Users_IsActive DEFAULT (1),
    CreatedAt    DATETIME2(3)   NOT NULL CONSTRAINT DF_Users_CreatedAt DEFAULT (SYSUTCDATETIME()),
    LastLoginAt  DATETIME2(3)   NULL
);

CREATE TABLE dbo.RefreshTokens (
    Id             BIGINT IDENTITY(1,1) CONSTRAINT PK_RefreshTokens PRIMARY KEY,
    UserId         BIGINT       NOT NULL CONSTRAINT FK_RefreshTokens_Users REFERENCES dbo.Users(Id),
    TokenHash      CHAR(64)     NOT NULL CONSTRAINT UQ_RefreshTokens_Hash UNIQUE,   -- SHA-256 dạng hex
    ExpiresAt      DATETIME2(3) NOT NULL,
    CreatedAt      DATETIME2(3) NOT NULL CONSTRAINT DF_RefreshTokens_CreatedAt DEFAULT (SYSUTCDATETIME()),
    RevokedAt      DATETIME2(3) NULL,
    ReplacedByHash CHAR(64)     NULL
);
CREATE INDEX IX_RefreshTokens_User ON dbo.RefreshTokens (UserId) INCLUDE (RevokedAt);

CREATE TABLE dbo.Roles (
    Id   INT IDENTITY(1,1) CONSTRAINT PK_Roles PRIMARY KEY,
    Code VARCHAR(50)   NOT NULL CONSTRAINT UQ_Roles_Code UNIQUE,      -- user, moderator, editor, admin
    Name NVARCHAR(100) NOT NULL
);

CREATE TABLE dbo.Permissions (
    Id   INT IDENTITY(1,1) CONSTRAINT PK_Permissions PRIMARY KEY,
    Code VARCHAR(100)  NOT NULL CONSTRAINT UQ_Permissions_Code UNIQUE, -- article.publish ...
    Name NVARCHAR(200) NOT NULL
);

CREATE TABLE dbo.RolePermissions (
    RoleId       INT NOT NULL CONSTRAINT FK_RolePermissions_Roles REFERENCES dbo.Roles(Id),
    PermissionId INT NOT NULL CONSTRAINT FK_RolePermissions_Permissions REFERENCES dbo.Permissions(Id),
    CONSTRAINT PK_RolePermissions PRIMARY KEY (RoleId, PermissionId)
);

CREATE TABLE dbo.UserRoles (
    UserId BIGINT NOT NULL CONSTRAINT FK_UserRoles_Users REFERENCES dbo.Users(Id),
    RoleId INT    NOT NULL CONSTRAINT FK_UserRoles_Roles REFERENCES dbo.Roles(Id),
    CONSTRAINT PK_UserRoles PRIMARY KEY (UserId, RoleId)
);

-- ---------- Khu vực ----------
CREATE TABLE dbo.Locations (
    Id        INT IDENTITY(1,1) CONSTRAINT PK_Locations PRIMARY KEY,
    ParentId  INT           NULL CONSTRAINT FK_Locations_Parent REFERENCES dbo.Locations(Id),
    Name      NVARCHAR(200) NOT NULL,
    Slug      VARCHAR(200)  NOT NULL CONSTRAINT UQ_Locations_Slug UNIQUE,
    Type      TINYINT       NOT NULL,              -- 1 vùng, 2 điểm đến
    Latitude  DECIMAL(9,6)  NULL,
    Longitude DECIMAL(9,6)  NULL,
    SortOrder INT           NOT NULL CONSTRAINT DF_Locations_SortOrder DEFAULT (0)
);

-- ---------- Media ----------
CREATE TABLE dbo.Media (
    Id            BIGINT IDENTITY(1,1) CONSTRAINT PK_Media PRIMARY KEY,
    Type          TINYINT        NOT NULL,         -- 1 ảnh, 2 video
    Url           NVARCHAR(1000) NULL,
    StorageKey    NVARCHAR(500)  NULL,
    Width         INT            NULL,
    Height        INT            NULL,
    AltText       NVARCHAR(300)  NULL,
    VideoProvider VARCHAR(30)    NULL,             -- youtube, stream...
    ExternalId    NVARCHAR(200)  NULL,
    Status        TINYINT        NOT NULL CONSTRAINT DF_Media_Status DEFAULT (1), -- 0 đang tải, 1 sẵn sàng
    UploadedBy    BIGINT         NOT NULL CONSTRAINT FK_Media_Users REFERENCES dbo.Users(Id),
    CreatedAt     DATETIME2(3)   NOT NULL CONSTRAINT DF_Media_CreatedAt DEFAULT (SYSUTCDATETIME())
);

-- ---------- Bài viết ----------
CREATE TABLE dbo.Categories (
    Id   INT IDENTITY(1,1) CONSTRAINT PK_Categories PRIMARY KEY,
    Name NVARCHAR(100) NOT NULL,
    Slug VARCHAR(100)  NOT NULL CONSTRAINT UQ_Categories_Slug UNIQUE
);

CREATE TABLE dbo.Tags (
    Id   INT IDENTITY(1,1) CONSTRAINT PK_Tags PRIMARY KEY,
    Name NVARCHAR(100) NOT NULL,
    Slug VARCHAR(100)  NOT NULL CONSTRAINT UQ_Tags_Slug UNIQUE
);

CREATE TABLE dbo.Articles (
    Id             BIGINT IDENTITY(1,1) CONSTRAINT PK_Articles PRIMARY KEY,
    Slug           VARCHAR(200)   NOT NULL CONSTRAINT UQ_Articles_Slug UNIQUE,
    Title          NVARCHAR(300)  NOT NULL,
    TitleUnaccent  VARCHAR(300)   NOT NULL,          -- tiêu đề không dấu, chữ thường, để tìm kiếm
    Summary        NVARCHAR(1000) NULL,
    ContentJson    NVARCHAR(MAX)  NOT NULL CONSTRAINT CK_Articles_ContentJson CHECK (ISJSON(ContentJson) = 1),
    CoverImageUrl  NVARCHAR(1000) NULL,
    CategoryId     INT            NULL CONSTRAINT FK_Articles_Categories REFERENCES dbo.Categories(Id),
    LocationId     INT            NOT NULL CONSTRAINT FK_Articles_Locations REFERENCES dbo.Locations(Id),
    GeoPoint       GEOGRAPHY      NULL,              -- toạ độ địa điểm chính của bài
    AuthorId       BIGINT         NOT NULL CONSTRAINT FK_Articles_Users REFERENCES dbo.Users(Id),
    Status         TINYINT        NOT NULL CONSTRAINT DF_Articles_Status DEFAULT (0), -- 0 nháp, 1 xuất bản, 2 lưu trữ
    Version        INT            NOT NULL CONSTRAINT DF_Articles_Version DEFAULT (1),
    PublishedAt    DATETIME2(3)   NULL,
    LastUpdatedAt  DATETIME2(3)   NOT NULL CONSTRAINT DF_Articles_LastUpdatedAt DEFAULT (SYSUTCDATETIME()),
    LastReviewedAt DATETIME2(3)   NULL,
    RatingAvg      DECIMAL(3,2)   NOT NULL CONSTRAINT DF_Articles_RatingAvg DEFAULT (0),
    RatingCount    INT            NOT NULL CONSTRAINT DF_Articles_RatingCount DEFAULT (0),
    CommentCount   INT            NOT NULL CONSTRAINT DF_Articles_CommentCount DEFAULT (0),
    ViewCount      BIGINT         NOT NULL CONSTRAINT DF_Articles_ViewCount DEFAULT (0),
    RowVer         ROWVERSION                         -- chống hai người sửa đè nhau
);
CREATE INDEX IX_Articles_List ON dbo.Articles (Status, LocationId, PublishedAt DESC);

CREATE TABLE dbo.ArticleTags (
    ArticleId BIGINT NOT NULL CONSTRAINT FK_ArticleTags_Articles REFERENCES dbo.Articles(Id),
    TagId     INT    NOT NULL CONSTRAINT FK_ArticleTags_Tags REFERENCES dbo.Tags(Id),
    CONSTRAINT PK_ArticleTags PRIMARY KEY (ArticleId, TagId)
);

CREATE TABLE dbo.ArticleRevisions (
    Id           BIGINT IDENTITY(1,1) CONSTRAINT PK_ArticleRevisions PRIMARY KEY,
    ArticleId    BIGINT        NOT NULL CONSTRAINT FK_ArticleRevisions_Articles REFERENCES dbo.Articles(Id),
    Version      INT           NOT NULL,
    Title        NVARCHAR(300) NOT NULL,
    ContentJson  NVARCHAR(MAX) NOT NULL,
    EditorId     BIGINT        NOT NULL CONSTRAINT FK_ArticleRevisions_Users REFERENCES dbo.Users(Id),
    ChangeNote   NVARCHAR(500) NULL,
    IsPublicNote BIT           NOT NULL CONSTRAINT DF_ArticleRevisions_IsPublicNote DEFAULT (0),
    CreatedAt    DATETIME2(3)  NOT NULL CONSTRAINT DF_ArticleRevisions_CreatedAt DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT UQ_ArticleRevisions_Version UNIQUE (ArticleId, Version)
);

CREATE TABLE dbo.ArticleMedia (
    ArticleId BIGINT        NOT NULL CONSTRAINT FK_ArticleMedia_Articles REFERENCES dbo.Articles(Id),
    MediaId   BIGINT        NOT NULL CONSTRAINT FK_ArticleMedia_Media REFERENCES dbo.Media(Id),
    Position  INT           NOT NULL CONSTRAINT DF_ArticleMedia_Position DEFAULT (0),
    Caption   NVARCHAR(500) NULL,
    CONSTRAINT PK_ArticleMedia PRIMARY KEY (ArticleId, MediaId)
);

-- ---------- Địa điểm, dịch vụ ----------
CREATE TABLE dbo.Places (
    Id         BIGINT IDENTITY(1,1) CONSTRAINT PK_Places PRIMARY KEY,
    Type       TINYINT        NOT NULL,          -- 1 khách sạn, 2 nhà hàng, 3 tour, 4 thuê xe, 5 điểm tham quan
    Name       NVARCHAR(300)  NOT NULL,
    Slug       VARCHAR(200)   NOT NULL CONSTRAINT UQ_Places_Slug UNIQUE,
    Address    NVARCHAR(500)  NULL,
    LocationId INT            NOT NULL CONSTRAINT FK_Places_Locations REFERENCES dbo.Locations(Id),
    GeoPoint   GEOGRAPHY      NOT NULL,
    StarRating TINYINT        NULL,              -- hạng sao khách sạn
    PriceFrom  DECIMAL(12,0)  NULL,              -- VND
    PriceTo    DECIMAL(12,0)  NULL,
    BookingUrl NVARCHAR(1000) NULL,
    Phone      VARCHAR(30)    NULL,
    ExtraJson  NVARCHAR(MAX)  NULL,              -- tiện ích, giờ mở cửa... khác nhau theo loại
    IsActive   BIT            NOT NULL CONSTRAINT DF_Places_IsActive DEFAULT (1),
    UpdatedAt  DATETIME2(3)   NOT NULL CONSTRAINT DF_Places_UpdatedAt DEFAULT (SYSUTCDATETIME())
);
CREATE INDEX IX_Places_TypeLocation ON dbo.Places (Type, LocationId);
CREATE SPATIAL INDEX IX_Places_Geo ON dbo.Places (GeoPoint);

CREATE TABLE dbo.ArticlePlaces (
    ArticleId  BIGINT        NOT NULL CONSTRAINT FK_ArticlePlaces_Articles REFERENCES dbo.Articles(Id),
    PlaceId    BIGINT        NOT NULL CONSTRAINT FK_ArticlePlaces_Places REFERENCES dbo.Places(Id),
    Relation   TINYINT       NOT NULL,           -- 1 gần đây, 2 gợi ý của biên tập
    DistanceKm DECIMAL(6,1)  NULL,
    Note       NVARCHAR(500) NULL,
    Position   INT           NOT NULL CONSTRAINT DF_ArticlePlaces_Position DEFAULT (0),
    CONSTRAINT PK_ArticlePlaces PRIMARY KEY (ArticleId, PlaceId)
);

-- ---------- Tương tác ----------
CREATE TABLE dbo.Ratings (
    ArticleId BIGINT       NOT NULL CONSTRAINT FK_Ratings_Articles REFERENCES dbo.Articles(Id),
    UserId    BIGINT       NOT NULL CONSTRAINT FK_Ratings_Users REFERENCES dbo.Users(Id),
    Score     TINYINT      NOT NULL CONSTRAINT CK_Ratings_Score CHECK (Score BETWEEN 1 AND 5),
    CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_Ratings_CreatedAt DEFAULT (SYSUTCDATETIME()),
    UpdatedAt DATETIME2(3) NULL,
    CONSTRAINT PK_Ratings PRIMARY KEY (ArticleId, UserId)      -- chấm lại = sửa điểm cũ
);

CREATE TABLE dbo.Comments (
    Id         BIGINT IDENTITY(1,1) CONSTRAINT PK_Comments PRIMARY KEY,
    ArticleId  BIGINT         NOT NULL CONSTRAINT FK_Comments_Articles REFERENCES dbo.Articles(Id),
    UserId     BIGINT         NOT NULL CONSTRAINT FK_Comments_Users REFERENCES dbo.Users(Id),
    ParentId   BIGINT         NULL CONSTRAINT FK_Comments_Parent REFERENCES dbo.Comments(Id), -- NULL = bình luận gốc
    Content    NVARCHAR(4000) NOT NULL,
    Status     TINYINT        NOT NULL CONSTRAINT DF_Comments_Status DEFAULT (1), -- 1 hiện, 2 ẩn, 3 đã xoá
    LikeCount  INT            NOT NULL CONSTRAINT DF_Comments_LikeCount DEFAULT (0),
    ReplyCount INT            NOT NULL CONSTRAINT DF_Comments_ReplyCount DEFAULT (0),
    CreatedAt  DATETIME2(3)   NOT NULL CONSTRAINT DF_Comments_CreatedAt DEFAULT (SYSUTCDATETIME()),
    EditedAt   DATETIME2(3)   NULL
);
CREATE INDEX IX_Comments_Article ON dbo.Comments (ArticleId, ParentId, Id DESC);

CREATE TABLE dbo.CommentReactions (
    CommentId BIGINT       NOT NULL CONSTRAINT FK_CommentReactions_Comments REFERENCES dbo.Comments(Id),
    UserId    BIGINT       NOT NULL CONSTRAINT FK_CommentReactions_Users REFERENCES dbo.Users(Id),
    Type      TINYINT      NOT NULL CONSTRAINT DF_CommentReactions_Type DEFAULT (1), -- 1 thích
    CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_CommentReactions_CreatedAt DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_CommentReactions PRIMARY KEY (CommentId, UserId)
);

CREATE TABLE dbo.Bookmarks (
    UserId    BIGINT       NOT NULL CONSTRAINT FK_Bookmarks_Users REFERENCES dbo.Users(Id),
    ArticleId BIGINT       NOT NULL CONSTRAINT FK_Bookmarks_Articles REFERENCES dbo.Articles(Id),
    CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_Bookmarks_CreatedAt DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_Bookmarks PRIMARY KEY (UserId, ArticleId)
);
CREATE INDEX IX_Bookmarks_Article ON dbo.Bookmarks (ArticleId);

CREATE TABLE dbo.Reports (
    Id         BIGINT IDENTITY(1,1) CONSTRAINT PK_Reports PRIMARY KEY,
    TargetType TINYINT       NOT NULL,           -- 1 bình luận, 2 bài viết
    TargetId   BIGINT        NOT NULL,
    ReporterId BIGINT        NOT NULL CONSTRAINT FK_Reports_Users REFERENCES dbo.Users(Id),
    Reason     NVARCHAR(500) NOT NULL,
    Status     TINYINT       NOT NULL CONSTRAINT DF_Reports_Status DEFAULT (0), -- 0 chờ xử lý, 1 đã xử lý
    CreatedAt  DATETIME2(3)  NOT NULL CONSTRAINT DF_Reports_CreatedAt DEFAULT (SYSUTCDATETIME())
);

CREATE TABLE dbo.Notifications (
    Id          BIGINT IDENTITY(1,1) CONSTRAINT PK_Notifications PRIMARY KEY,
    UserId      BIGINT        NOT NULL CONSTRAINT FK_Notifications_Users REFERENCES dbo.Users(Id),
    Type        TINYINT       NOT NULL,          -- 1 có người trả lời, 2 bài đã lưu được cập nhật
    PayloadJson NVARCHAR(MAX) NULL,
    ReadAt      DATETIME2(3)  NULL,
    CreatedAt   DATETIME2(3)  NOT NULL CONSTRAINT DF_Notifications_CreatedAt DEFAULT (SYSUTCDATETIME())
);
CREATE INDEX IX_Notifications_User ON dbo.Notifications (UserId, ReadAt, CreatedAt DESC);');
    INSERT dbo.SchemaVersions_vch (ScriptName) VALUES (N'migrations/0001_create_tables.sql');
    COMMIT TRANSACTION;
END
GO
-- >>> migrations/0002_editorial.sql
IF NOT EXISTS (SELECT 1 FROM dbo.SchemaVersions_vch WHERE ScriptName = N'migrations/0002_editorial.sql')
BEGIN
    BEGIN TRANSACTION;
    EXEC (N'ALTER TABLE dbo.Categories ADD
    Description NVARCHAR(300) NULL,
    SortOrder INT NOT NULL CONSTRAINT DF_Categories_SortOrder DEFAULT (100),
    IsActive BIT NOT NULL CONSTRAINT DF_Categories_IsActive DEFAULT (1);

ALTER TABLE dbo.Articles ADD
    IsFeatured BIT NOT NULL CONSTRAINT DF_Articles_IsFeatured DEFAULT (0),
    EditVersion BIGINT NOT NULL CONSTRAINT DF_Articles_EditVersion DEFAULT (1);

CREATE INDEX IX_Articles_Editorial ON dbo.Articles (Status, IsFeatured DESC, PublishedAt DESC, Id DESC);
CREATE INDEX IX_Articles_Category ON dbo.Articles (CategoryId, Status, PublishedAt DESC, Id DESC);');
    INSERT dbo.SchemaVersions_vch (ScriptName) VALUES (N'migrations/0002_editorial.sql');
    COMMIT TRANSACTION;
END
GO
-- >>> migrations/0003_article_translations.sql
IF NOT EXISTS (SELECT 1 FROM dbo.SchemaVersions_vch WHERE ScriptName = N'migrations/0003_article_translations.sql')
BEGIN
    BEGIN TRANSACTION;
    EXEC (N'CREATE TABLE dbo.ArticleTranslations (
    ArticleId BIGINT NOT NULL CONSTRAINT FK_ArticleTranslations_Article REFERENCES dbo.Articles(Id),
    Language VARCHAR(12) NOT NULL,
    DraftTitle NVARCHAR(300) NOT NULL,
    DraftSummary NVARCHAR(1000) NULL,
    DraftContentJson NVARCHAR(MAX) NOT NULL,
    DraftSourceVersion INT NOT NULL,
    PublishedTitle NVARCHAR(300) NULL,
    PublishedSummary NVARCHAR(1000) NULL,
    PublishedContentJson NVARCHAR(MAX) NULL,
    PublishedSourceVersion INT NULL,
    UpdatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_ArticleTranslations_UpdatedAt DEFAULT (SYSUTCDATETIME()),
    EditorId BIGINT NOT NULL CONSTRAINT FK_ArticleTranslations_Editor REFERENCES dbo.Users(Id),
    RowVer ROWVERSION NOT NULL,
    CONSTRAINT PK_ArticleTranslations PRIMARY KEY (ArticleId, Language),
    CONSTRAINT CK_ArticleTranslations_Draft CHECK (ISJSON(DraftContentJson) = 1),
    CONSTRAINT CK_ArticleTranslations_Published CHECK (
        (PublishedTitle IS NULL AND PublishedContentJson IS NULL AND PublishedSourceVersion IS NULL)
        OR (PublishedTitle IS NOT NULL AND PublishedContentJson IS NOT NULL
            AND ISJSON(PublishedContentJson) = 1 AND PublishedSourceVersion IS NOT NULL)
    )
);');
    INSERT dbo.SchemaVersions_vch (ScriptName) VALUES (N'migrations/0003_article_translations.sql');
    COMMIT TRANSACTION;
END
GO
-- >>> migrations/0004_product_reviews.sql
IF NOT EXISTS (SELECT 1 FROM dbo.SchemaVersions_vch WHERE ScriptName = N'migrations/0004_product_reviews.sql')
BEGIN
    BEGIN TRANSACTION;
    EXEC (N'DROP INDEX IX_Articles_List ON dbo.Articles;
ALTER TABLE dbo.Articles DROP CONSTRAINT FK_Articles_Locations;
ALTER TABLE dbo.Articles ALTER COLUMN LocationId INT NULL;
ALTER TABLE dbo.Articles WITH CHECK ADD CONSTRAINT FK_Articles_Locations
    FOREIGN KEY (LocationId) REFERENCES dbo.Locations(Id);
CREATE INDEX IX_Articles_List ON dbo.Articles (Status, LocationId, PublishedAt DESC);

ALTER TABLE dbo.Articles ADD ReviewJson NVARCHAR(MAX) NULL
    CONSTRAINT CK_Articles_ReviewJson CHECK (ISJSON(ReviewJson) = 1);
ALTER TABLE dbo.ArticleRevisions ADD ReviewJson NVARCHAR(MAX) NULL;
ALTER TABLE dbo.Categories ADD IsReviewCategory BIT NOT NULL
    CONSTRAINT DF_Categories_IsReviewCategory DEFAULT (0);');
    INSERT dbo.SchemaVersions_vch (ScriptName) VALUES (N'migrations/0004_product_reviews.sql');
    COMMIT TRANSACTION;
END
GO
-- >>> migrations/0005_suffix_tables_vch.sql
IF NOT EXISTS (SELECT 1 FROM dbo.SchemaVersions_vch WHERE ScriptName = N'migrations/0005_suffix_tables_vch.sql')
BEGIN
    BEGIN TRANSACTION;
    EXEC (N'-- Giữ nguyên dữ liệu, khóa ngoại và chỉ mục khi đổi tên bảng.
DECLARE @Tables TABLE (Name sysname PRIMARY KEY);
INSERT @Tables (Name) VALUES
    (N''Users''),
    (N''RefreshTokens''),
    (N''Roles''),
    (N''Permissions''),
    (N''RolePermissions''),
    (N''UserRoles''),
    (N''Locations''),
    (N''Media''),
    (N''Categories''),
    (N''Tags''),
    (N''Articles''),
    (N''ArticleTags''),
    (N''ArticleRevisions''),
    (N''ArticleMedia''),
    (N''Places''),
    (N''ArticlePlaces''),
    (N''Ratings''),
    (N''Comments''),
    (N''CommentReactions''),
    (N''Bookmarks''),
    (N''Reports''),
    (N''Notifications''),
    (N''ArticleTranslations'');

DECLARE @Name sysname, @OldName nvarchar(517), @NewName sysname;
DECLARE tables_to_rename CURSOR LOCAL FAST_FORWARD FOR SELECT Name FROM @Tables;
OPEN tables_to_rename;
FETCH NEXT FROM tables_to_rename INTO @Name;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @OldName = N''dbo.'' + QUOTENAME(@Name);
    SET @NewName = @Name + N''_vch'';

    IF OBJECT_ID(@OldName, N''U'') IS NULL OR OBJECT_ID(N''dbo.'' + QUOTENAME(@NewName)) IS NOT NULL
        THROW 50000, N''Trạng thái bảng không khớp trước migration đổi tên.'', 1;

    EXEC sys.sp_rename @objname = @OldName, @newname = @NewName, @objtype = N''OBJECT'';
    FETCH NEXT FROM tables_to_rename INTO @Name;
END;
CLOSE tables_to_rename;
DEALLOCATE tables_to_rename;');
    INSERT dbo.SchemaVersions_vch (ScriptName) VALUES (N'migrations/0005_suffix_tables_vch.sql');
    COMMIT TRANSACTION;
END
GO
-- >>> migrations/0007_review_article_fields.sql
IF NOT EXISTS (SELECT 1 FROM dbo.SchemaVersions_vch WHERE ScriptName = N'migrations/0007_review_article_fields.sql')
BEGIN
    BEGIN TRANSACTION;
    EXEC (N'ALTER TABLE dbo.Articles_vch ADD
    Introduction NVARCHAR(MAX) NULL,
    Pros NVARCHAR(MAX) NULL,
    Cons NVARCHAR(MAX) NULL,
    Verdict NVARCHAR(MAX) NULL,
    GalleryImagesJson NVARCHAR(MAX) NOT NULL CONSTRAINT DF_ReviewFields_Images DEFAULT N''[]'',
    VideosJson NVARCHAR(MAX) NOT NULL CONSTRAINT DF_ReviewFields_Videos DEFAULT N''[]'',
    AffiliateLinksJson NVARCHAR(MAX) NOT NULL CONSTRAINT DF_ReviewFields_Links DEFAULT N''[]'',
    SourcesJson NVARCHAR(MAX) NOT NULL CONSTRAINT DF_ReviewFields_Sources DEFAULT N''[]'',
    ExtraSectionsJson NVARCHAR(MAX) NOT NULL CONSTRAINT DF_ReviewFields_Extra DEFAULT N''[]'',
    CONSTRAINT CK_ReviewFields_JsonArrays CHECK (
        ISJSON(GalleryImagesJson) = 1 AND LEFT(LTRIM(GalleryImagesJson), 1) = N''['' AND
        ISJSON(VideosJson) = 1 AND LEFT(LTRIM(VideosJson), 1) = N''['' AND
        ISJSON(AffiliateLinksJson) = 1 AND LEFT(LTRIM(AffiliateLinksJson), 1) = N''['' AND
        ISJSON(SourcesJson) = 1 AND LEFT(LTRIM(SourcesJson), 1) = N''['' AND
        ISJSON(ExtraSectionsJson) = 1 AND LEFT(LTRIM(ExtraSectionsJson), 1) = N''[''
    );

EXEC(N''
CREATE FUNCTION dbo.ufn_ReviewArticleFields (@ContentJson NVARCHAR(MAX))
RETURNS TABLE
AS RETURN (
    SELECT
        MAX(CASE WHEN Kind = N''''introduction'''' THEN Body END) AS Introduction,
        MAX(CASE WHEN Kind = N''''pros'''' THEN Body END) AS Pros,
        MAX(CASE WHEN Kind = N''''cons'''' THEN Body END) AS Cons,
        MAX(CASE WHEN Kind = N''''verdict'''' THEN Body END) AS Verdict,
        CONCAT(N''''['''', STRING_AGG(CASE WHEN Kind = N''''image'''' THEN Block END, N'''','''')
            WITHIN GROUP (ORDER BY Position), N'''']'''') AS GalleryImagesJson,
        CONCAT(N''''['''', STRING_AGG(CASE WHEN Kind = N''''video'''' THEN Block END, N'''','''')
            WITHIN GROUP (ORDER BY Position), N'''']'''') AS VideosJson,
        CONCAT(N''''['''', STRING_AGG(CASE WHEN Kind = N''''affiliate'''' THEN Block END, N'''','''')
            WITHIN GROUP (ORDER BY Position), N'''']'''') AS AffiliateLinksJson,
        CONCAT(N''''['''', STRING_AGG(CASE WHEN Kind IS NULL OR Kind NOT IN
            (N''''introduction'''', N''''pros'''', N''''cons'''', N''''verdict'''', N''''image'''', N''''video'''', N''''affiliate'''')
            THEN Block END, N'''','''') WITHIN GROUP (ORDER BY Position), N'''']'''') AS ExtraSectionsJson
    FROM OPENJSON(@ContentJson) j
    CROSS APPLY OPENJSON(CASE WHEN j.type = 5 THEN j.value ELSE N''''{}'''' END)
        WITH (Kind NVARCHAR(40) ''''$.type'''', Body NVARCHAR(MAX) ''''$.text'''') fields
    CROSS APPLY (VALUES (TRY_CONVERT(INT, j.[key]), j.value)) ordered(Position, Block)
    WHERE j.type = 5 AND Position IS NOT NULL
);
'');

DECLARE @Copy NVARCHAR(MAX) = N''
UPDATE a SET Introduction = f.Introduction, Pros = f.Pros, Cons = f.Cons, Verdict = f.Verdict,
    GalleryImagesJson = f.GalleryImagesJson, VideosJson = f.VideosJson,
    AffiliateLinksJson = f.AffiliateLinksJson, SourcesJson = COALESCE(JSON_QUERY(a.ReviewJson, ''''$.sources''''), N''''[]''''),
    ExtraSectionsJson = f.ExtraSectionsJson
FROM dbo.Articles_vch a
{join}
CROSS APPLY dbo.ufn_ReviewArticleFields({content}) f
WHERE a.ReviewJson IS NOT NULL;'';

IF OBJECT_ID(N''dbo.ReviewArticleBlocks_vch'', N''U'') IS NOT NULL
BEGIN
    SET @Copy = REPLACE(REPLACE(@Copy, N''{join}'', N''LEFT JOIN dbo.ReviewArticleContent old ON old.ArticleId = a.Id''),
        N''{content}'', N''COALESCE(old.ContentJson, a.ContentJson)'');
    EXEC sys.sp_executesql @Copy;
    DROP TABLE dbo.ReviewArticleBlocks_vch;
END
ELSE
BEGIN
    SET @Copy = REPLACE(REPLACE(@Copy, N''{join}'', N''''), N''{content}'', N''a.ContentJson'');
    EXEC sys.sp_executesql @Copy;
END;

EXEC(N''
CREATE OR ALTER VIEW dbo.ReviewArticleContent
AS
SELECT f.Id AS ArticleId, f.SourcesJson, content.ContentJson
FROM dbo.Articles_vch f
CROSS APPLY (
    SELECT CONCAT(N''''['''', STRING_AGG(block, N'''','''') WITHIN GROUP (ORDER BY section, position), N'''']'''') AS ContentJson
    FROM (
        SELECT s.section, 0 AS position,
            CONCAT(N''''{"type":"'''',
                s.kind, N''''","text":"'''',
                STRING_ESCAPE(s.body, ''''json''''), N''''"}'''') AS block
        FROM (VALUES (1, N''''introduction'''', f.Introduction), (2, N''''pros'''', f.Pros),
                     (3, N''''cons'''', f.Cons), (4, N''''verdict'''', f.Verdict)) s(section, kind, body)
        WHERE NULLIF(LTRIM(RTRIM(s.body)), N'''''''') IS NOT NULL
        UNION ALL
        SELECT groups.section, CONVERT(INT, j.[key]),
            CASE WHEN groups.kind IS NULL THEN j.value ELSE JSON_MODIFY(j.value, ''''$.type'''', groups.kind) END
        FROM (VALUES (5, NULL, f.ExtraSectionsJson), (6, N''''image'''', f.GalleryImagesJson),
                     (7, N''''video'''', f.VideosJson), (8, N''''affiliate'''', f.AffiliateLinksJson)) groups(section, kind, items)
        CROSS APPLY OPENJSON(groups.items) j
        WHERE j.type = 5
    ) parts
) content
WHERE f.ReviewJson IS NOT NULL;
'');

EXEC(N''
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
'');');
    INSERT dbo.SchemaVersions_vch (ScriptName) VALUES (N'migrations/0007_review_article_fields.sql');
    COMMIT TRANSACTION;
END
GO
-- >>> migrations/0008_home_layout.sql
IF NOT EXISTS (SELECT 1 FROM dbo.SchemaVersions_vch WHERE ScriptName = N'migrations/0008_home_layout.sql')
BEGIN
    BEGIN TRANSACTION;
    EXEC (N'CREATE TABLE dbo.HomeLayouts_vch (
    Id TINYINT NOT NULL CONSTRAINT PK_HomeLayouts_vch PRIMARY KEY,
    SectionsJson NVARCHAR(MAX) NOT NULL,
    Revision INT NOT NULL CONSTRAINT DF_HomeLayouts_Revision DEFAULT (1),
    CONSTRAINT CK_HomeLayouts_Singleton CHECK (Id = 1),
    CONSTRAINT CK_HomeLayouts_Sections CHECK (ISJSON(SectionsJson) = 1 AND LEFT(LTRIM(SectionsJson), 1) = N''['')
);

INSERT dbo.HomeLayouts_vch (Id, SectionsJson)
VALUES (1, N''[{"kind":"hero","enabled":true},{"kind":"categories","enabled":true},{"kind":"featured","enabled":true,"limit":6}]'');');
    INSERT dbo.SchemaVersions_vch (ScriptName) VALUES (N'migrations/0008_home_layout.sql');
    COMMIT TRANSACTION;
END
GO
-- >>> migrations/0009_tiktok_collection.sql
IF NOT EXISTS (SELECT 1 FROM dbo.SchemaVersions_vch WHERE ScriptName = N'migrations/0009_tiktok_collection.sql')
BEGIN
    BEGIN TRANSACTION;
    EXEC (N'CREATE TABLE dbo.TikTokCollection_vch (
    CategoryId INT NOT NULL,
    ProductKey NVARCHAR(250) NOT NULL,
    ProductJson NVARCHAR(MAX) NOT NULL CHECK (ISJSON(ProductJson) = 1),
    SavedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT PK_TikTokCollection PRIMARY KEY (CategoryId, ProductKey),
    CONSTRAINT FK_TikTokCollection_Category FOREIGN KEY (CategoryId) REFERENCES dbo.Categories_vch(Id)
);');
    EXEC (N'CREATE OR ALTER PROCEDURE dbo.TikTokCollection_List @CategoryId INT
AS
SELECT ProductJson FROM dbo.TikTokCollection_vch WHERE CategoryId = @CategoryId ORDER BY SavedAt DESC;');
    EXEC (N'CREATE OR ALTER PROCEDURE dbo.TikTokCollection_Save @CategoryId INT, @ProductKey NVARCHAR(250), @ProductJson NVARCHAR(MAX)
AS
BEGIN
    SET XACT_ABORT ON;
    BEGIN TRAN;
    UPDATE dbo.TikTokCollection_vch WITH (UPDLOCK, SERIALIZABLE)
        SET ProductJson = @ProductJson
        WHERE CategoryId = @CategoryId AND ProductKey = @ProductKey;
    IF @@ROWCOUNT = 0
        INSERT dbo.TikTokCollection_vch (CategoryId, ProductKey, ProductJson) VALUES (@CategoryId, @ProductKey, @ProductJson);
    COMMIT;
END;');
    EXEC (N'CREATE OR ALTER PROCEDURE dbo.TikTokCollection_Remove @CategoryId INT, @ProductKey NVARCHAR(250)
AS
DELETE dbo.TikTokCollection_vch WHERE CategoryId = @CategoryId AND ProductKey = @ProductKey;');
    INSERT dbo.SchemaVersions_vch (ScriptName) VALUES (N'migrations/0009_tiktok_collection.sql');
    COMMIT TRANSACTION;
END
GO
-- >>> migrations/0010_tiktok_creator_oauth.sql
IF NOT EXISTS (SELECT 1 FROM dbo.SchemaVersions_vch WHERE ScriptName = N'migrations/0010_tiktok_creator_oauth.sql')
BEGIN
    BEGIN TRANSACTION;
    EXEC (N'CREATE TABLE dbo.TikTokCreatorOAuth_vch (
    AppKey NVARCHAR(128) NOT NULL PRIMARY KEY,
    StateHash CHAR(64) NOT NULL,
    ExpiresAt DATETIME2 NOT NULL
);

CREATE TABLE dbo.TikTokCreatorTokens_vch (
    AppKey NVARCHAR(128) NOT NULL PRIMARY KEY,
    ProtectedTokens NVARCHAR(MAX) NOT NULL
);');
    EXEC (N'CREATE OR ALTER PROCEDURE dbo.TikTokCreatorOAuth_Start @AppKey NVARCHAR(128), @StateHash CHAR(64)
AS
BEGIN
    SET XACT_ABORT ON;
    BEGIN TRAN;
    UPDATE dbo.TikTokCreatorOAuth_vch WITH (UPDLOCK, SERIALIZABLE)
        SET StateHash = @StateHash, ExpiresAt = DATEADD(MINUTE, 15, SYSUTCDATETIME())
        WHERE AppKey = @AppKey;
    IF @@ROWCOUNT = 0
        INSERT dbo.TikTokCreatorOAuth_vch (AppKey, StateHash, ExpiresAt)
        VALUES (@AppKey, @StateHash, DATEADD(MINUTE, 15, SYSUTCDATETIME()));
    COMMIT;
END;');
    EXEC (N'CREATE OR ALTER PROCEDURE dbo.TikTokCreatorOAuth_Consume @AppKey NVARCHAR(128), @StateHash CHAR(64)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE dbo.TikTokCreatorOAuth_vch
        WHERE AppKey = @AppKey AND StateHash = @StateHash AND ExpiresAt > SYSUTCDATETIME();
    SELECT @@ROWCOUNT;
END;');
    EXEC (N'CREATE OR ALTER PROCEDURE dbo.TikTokCreatorTokens_Read @AppKey NVARCHAR(128), @ForUpdate BIT = 0
AS
BEGIN
    IF @ForUpdate = 1
        SELECT ProtectedTokens FROM dbo.TikTokCreatorTokens_vch WITH (UPDLOCK, HOLDLOCK) WHERE AppKey = @AppKey;
    ELSE
        SELECT ProtectedTokens FROM dbo.TikTokCreatorTokens_vch WHERE AppKey = @AppKey;
END;');
    EXEC (N'CREATE OR ALTER PROCEDURE dbo.TikTokCreatorTokens_Save @AppKey NVARCHAR(128), @ProtectedTokens NVARCHAR(MAX)
AS
BEGIN
    SET XACT_ABORT ON;
    BEGIN TRAN;
    UPDATE dbo.TikTokCreatorTokens_vch WITH (UPDLOCK, SERIALIZABLE)
        SET ProtectedTokens = @ProtectedTokens WHERE AppKey = @AppKey;
    IF @@ROWCOUNT = 0
        INSERT dbo.TikTokCreatorTokens_vch (AppKey, ProtectedTokens) VALUES (@AppKey, @ProtectedTokens);
    COMMIT;
END;');
    INSERT dbo.SchemaVersions_vch (ScriptName) VALUES (N'migrations/0010_tiktok_creator_oauth.sql');
    COMMIT TRANSACTION;
END
GO
-- >>> migrations/0011_tiktok_collection_snapshot.sql
IF NOT EXISTS (SELECT 1 FROM dbo.SchemaVersions_vch WHERE ScriptName = N'migrations/0011_tiktok_collection_snapshot.sql')
BEGIN
    BEGIN TRANSACTION;
    EXEC (N'CREATE OR ALTER PROCEDURE dbo.TikTokCollection_Save
    @CategoryId INT, @ProductKey NVARCHAR(250), @ProductJson NVARCHAR(MAX)
AS
BEGIN
    SET XACT_ABORT ON;
    BEGIN TRAN;
    UPDATE dbo.TikTokCollection_vch WITH (UPDLOCK, SERIALIZABLE)
        SET ProductJson = CASE
            WHEN JSON_QUERY(@ProductJson, ''$.Snapshot'') IS NULL
                AND JSON_QUERY(ProductJson, ''$.Snapshot'') IS NOT NULL
            THEN JSON_MODIFY(@ProductJson, ''$.Snapshot'', JSON_QUERY(ProductJson, ''$.Snapshot''))
            ELSE @ProductJson
        END
        WHERE CategoryId = @CategoryId AND ProductKey = @ProductKey;
    IF @@ROWCOUNT = 0
        INSERT dbo.TikTokCollection_vch (CategoryId, ProductKey, ProductJson) VALUES (@CategoryId, @ProductKey, @ProductJson);
    COMMIT;
END;');
    INSERT dbo.SchemaVersions_vch (ScriptName) VALUES (N'migrations/0011_tiktok_collection_snapshot.sql');
    COMMIT TRANSACTION;
END
GO
-- >>> procedures/articles/usp_ArticleTranslation_Get.sql
CREATE OR ALTER PROCEDURE dbo.usp_ArticleTranslation_Get
    @ArticleId BIGINT,
    @Language VARCHAR(12)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Language, DraftTitle AS Title, DraftSummary AS Summary, DraftContentJson AS ContentJson,
        DraftSourceVersion AS SourceVersion, PublishedSourceVersion, UpdatedAt, RowVer
    FROM dbo.ArticleTranslations_vch
    WHERE ArticleId = @ArticleId AND Language = @Language;
END
GO
-- >>> procedures/articles/usp_ArticleTranslation_Save.sql
CREATE OR ALTER PROCEDURE dbo.usp_ArticleTranslation_Save
    @ArticleId BIGINT,
    @Language VARCHAR(12),
    @Title NVARCHAR(300),
    @Summary NVARCHAR(1000),
    @ContentJson NVARCHAR(MAX),
    @SourceVersion INT,
    @EditorId BIGINT,
    @RowVer BINARY(8) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRAN;

    DECLARE @CurrentSourceVersion INT, @CurrentRowVer BINARY(8);
    SELECT @CurrentSourceVersion = Version FROM dbo.Articles_vch WITH (UPDLOCK) WHERE Id = @ArticleId;
    IF @CurrentSourceVersion IS NULL
        THROW 50404, N'Không tìm thấy bài gốc', 1;
    IF @CurrentSourceVersion <> @SourceVersion
        THROW 50409, N'Bài gốc đã thay đổi. Hãy tải lại bài và đối chiếu bản dịch.', 1;

    SELECT @CurrentRowVer = RowVer FROM dbo.ArticleTranslations_vch
    WHERE ArticleId = @ArticleId AND Language = @Language;

    IF @CurrentRowVer IS NULL AND @RowVer IS NULL
        INSERT dbo.ArticleTranslations_vch (ArticleId, Language, DraftTitle, DraftSummary, DraftContentJson, DraftSourceVersion, EditorId)
        VALUES (@ArticleId, @Language, @Title, @Summary, @ContentJson, @SourceVersion, @EditorId);
    ELSE
    BEGIN
        IF @CurrentRowVer IS NULL OR @RowVer IS NULL OR @CurrentRowVer <> @RowVer
            THROW 50409, N'Bản dịch đã thay đổi. Hãy tải lại trước khi lưu.', 1;

        UPDATE dbo.ArticleTranslations_vch
        SET DraftTitle = @Title, DraftSummary = @Summary, DraftContentJson = @ContentJson,
            DraftSourceVersion = @SourceVersion, EditorId = @EditorId, UpdatedAt = SYSUTCDATETIME()
        WHERE ArticleId = @ArticleId AND Language = @Language;
    END

    EXEC dbo.usp_ArticleTranslation_Get @ArticleId, @Language;
    COMMIT;
END
GO
-- >>> procedures/articles/usp_ArticleTranslation_SetPublished.sql
CREATE OR ALTER PROCEDURE dbo.usp_ArticleTranslation_SetPublished
    @ArticleId BIGINT,
    @Language VARCHAR(12),
    @IsPublished BIT,
    @EditorId BIGINT,
    @RowVer BINARY(8)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRAN;

    DECLARE @CurrentSourceVersion INT, @DraftSourceVersion INT, @CurrentRowVer BINARY(8), @ArticleStatus TINYINT;
    SELECT @CurrentSourceVersion = Version, @ArticleStatus = Status
    FROM dbo.Articles_vch WITH (UPDLOCK) WHERE Id = @ArticleId;
    SELECT @DraftSourceVersion = DraftSourceVersion, @CurrentRowVer = RowVer FROM dbo.ArticleTranslations_vch
    WHERE ArticleId = @ArticleId AND Language = @Language;

    IF @DraftSourceVersion IS NULL
        THROW 50404, N'Không tìm thấy bản dịch', 1;
    IF @CurrentRowVer <> @RowVer
        THROW 50409, N'Bản dịch đã thay đổi. Hãy tải lại trước khi đổi trạng thái.', 1;
    IF @IsPublished = 1 AND @ArticleStatus <> 1
        THROW 50409, N'Hãy xuất bản bài gốc trước khi xuất bản bản dịch.', 1;
    IF @IsPublished = 1 AND @DraftSourceVersion <> @CurrentSourceVersion
        THROW 50409, N'Bản dịch dựa trên phiên bản cũ của bài gốc. Hãy cập nhật và lưu lại.', 1;

    UPDATE dbo.ArticleTranslations_vch
    SET PublishedTitle = CASE WHEN @IsPublished = 1 THEN DraftTitle END,
        PublishedSummary = CASE WHEN @IsPublished = 1 THEN DraftSummary END,
        PublishedContentJson = CASE WHEN @IsPublished = 1 THEN DraftContentJson END,
        PublishedSourceVersion = CASE WHEN @IsPublished = 1 THEN DraftSourceVersion END,
        EditorId = @EditorId, UpdatedAt = SYSUTCDATETIME()
    WHERE ArticleId = @ArticleId AND Language = @Language;

    EXEC dbo.usp_ArticleTranslation_Get @ArticleId, @Language;
    COMMIT;
END
GO
-- >>> procedures/articles/usp_Article_GetBySlug.sql
-- Chi tiết công khai, địa điểm, thẻ và danh sách ngôn ngữ đã xuất bản.
CREATE OR ALTER PROCEDURE dbo.usp_Article_GetBySlug
    @Slug         VARCHAR(200),
    @IncludeDraft BIT = 0,
    @CountView    BIT = 1,
    @Language     VARCHAR(12) = 'vi'
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Id BIGINT;
    SELECT @Id = Id
    FROM dbo.Articles_vch
    WHERE Slug = @Slug AND (@IncludeDraft = 1 OR Status = 1);

    IF @Id IS NOT NULL AND @CountView = 1
        UPDATE dbo.Articles_vch SET ViewCount = ViewCount + 1 WHERE Id = @Id;

    -- 1. Bài viết
    SELECT
        a.Id, a.Slug, COALESCE(tr.PublishedTitle, a.Title) AS Title,
        CASE WHEN tr.Language IS NULL THEN a.Summary ELSE tr.PublishedSummary END AS Summary,
        COALESCE(tr.PublishedContentJson,
            CASE WHEN a.ReviewJson IS NULL THEN a.ContentJson ELSE COALESCE(b.ContentJson, N'[]') END) AS ContentJson,
        COALESCE(tr.Language, 'vi') AS ContentLanguage,
        CONVERT(BIT, CASE WHEN tr.PublishedSourceVersion < a.Version THEN 1 ELSE 0 END) AS IsTranslationOutdated,
        a.CoverImageUrl, a.Status, a.Version,
        CASE WHEN b.ArticleId IS NULL THEN a.ReviewJson
            ELSE JSON_MODIFY(a.ReviewJson, '$.sources', JSON_QUERY(b.SourcesJson)) END AS ReviewJson,
        a.PublishedAt, a.LastUpdatedAt, a.LastReviewedAt,
        a.RatingAvg, a.RatingCount, a.CommentCount, a.ViewCount,
        a.GeoPoint.Lat AS Latitude, a.GeoPoint.Long AS Longitude,
        l.Id AS LocationId, l.Name AS LocationName, l.Slug AS LocationSlug,
        c.Name AS CategoryName, c.Slug AS CategorySlug,
        u.DisplayName AS AuthorName
    FROM dbo.Articles_vch a
    LEFT JOIN dbo.ReviewArticleContent b ON b.ArticleId = a.Id
    LEFT JOIN dbo.Locations_vch l ON l.Id = a.LocationId
    JOIN dbo.Users_vch u     ON u.Id = a.AuthorId
    LEFT JOIN dbo.Categories_vch c ON c.Id = a.CategoryId
    LEFT JOIN dbo.ArticleTranslations_vch tr ON tr.ArticleId = a.Id AND tr.Language = @Language AND tr.PublishedTitle IS NOT NULL
    WHERE a.Id = @Id AND (@IncludeDraft = 1 OR a.Status = 1);

    -- 2. Khách sạn, dịch vụ gắn với bài
    SELECT
        p.Id, p.Type, p.Name, p.Slug, p.Address, p.StarRating, p.PriceFrom, p.PriceTo, p.BookingUrl,
        ap.Relation, ap.DistanceKm, ap.Note
    FROM dbo.ArticlePlaces_vch ap
    JOIN dbo.Places_vch p ON p.Id = ap.PlaceId
    WHERE ap.ArticleId = @Id AND p.IsActive = 1
    ORDER BY ap.Position, ap.DistanceKm;

    -- 3. Thẻ
    SELECT t.Name, t.Slug
    FROM dbo.ArticleTags_vch at
    JOIN dbo.Tags_vch t ON t.Id = at.TagId
    WHERE at.ArticleId = @Id
    ORDER BY t.Name;

    SELECT tr.Language
    FROM dbo.ArticleTranslations_vch tr
    JOIN dbo.Articles_vch a ON a.Id = tr.ArticleId AND a.Status = 1
    WHERE tr.ArticleId = @Id AND tr.PublishedTitle IS NOT NULL
    ORDER BY tr.Language;
END
GO
-- >>> procedures/articles/usp_Article_GetForEdit.sql
-- Lấy bài viết để mở trong trình soạn (kèm RowVer để chống sửa đè).
CREATE OR ALTER PROCEDURE dbo.usp_Article_GetForEdit
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        a.Id, a.Slug, a.Title, a.Summary,
        CASE WHEN a.ReviewJson IS NULL THEN a.ContentJson ELSE COALESCE(b.ContentJson, N'[]') END AS ContentJson,
        a.CoverImageUrl,
        CASE WHEN b.ArticleId IS NULL THEN a.ReviewJson
            ELSE JSON_MODIFY(a.ReviewJson, '$.sources', JSON_QUERY(b.SourcesJson)) END AS ReviewJson,
        a.LocationId, a.GeoPoint.Lat AS Latitude, a.GeoPoint.Long AS Longitude,
        a.CategoryId, a.IsFeatured, a.Status, a.Version, a.PublishedAt, a.LastUpdatedAt,
        CONVERT(BINARY(8), a.EditVersion) AS RowVer
    FROM dbo.Articles_vch a
    LEFT JOIN dbo.ReviewArticleContent b ON b.ArticleId = a.Id
    WHERE a.Id = @Id;
END
GO
-- >>> procedures/articles/usp_Article_GetUpdates.sql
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
GO
-- >>> procedures/articles/usp_Article_List.sql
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
GO
-- >>> procedures/articles/usp_Article_Save.sql
-- Tạo mới (@Id NULL) hoặc sửa bài viết. Mỗi lần lưu tăng Version và ghi một dòng ArticleRevisions.
-- Khi sửa phải gửi @RowVer lấy lúc mở bài: người khác đã lưu trước thì báo lỗi 409, không ghi đè.
CREATE OR ALTER PROCEDURE dbo.usp_Article_Save
    @Id            BIGINT         = NULL,
    @Slug          VARCHAR(200),
    @Title         NVARCHAR(300),
    @TitleUnaccent VARCHAR(300),
    @Summary       NVARCHAR(1000) = NULL,
    @ContentJson   NVARCHAR(MAX),
    @CoverImageUrl NVARCHAR(1000) = NULL,
    @LocationId    INT            = NULL,
    @Latitude      FLOAT          = NULL,
    @Longitude     FLOAT          = NULL,
    @EditorId      BIGINT,
    @ChangeNote    NVARCHAR(500)  = NULL,
    @IsPublicNote  BIT            = 0,
    @RowVer        BINARY(8)      = NULL,
    @CategoryId    INT            = NULL,
    @IsFeatured    BIT            = NULL,
    @ReviewJson    NVARCHAR(MAX)  = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF ISJSON(@ContentJson) <> 1
        THROW 50400, N'Nội dung bài viết không đúng định dạng JSON', 1;

    IF @LocationId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Locations_vch WHERE Id = @LocationId)
        THROW 50400, N'Khu vực không tồn tại', 1;

    IF @Id IS NULL AND @ReviewJson IS NULL AND @LocationId IS NULL
        THROW 50400, N'Vui lòng chọn khu vực cho bài du lịch', 1;

    IF @CategoryId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Categories_vch WHERE Id = @CategoryId)
        THROW 50400, N'Chuyên mục không tồn tại', 1;

    IF EXISTS (SELECT 1 FROM dbo.Articles_vch WHERE Slug = @Slug AND (@Id IS NULL OR Id <> @Id))
        THROW 50409, N'Đường dẫn (slug) này đã được dùng cho bài khác', 1;

    IF @Id IS NOT NULL AND @RowVer IS NULL
        THROW 50400, N'Thiếu RowVer khi sửa bài viết', 1;

    DECLARE @Geo GEOGRAPHY = NULL;
    IF @Latitude IS NOT NULL AND @Longitude IS NOT NULL
        SET @Geo = geography::Point(@Latitude, @Longitude, 4326);

    DECLARE @Version INT, @SubmittedReview BIT = CASE WHEN @ReviewJson IS NULL THEN 0 ELSE 1 END;

    BEGIN TRAN;

    IF @Id IS NULL
    BEGIN
        INSERT dbo.Articles_vch (Slug, Title, TitleUnaccent, Summary, ContentJson, CoverImageUrl, LocationId, GeoPoint, AuthorId, CategoryId, IsFeatured, ReviewJson)
        VALUES (@Slug, @Title, @TitleUnaccent, @Summary, @ContentJson, @CoverImageUrl, @LocationId, @Geo, @EditorId, @CategoryId, COALESCE(@IsFeatured, 0), @ReviewJson);

        SET @Id = SCOPE_IDENTITY();
        SET @Version = 1;
    END
    ELSE
    BEGIN
        DECLARE @ExistingReview NVARCHAR(MAX), @CurrentStatus TINYINT, @CurrentVersion BIGINT;
        SELECT @ExistingReview = CASE WHEN a.ReviewJson IS NULL THEN NULL
                   ELSE JSON_MODIFY(a.ReviewJson, '$.sources', JSON_QUERY(a.SourcesJson)) END,
               @CurrentStatus = a.Status, @CurrentVersion = a.EditVersion
        FROM dbo.Articles_vch a WITH (UPDLOCK)
        WHERE a.Id = @Id;

        IF @CurrentStatus IS NULL
            THROW 50404, N'Bài viết không tồn tại', 1;
        IF @CurrentVersion <> CONVERT(BIGINT, @RowVer)
            THROW 50409, N'Bài đã có người khác sửa. Hãy tải lại trang trước khi lưu.', 1;

        SET @ReviewJson = COALESCE(@ReviewJson, @ExistingReview);
        IF @ReviewJson IS NULL AND @LocationId IS NULL
            THROW 50400, N'Vui lòng chọn khu vực cho bài du lịch', 1;
        IF @CurrentStatus = 1 AND @ReviewJson IS NOT NULL
            AND (NOT EXISTS (SELECT 1 FROM OPENJSON(@ReviewJson, '$.sources'))
                OR NOT EXISTS (SELECT 1 FROM OPENJSON(@ContentJson)))
            THROW 50400, N'Bài review công khai cần có nội dung và ít nhất một nguồn tham khảo', 1;

        UPDATE dbo.Articles_vch
        SET Slug          = @Slug,
            Title         = @Title,
            TitleUnaccent = @TitleUnaccent,
            Summary       = @Summary,
            ContentJson   = @ContentJson,
            CoverImageUrl = @CoverImageUrl,
            CategoryId    = CASE WHEN @SubmittedReview = 0 THEN COALESCE(@CategoryId, CategoryId) ELSE @CategoryId END,
            IsFeatured    = COALESCE(@IsFeatured, IsFeatured),
            LocationId    = @LocationId,
            GeoPoint      = @Geo,
            ReviewJson    = @ReviewJson,
            LastUpdatedAt = SYSUTCDATETIME(),
            @Version      = Version = Version + 1,
            EditVersion   = EditVersion + 1
        WHERE Id = @Id;
    END

    IF @ReviewJson IS NOT NULL
    BEGIN
        DECLARE @SourcesJson NVARCHAR(MAX) = COALESCE(JSON_QUERY(@ReviewJson, '$.sources'), N'[]');
        UPDATE a SET Introduction = source.Introduction, Pros = source.Pros,
            Cons = source.Cons, Verdict = source.Verdict,
            GalleryImagesJson = source.GalleryImagesJson, VideosJson = source.VideosJson,
            AffiliateLinksJson = source.AffiliateLinksJson, SourcesJson = @SourcesJson,
            ExtraSectionsJson = source.ExtraSectionsJson
        FROM dbo.Articles_vch a
        CROSS APPLY dbo.ufn_ReviewArticleFields(@ContentJson) source
        WHERE a.Id = @Id;
    END

    INSERT dbo.ArticleRevisions_vch (ArticleId, Version, Title, ContentJson, EditorId, ChangeNote, IsPublicNote, ReviewJson)
    VALUES (@Id, @Version, @Title, @ContentJson, @EditorId, @ChangeNote, @IsPublicNote, @ReviewJson);

    SELECT Id, Slug, Version, CONVERT(BINARY(8), EditVersion) AS RowVer
    FROM dbo.Articles_vch
    WHERE Id = @Id;
    COMMIT;
END
GO
-- >>> procedures/articles/usp_Article_SetPlaces.sql
-- Gắn danh sách khách sạn, dịch vụ vào bài viết (thay toàn bộ danh sách cũ).
-- @PlacesJson: [{"placeId":1,"relation":1,"note":"..."}, ...]; thứ tự trong mảng = thứ tự hiển thị.
-- Khoảng cách được tự tính từ toạ độ bài viết.
CREATE OR ALTER PROCEDURE dbo.usp_Article_SetPlaces
    @ArticleId  BIGINT,
    @PlacesJson NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF ISJSON(@PlacesJson) <> 1
        THROW 50400, N'Danh sách địa điểm không đúng định dạng JSON', 1;

    DECLARE @Geo GEOGRAPHY;
    SELECT @Geo = GeoPoint FROM dbo.Articles_vch WHERE Id = @ArticleId;
    IF @@ROWCOUNT = 0
        THROW 50404, N'Bài viết không tồn tại', 1;

    DECLARE @Items TABLE (PlaceId BIGINT PRIMARY KEY, Relation TINYINT, Note NVARCHAR(500), Position INT);

    INSERT @Items (PlaceId, Relation, Note, Position)
    SELECT j.PlaceId, ISNULL(j.Relation, 1), j.Note, MIN(CAST(k.[key] AS INT))
    FROM OPENJSON(@PlacesJson) k
    CROSS APPLY OPENJSON(k.value) WITH (
        PlaceId  BIGINT        '$.placeId',
        Relation TINYINT       '$.relation',
        Note     NVARCHAR(500) '$.note'
    ) j
    WHERE j.PlaceId IS NOT NULL
    GROUP BY j.PlaceId, j.Relation, j.Note;

    IF EXISTS (SELECT 1 FROM @Items i WHERE NOT EXISTS (SELECT 1 FROM dbo.Places_vch p WHERE p.Id = i.PlaceId))
        THROW 50400, N'Có địa điểm không tồn tại', 1;

    BEGIN TRAN;
        DELETE dbo.ArticlePlaces_vch WHERE ArticleId = @ArticleId;

        INSERT dbo.ArticlePlaces_vch (ArticleId, PlaceId, Relation, DistanceKm, Note, Position)
        SELECT
            @ArticleId, i.PlaceId, i.Relation,
            CASE WHEN @Geo IS NULL THEN NULL ELSE ROUND(p.GeoPoint.STDistance(@Geo) / 1000.0, 1) END,
            i.Note, i.Position
        FROM @Items i
        JOIN dbo.Places_vch p ON p.Id = i.PlaceId;
    COMMIT;
END
GO
-- >>> procedures/articles/usp_Article_SetStatus.sql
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
    DECLARE @CurrentStatus TINYINT, @CurrentVersion BIGINT, @ReviewJson NVARCHAR(MAX);
    SELECT @CurrentStatus = Status, @CurrentVersion = EditVersion, @ReviewJson = ReviewJson
    FROM dbo.Articles_vch WITH (UPDLOCK) WHERE Id = @Id;

    IF @CurrentStatus IS NULL
        THROW 50404, N'Bài viết không tồn tại', 1;

    IF @RowVer IS NOT NULL AND @CurrentVersion <> CONVERT(BIGINT, @RowVer)
        THROW 50409, N'Bài đã có người khác sửa. Hãy tải lại trang trước khi đổi trạng thái.', 1;

    IF @Status = 1 AND @ReviewJson IS NOT NULL
        AND NOT EXISTS (
            SELECT 1 FROM dbo.ReviewArticleContent
            WHERE ArticleId = @Id AND ContentJson <> N'[]' AND SourcesJson <> N'[]'
        )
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
GO
-- >>> procedures/articles/usp_Bookmark_Get.sql
CREATE OR ALTER PROCEDURE dbo.usp_Bookmark_Get
    @UserId BIGINT,
    @ArticleId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CONVERT(BIT, CASE WHEN EXISTS (
        SELECT 1 FROM dbo.Bookmarks_vch WHERE UserId = @UserId AND ArticleId = @ArticleId
    ) THEN 1 ELSE 0 END);
END
GO
-- >>> procedures/articles/usp_Bookmark_Set.sql
CREATE OR ALTER PROCEDURE dbo.usp_Bookmark_Set
    @UserId BIGINT,
    @ArticleId BIGINT,
    @Saved BIT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @Saved = 0
        DELETE dbo.Bookmarks_vch WHERE UserId = @UserId AND ArticleId = @ArticleId;
    ELSE
    BEGIN
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM dbo.Articles_vch WITH (HOLDLOCK) WHERE Id = @ArticleId AND Status = 1)
            THROW 50404, N'Không tìm thấy bài viết', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Bookmarks_vch WITH (UPDLOCK, HOLDLOCK) WHERE UserId = @UserId AND ArticleId = @ArticleId)
            INSERT dbo.Bookmarks_vch (UserId, ArticleId) VALUES (@UserId, @ArticleId);
        COMMIT;
    END
END
GO
-- >>> procedures/articles/usp_Category_List.sql
CREATE OR ALTER PROCEDURE dbo.usp_Category_List
    @IncludeInactive BIT = 0,
    @Slug VARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Name, Slug, Description, SortOrder, IsActive, IsReviewCategory
    FROM dbo.Categories_vch
    WHERE (@IncludeInactive = 1 OR IsActive = 1) AND (@Slug IS NULL OR Slug = @Slug)
    ORDER BY SortOrder, Id;
END
GO
-- >>> procedures/articles/usp_Category_Save.sql
CREATE OR ALTER PROCEDURE dbo.usp_Category_Save
    @Id INT = NULL,
    @Name NVARCHAR(100),
    @Slug VARCHAR(100),
    @Description NVARCHAR(300) = NULL,
    @SortOrder INT,
    @IsActive BIT,
    @IsReviewCategory BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        IF @Id IS NULL
            INSERT dbo.Categories_vch (Name, Slug, Description, SortOrder, IsActive, IsReviewCategory)
            OUTPUT inserted.Id, inserted.Name, inserted.Slug, inserted.Description, inserted.SortOrder, inserted.IsActive, inserted.IsReviewCategory
            VALUES (@Name, @Slug, @Description, @SortOrder, @IsActive, COALESCE(@IsReviewCategory, 0));
        ELSE
        BEGIN
            -- Giữ nguyên slug khi đổi tên để đường dẫn đã chia sẻ tiếp tục hoạt động.
            UPDATE dbo.Categories_vch
            SET Name = @Name, Description = @Description, SortOrder = @SortOrder, IsActive = @IsActive,
                IsReviewCategory = COALESCE(@IsReviewCategory, IsReviewCategory)
            OUTPUT inserted.Id, inserted.Name, inserted.Slug, inserted.Description, inserted.SortOrder, inserted.IsActive, inserted.IsReviewCategory
            WHERE Id = @Id;
            IF @@ROWCOUNT = 0
                THROW 50404, N'Không tìm thấy chuyên mục', 1;
        END
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 50409, N'Đường dẫn chuyên mục đã được sử dụng', 1;
        THROW;
    END CATCH;
END
GO
-- >>> procedures/auth/usp_RefreshToken_Create.sql
-- Lưu refresh token mới (chỉ lưu bản băm SHA-256, không lưu token thật).
CREATE OR ALTER PROCEDURE dbo.usp_RefreshToken_Create
    @UserId    BIGINT,
    @TokenHash CHAR(64),
    @ExpiresAt DATETIME2(3)
AS
BEGIN
    SET NOCOUNT ON;

    INSERT dbo.RefreshTokens_vch (UserId, TokenHash, ExpiresAt)
    VALUES (@UserId, @TokenHash, @ExpiresAt);
END
GO
-- >>> procedures/auth/usp_RefreshToken_Revoke.sql
-- Thu hồi một refresh token (đăng xuất).
CREATE OR ALTER PROCEDURE dbo.usp_RefreshToken_Revoke
    @TokenHash CHAR(64)
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.RefreshTokens_vch
    SET RevokedAt = SYSUTCDATETIME()
    WHERE TokenHash = @TokenHash AND RevokedAt IS NULL;
END
GO
-- >>> procedures/auth/usp_RefreshToken_Rotate.sql
-- Đổi refresh token cũ lấy token mới (mỗi token chỉ dùng được một lần).
-- Token đã dùng rồi mà bị gửi lại sau 30 giây: coi như bị đánh cắp, thu hồi mọi phiên của người đó.
CREATE OR ALTER PROCEDURE dbo.usp_RefreshToken_Rotate
    @TokenHash    CHAR(64),
    @NewTokenHash CHAR(64),
    @NewExpiresAt DATETIME2(3)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @UserId BIGINT, @ExpiresAt DATETIME2(3), @RevokedAt DATETIME2(3);

    SELECT @UserId = UserId, @ExpiresAt = ExpiresAt, @RevokedAt = RevokedAt
    FROM dbo.RefreshTokens_vch
    WHERE TokenHash = @TokenHash;

    IF @UserId IS NULL
        THROW 50401, N'Phiên đăng nhập không hợp lệ', 1;

    IF @RevokedAt IS NOT NULL
    BEGIN
        IF DATEDIFF(SECOND, @RevokedAt, SYSUTCDATETIME()) > 30
            UPDATE dbo.RefreshTokens_vch
            SET RevokedAt = SYSUTCDATETIME()
            WHERE UserId = @UserId AND RevokedAt IS NULL;

        THROW 50401, N'Phiên đăng nhập đã bị thu hồi, vui lòng đăng nhập lại', 1;
    END

    IF @ExpiresAt < SYSUTCDATETIME()
        THROW 50401, N'Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Users_vch WHERE Id = @UserId AND IsActive = 1)
        THROW 50403, N'Tài khoản đã bị khoá', 1;

    BEGIN TRAN;
        UPDATE dbo.RefreshTokens_vch
        SET RevokedAt = SYSUTCDATETIME(), ReplacedByHash = @NewTokenHash
        WHERE TokenHash = @TokenHash;

        INSERT dbo.RefreshTokens_vch (UserId, TokenHash, ExpiresAt)
        VALUES (@UserId, @NewTokenHash, @NewExpiresAt);
    COMMIT;

    SELECT @UserId AS UserId;
END
GO
-- >>> procedures/auth/usp_User_Create.sql
-- Đăng ký tài khoản mới và gán vai trò mặc định.
-- Mật khẩu đã được C# băm trước khi gửi xuống, procedure không bao giờ thấy mật khẩu thô.
CREATE OR ALTER PROCEDURE dbo.usp_User_Create
    @Email        NVARCHAR(256),
    @PasswordHash NVARCHAR(500),
    @DisplayName  NVARCHAR(100),
    @RoleCode     VARCHAR(50) = 'user'
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF EXISTS (SELECT 1 FROM dbo.Users_vch WHERE Email = @Email)
        THROW 50409, N'Email này đã được sử dụng', 1;

    DECLARE @RoleId INT = (SELECT Id FROM dbo.Roles_vch WHERE Code = @RoleCode);
    IF @RoleId IS NULL
        THROW 50400, N'Vai trò không hợp lệ', 1;

    DECLARE @UserId BIGINT;

    BEGIN TRAN;
        INSERT dbo.Users_vch (Email, PasswordHash, DisplayName)
        VALUES (@Email, @PasswordHash, @DisplayName);

        SET @UserId = SCOPE_IDENTITY();

        INSERT dbo.UserRoles_vch (UserId, RoleId) VALUES (@UserId, @RoleId);
    COMMIT;

    SELECT @UserId AS Id;
END
GO
-- >>> procedures/auth/usp_User_GetByEmail.sql
-- Lấy tài khoản theo email để đăng nhập (có PasswordHash cho C# so khớp).
CREATE OR ALTER PROCEDURE dbo.usp_User_GetByEmail
    @Email NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Id, Email, PasswordHash, DisplayName, AvatarUrl, IsActive
    FROM dbo.Users_vch
    WHERE Email = @Email;
END
GO
-- >>> procedures/auth/usp_User_GetById.sql
-- Lấy thông tin công khai của một tài khoản (không có PasswordHash).
CREATE OR ALTER PROCEDURE dbo.usp_User_GetById
    @UserId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Id, Email, DisplayName, AvatarUrl, IsActive, CreatedAt, LastLoginAt
    FROM dbo.Users_vch
    WHERE Id = @UserId;
END
GO
-- >>> procedures/auth/usp_User_GetPermissions.sql
-- Danh sách mã quyền của một người dùng (gộp từ mọi vai trò của họ).
CREATE OR ALTER PROCEDURE dbo.usp_User_GetPermissions
    @UserId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT DISTINCT p.Code
    FROM dbo.UserRoles_vch ur
    JOIN dbo.RolePermissions_vch rp ON rp.RoleId = ur.RoleId
    JOIN dbo.Permissions_vch p      ON p.Id = rp.PermissionId
    WHERE ur.UserId = @UserId;
END
GO
-- >>> procedures/auth/usp_User_GetRoles.sql
-- Danh sách mã vai trò của một người dùng.
CREATE OR ALTER PROCEDURE dbo.usp_User_GetRoles
    @UserId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT r.Code
    FROM dbo.UserRoles_vch ur
    JOIN dbo.Roles_vch r ON r.Id = ur.RoleId
    WHERE ur.UserId = @UserId
    ORDER BY r.Id;
END
GO
-- >>> procedures/auth/usp_User_UpdateLastLogin.sql
-- Ghi lại thời điểm đăng nhập gần nhất.
CREATE OR ALTER PROCEDURE dbo.usp_User_UpdateLastLogin
    @UserId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.Users_vch SET LastLoginAt = SYSUTCDATETIME() WHERE Id = @UserId;
END
GO
-- >>> procedures/comments/usp_Comment_Create.sql
-- Thêm bình luận: kiểm tra, ghi bình luận, tăng số đếm và tạo thông báo trong một transaction.
-- Trả lời một câu trả lời thì gắn về bình luận gốc (chỉ 2 cấp như Facebook).
CREATE OR ALTER PROCEDURE dbo.usp_Comment_Create
    @ArticleId BIGINT,
    @UserId    BIGINT,
    @ParentId  BIGINT = NULL,
    @Content   NVARCHAR(4000)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;   -- có lỗi là huỷ toàn bộ transaction

    IF NOT EXISTS (SELECT 1 FROM dbo.Articles_vch WHERE Id = @ArticleId AND Status = 1)
        THROW 50404, N'Bài viết không tồn tại', 1;

    IF LEN(LTRIM(RTRIM(@Content))) = 0
        THROW 50400, N'Nội dung bình luận không được để trống', 1;

    DECLARE @RootId BIGINT = NULL, @ReplyToUser BIGINT = NULL;

    IF @ParentId IS NOT NULL
    BEGIN
        SELECT @RootId = COALESCE(ParentId, Id), @ReplyToUser = UserId
        FROM dbo.Comments_vch
        WHERE Id = @ParentId AND ArticleId = @ArticleId AND Status = 1;

        IF @RootId IS NULL
            THROW 50404, N'Bình luận cần trả lời không tồn tại', 1;
    END

    DECLARE @Id BIGINT;

    BEGIN TRAN;
        INSERT dbo.Comments_vch (ArticleId, UserId, ParentId, Content)
        VALUES (@ArticleId, @UserId, @RootId, @Content);

        SET @Id = SCOPE_IDENTITY();

        UPDATE dbo.Articles_vch SET CommentCount = CommentCount + 1 WHERE Id = @ArticleId;

        IF @RootId IS NOT NULL
            UPDATE dbo.Comments_vch SET ReplyCount = ReplyCount + 1 WHERE Id = @RootId;

        IF @ReplyToUser IS NOT NULL AND @ReplyToUser <> @UserId
            INSERT dbo.Notifications_vch (UserId, Type, PayloadJson)
            VALUES (@ReplyToUser, 1, CONCAT(N'{"articleId":', @ArticleId, N',"commentId":', @Id, N'}'));
    COMMIT;

    -- Trả về bình luận vừa tạo để frontend hiện ngay
    SELECT
        c.Id, c.ParentId, c.Content, c.Status, c.LikeCount, c.ReplyCount, c.CreatedAt, c.EditedAt,
        u.Id AS UserId, u.DisplayName, u.AvatarUrl,
        CAST(0 AS BIT) AS LikedByMe
    FROM dbo.Comments_vch c
    JOIN dbo.Users_vch u ON u.Id = c.UserId
    WHERE c.Id = @Id;
END
GO
-- >>> procedures/comments/usp_Comment_Delete.sql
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
GO
-- >>> procedures/comments/usp_Comment_List.sql
-- Danh sách bình luận của một bài, mới nhất trước, phân trang theo con trỏ (@BeforeId).
-- Trả về 2 bảng: 1. bình luận gốc của trang này   2. toàn bộ câu trả lời của các bình luận gốc đó.
-- Bình luận gốc đã xoá nhưng còn câu trả lời vẫn hiện (nội dung để trống) để không vỡ chuỗi.
CREATE OR ALTER PROCEDURE dbo.usp_Comment_List
    @ArticleId BIGINT,
    @BeforeId  BIGINT = NULL,
    @PageSize  INT    = 20,
    @ViewerId  BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @PageSize NOT BETWEEN 1 AND 50 SET @PageSize = 20;

    DECLARE @Roots TABLE (Id BIGINT PRIMARY KEY);

    INSERT @Roots (Id)
    SELECT TOP (@PageSize) c.Id
    FROM dbo.Comments_vch c
    WHERE c.ArticleId = @ArticleId
      AND c.ParentId IS NULL
      AND (c.Status = 1 OR (c.Status = 3 AND c.ReplyCount > 0))
      AND (@BeforeId IS NULL OR c.Id < @BeforeId)
    ORDER BY c.Id DESC;

    -- 1. Bình luận gốc
    SELECT
        c.Id, c.ParentId,
        CASE WHEN c.Status = 3 THEN N'' ELSE c.Content END AS Content,
        c.Status, c.LikeCount, c.ReplyCount, c.CreatedAt, c.EditedAt,
        u.Id AS UserId, u.DisplayName, u.AvatarUrl,
        CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.CommentReactions_vch cr
                               WHERE cr.CommentId = c.Id AND cr.UserId = @ViewerId)
                  THEN 1 ELSE 0 END AS BIT) AS LikedByMe
    FROM dbo.Comments_vch c
    JOIN @Roots r       ON r.Id = c.Id
    JOIN dbo.Users_vch u    ON u.Id = c.UserId
    ORDER BY c.Id DESC;

    -- 2. Câu trả lời
    SELECT
        c.Id, c.ParentId, c.Content, c.Status, c.LikeCount, c.ReplyCount, c.CreatedAt, c.EditedAt,
        u.Id AS UserId, u.DisplayName, u.AvatarUrl,
        CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.CommentReactions_vch cr
                               WHERE cr.CommentId = c.Id AND cr.UserId = @ViewerId)
                  THEN 1 ELSE 0 END AS BIT) AS LikedByMe
    FROM dbo.Comments_vch c
    JOIN @Roots r    ON r.Id = c.ParentId
    JOIN dbo.Users_vch u ON u.Id = c.UserId
    WHERE c.Status = 1
    ORDER BY c.Id ASC;
END
GO
-- >>> procedures/comments/usp_Comment_ListForModeration.sql
CREATE OR ALTER PROCEDURE dbo.usp_Comment_ListForModeration
    @BeforeId BIGINT = NULL,
    @PageSize INT = 20
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@PageSize)
        c.Id, c.ParentId, c.Content, c.CreatedAt, c.LikeCount,
        a.Title AS ArticleTitle, a.Slug AS ArticleSlug, a.Status AS ArticleStatus,
        u.DisplayName
    FROM dbo.Comments_vch c
    JOIN dbo.Articles_vch a ON a.Id = c.ArticleId
    JOIN dbo.Users_vch u ON u.Id = c.UserId
    WHERE c.Status = 1 AND (@BeforeId IS NULL OR c.Id < @BeforeId)
    ORDER BY c.Id DESC;
END
GO
-- >>> procedures/comments/usp_Comment_ToggleLike.sql
-- Thích / bỏ thích một bình luận. Trả về số lượt thích mới và trạng thái của người dùng.
CREATE OR ALTER PROCEDURE dbo.usp_Comment_ToggleLike
    @CommentId BIGINT,
    @UserId    BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Comments_vch WHERE Id = @CommentId AND Status = 1)
        THROW 50404, N'Bình luận không tồn tại', 1;

    DECLARE @Liked BIT;

    BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM dbo.CommentReactions_vch WITH (UPDLOCK, SERIALIZABLE)
                   WHERE CommentId = @CommentId AND UserId = @UserId)
        BEGIN
            DELETE dbo.CommentReactions_vch WHERE CommentId = @CommentId AND UserId = @UserId;
            UPDATE dbo.Comments_vch SET LikeCount = LikeCount - 1 WHERE Id = @CommentId AND LikeCount > 0;
            SET @Liked = 0;
        END
        ELSE
        BEGIN
            INSERT dbo.CommentReactions_vch (CommentId, UserId) VALUES (@CommentId, @UserId);
            UPDATE dbo.Comments_vch SET LikeCount = LikeCount + 1 WHERE Id = @CommentId;
            SET @Liked = 1;
        END
    COMMIT;

    SELECT LikeCount, @Liked AS LikedByMe
    FROM dbo.Comments_vch
    WHERE Id = @CommentId;
END
GO
-- >>> procedures/layout/usp_HomeLayout_Get.sql
CREATE OR ALTER PROCEDURE dbo.usp_HomeLayout_Get
AS
BEGIN
    SET NOCOUNT ON;
    SELECT SectionsJson, Revision FROM dbo.HomeLayouts_vch WHERE Id = 1;
END
GO
-- >>> procedures/layout/usp_HomeLayout_Save.sql
CREATE OR ALTER PROCEDURE dbo.usp_HomeLayout_Save
    @SectionsJson NVARCHAR(MAX),
    @Revision INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Saved TABLE (SectionsJson NVARCHAR(MAX), Revision INT);
    UPDATE dbo.HomeLayouts_vch
    SET SectionsJson = @SectionsJson, Revision = Revision + 1
    OUTPUT inserted.SectionsJson, inserted.Revision INTO @Saved
    WHERE Id = 1 AND Revision = @Revision;
    IF @@ROWCOUNT = 0
        THROW 50409, N'Bố cục đã được cập nhật ở phiên khác. Hãy tải lại trang.', 1;
    SELECT SectionsJson, Revision FROM @Saved;
END
GO
-- >>> procedures/locations/usp_Location_List.sql
-- Toàn bộ khu vực (vùng và điểm đến); frontend tự dựng thành cây theo ParentId.
CREATE OR ALTER PROCEDURE dbo.usp_Location_List
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Id, ParentId, Name, Slug, Type, Latitude, Longitude
    FROM dbo.Locations_vch
    ORDER BY Type, SortOrder, Name;
END
GO
-- >>> procedures/places/usp_Place_GetNearby.sql
-- Tìm khách sạn, dịch vụ quanh một toạ độ, sắp theo khoảng cách.
-- @Type NULL = mọi loại; 1 khách sạn, 2 nhà hàng, 3 tour, 4 thuê xe, 5 điểm tham quan.
CREATE OR ALTER PROCEDURE dbo.usp_Place_GetNearby
    @Lat      FLOAT,
    @Lng      FLOAT,
    @RadiusKm FLOAT   = 5,
    @Type     TINYINT = NULL,
    @Top      INT     = 20
AS
BEGIN
    SET NOCOUNT ON;

    IF @RadiusKm <= 0 OR @RadiusKm > 100 SET @RadiusKm = 5;
    IF @Top NOT BETWEEN 1 AND 100 SET @Top = 20;

    DECLARE @P GEOGRAPHY = geography::Point(@Lat, @Lng, 4326);

    SELECT TOP (@Top)
        Id, Type, Name, Slug, Address, StarRating, PriceFrom, PriceTo, BookingUrl,
        GeoPoint.Lat AS Latitude, GeoPoint.Long AS Longitude,
        ROUND(GeoPoint.STDistance(@P) / 1000.0, 1) AS DistanceKm
    FROM dbo.Places_vch
    WHERE IsActive = 1
      AND (@Type IS NULL OR Type = @Type)
      AND GeoPoint.STDistance(@P) <= @RadiusKm * 1000
    ORDER BY GeoPoint.STDistance(@P);
END
GO
-- >>> procedures/ratings/usp_Rating_GetSummary.sql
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
GO
-- >>> procedures/ratings/usp_Rating_Upsert.sql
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
GO
-- >>> procedures/users/usp_Role_List.sql
-- Danh sách vai trò kèm các quyền của từng vai trò.
CREATE OR ALTER PROCEDURE dbo.usp_Role_List
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        r.Id, r.Code, r.Name,
        (SELECT STRING_AGG(p.Code, ',') WITHIN GROUP (ORDER BY p.Id)
         FROM dbo.RolePermissions_vch rp
         JOIN dbo.Permissions_vch p ON p.Id = rp.PermissionId
         WHERE rp.RoleId = r.Id) AS Permissions
    FROM dbo.Roles_vch r
    ORDER BY r.Id;
END
GO
-- >>> procedures/users/usp_User_List.sql
-- Danh sách người dùng cho màn quản trị, có tìm kiếm và phân trang.
-- Cột TotalCount lặp lại trên mỗi dòng = tổng số dòng khớp điều kiện.
CREATE OR ALTER PROCEDURE dbo.usp_User_List
    @Search   NVARCHAR(256) = NULL,
    @Page     INT = 1,
    @PageSize INT = 20
AS
BEGIN
    SET NOCOUNT ON;

    IF @Page < 1 SET @Page = 1;
    IF @PageSize NOT BETWEEN 1 AND 100 SET @PageSize = 20;
    IF @Search = N'' SET @Search = NULL;

    SELECT
        u.Id, u.Email, u.DisplayName, u.IsActive, u.CreatedAt, u.LastLoginAt,
        (SELECT STRING_AGG(r.Code, ',') WITHIN GROUP (ORDER BY r.Id)
         FROM dbo.UserRoles_vch ur
         JOIN dbo.Roles_vch r ON r.Id = ur.RoleId
         WHERE ur.UserId = u.Id) AS Roles,
        COUNT(*) OVER () AS TotalCount
    FROM dbo.Users_vch u
    WHERE @Search IS NULL
       OR u.Email LIKE N'%' + @Search + N'%'
       OR u.DisplayName LIKE N'%' + @Search + N'%'
    ORDER BY u.Id DESC
    OFFSET (@Page - 1) * @PageSize ROWS
    FETCH NEXT @PageSize ROWS ONLY;
END
GO
-- >>> procedures/users/usp_User_SetActive.sql
-- Khoá hoặc mở khoá tài khoản. Khoá thì thu hồi luôn mọi phiên đăng nhập.
CREATE OR ALTER PROCEDURE dbo.usp_User_SetActive
    @UserId   BIGINT,
    @IsActive BIT,
    @ActorId  BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Users_vch WHERE Id = @UserId)
        THROW 50404, N'Người dùng không tồn tại', 1;

    IF @UserId = @ActorId AND @IsActive = 0
        THROW 50400, N'Không thể tự khoá tài khoản của chính mình', 1;

    BEGIN TRAN;
        UPDATE dbo.Users_vch SET IsActive = @IsActive WHERE Id = @UserId;

        IF @IsActive = 0
            UPDATE dbo.RefreshTokens_vch
            SET RevokedAt = SYSUTCDATETIME()
            WHERE UserId = @UserId AND RevokedAt IS NULL;
    COMMIT;
END
GO
-- >>> procedures/users/usp_User_SetRoles.sql
-- Gán lại toàn bộ vai trò cho một người dùng.
-- @RoleCodes: danh sách mã cách nhau bởi dấu phẩy, ví dụ 'user,editor'.
CREATE OR ALTER PROCEDURE dbo.usp_User_SetRoles
    @UserId    BIGINT,
    @RoleCodes NVARCHAR(500),
    @ActorId   BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Users_vch WHERE Id = @UserId)
        THROW 50404, N'Người dùng không tồn tại', 1;

    DECLARE @Codes TABLE (Code VARCHAR(50) PRIMARY KEY);

    INSERT @Codes (Code)
    SELECT DISTINCT LTRIM(RTRIM(value))
    FROM STRING_SPLIT(@RoleCodes, ',')
    WHERE LTRIM(RTRIM(value)) <> '';

    IF NOT EXISTS (SELECT 1 FROM @Codes)
        THROW 50400, N'Người dùng phải có ít nhất một vai trò', 1;

    IF EXISTS (SELECT 1 FROM @Codes c WHERE NOT EXISTS (SELECT 1 FROM dbo.Roles_vch r WHERE r.Code = c.Code))
        THROW 50400, N'Có vai trò không tồn tại', 1;

    IF @UserId = @ActorId AND NOT EXISTS (SELECT 1 FROM @Codes WHERE Code = 'admin')
        THROW 50400, N'Không thể tự bỏ quyền admin của chính mình', 1;

    BEGIN TRAN;
        DELETE dbo.UserRoles_vch WHERE UserId = @UserId;

        INSERT dbo.UserRoles_vch (UserId, RoleId)
        SELECT @UserId, r.Id
        FROM dbo.Roles_vch r
        JOIN @Codes c ON c.Code = r.Code;
    COMMIT;
END
GO
-- >>> seed/0001_roles_permissions.sql
-- =============================================================
-- Vai trò, quyền và bảng gán quyền mặc định.
-- Chạy lại nhiều lần vẫn an toàn (chỉ thêm cái còn thiếu).
-- =============================================================
SET NOCOUNT ON;

MERGE dbo.Roles_vch AS t
USING (VALUES
    ('user',      N'Người dùng'),
    ('moderator', N'Kiểm duyệt viên'),
    ('editor',    N'Biên tập viên'),
    ('admin',     N'Quản trị viên')
) AS s (Code, Name)
ON t.Code = s.Code
WHEN NOT MATCHED THEN INSERT (Code, Name) VALUES (s.Code, s.Name);

MERGE dbo.Permissions_vch AS t
USING (VALUES
    ('article.manage',   N'Tạo, sửa bài viết'),
    ('article.publish',  N'Xuất bản, gỡ bài viết'),
    ('place.manage',     N'Quản lý khách sạn, dịch vụ'),
    ('comment.moderate', N'Kiểm duyệt bình luận'),
    ('user.manage',      N'Quản lý người dùng, phân quyền')
) AS s (Code, Name)
ON t.Code = s.Code
WHEN NOT MATCHED THEN INSERT (Code, Name) VALUES (s.Code, s.Name);

-- Ma trận vai trò - quyền
MERGE dbo.RolePermissions_vch AS t
USING (
    SELECT r.Id AS RoleId, p.Id AS PermissionId
    FROM (VALUES
        ('moderator', 'comment.moderate'),
        ('editor',    'article.manage'),
        ('editor',    'article.publish'),
        ('editor',    'place.manage'),
        ('admin',     'article.manage'),
        ('admin',     'article.publish'),
        ('admin',     'place.manage'),
        ('admin',     'comment.moderate'),
        ('admin',     'user.manage')
    ) AS m (RoleCode, PermissionCode)
    JOIN dbo.Roles_vch r       ON r.Code = m.RoleCode
    JOIN dbo.Permissions_vch p ON p.Code = m.PermissionCode
) AS s
ON t.RoleId = s.RoleId AND t.PermissionId = s.PermissionId
WHEN NOT MATCHED THEN INSERT (RoleId, PermissionId) VALUES (s.RoleId, s.PermissionId);
GO
-- >>> seed/0002_locations.sql
-- =============================================================
-- Khu vực mẫu: 3 vùng và các điểm đến du lịch.
-- Chạy lại nhiều lần vẫn an toàn.
-- =============================================================
SET NOCOUNT ON;

MERGE dbo.Locations_vch AS t
USING (VALUES
    (N'Miền Bắc',                 'mien-bac',  1, NULL, NULL, 1),
    (N'Miền Trung và Tây Nguyên', 'mien-trung', 1, NULL, NULL, 2),
    (N'Miền Nam',                 'mien-nam',  1, NULL, NULL, 3)
) AS s (Name, Slug, Type, Latitude, Longitude, SortOrder)
ON t.Slug = s.Slug
WHEN NOT MATCHED THEN
    INSERT (Name, Slug, Type, Latitude, Longitude, SortOrder)
    VALUES (s.Name, s.Slug, s.Type, s.Latitude, s.Longitude, s.SortOrder);

MERGE dbo.Locations_vch AS t
USING (
    SELECT d.Name, d.Slug, CAST(2 AS TINYINT) AS Type, d.Latitude, d.Longitude, d.SortOrder, p.Id AS ParentId
    FROM (VALUES
        (N'Hà Nội',            'ha-noi',      'mien-bac',   21.028500, 105.854200, 1),
        (N'Sa Pa',             'sa-pa',       'mien-bac',   22.336400, 103.843800, 2),
        (N'Hạ Long',           'ha-long',     'mien-bac',   20.910100, 107.183900, 3),
        (N'Ninh Bình',         'ninh-binh',   'mien-bac',   20.250600, 105.974500, 4),
        (N'Hà Giang',          'ha-giang',    'mien-bac',   22.823300, 104.983600, 5),
        (N'Huế',               'hue',         'mien-trung', 16.463700, 107.590900, 1),
        (N'Đà Nẵng',           'da-nang',     'mien-trung', 16.054400, 108.202200, 2),
        (N'Hội An',            'hoi-an',      'mien-trung', 15.880100, 108.338000, 3),
        (N'Nha Trang',         'nha-trang',   'mien-trung', 12.238800, 109.196700, 4),
        (N'Đà Lạt',            'da-lat',      'mien-trung', 11.940400, 108.458300, 5),
        (N'TP. Hồ Chí Minh',   'tp-ho-chi-minh', 'mien-nam', 10.776900, 106.700900, 1),
        (N'Phú Quốc',          'phu-quoc',    'mien-nam',   10.289900, 103.984000, 2),
        (N'Cần Thơ',           'can-tho',     'mien-nam',   10.045200, 105.746900, 3)
    ) AS d (Name, Slug, ParentSlug, Latitude, Longitude, SortOrder)
    JOIN dbo.Locations_vch p ON p.Slug = d.ParentSlug
) AS s
ON t.Slug = s.Slug
WHEN NOT MATCHED THEN
    INSERT (ParentId, Name, Slug, Type, Latitude, Longitude, SortOrder)
    VALUES (s.ParentId, s.Name, s.Slug, s.Type, s.Latitude, s.Longitude, s.SortOrder);
GO
-- >>> seed/0003_sample_places.sql
-- =============================================================
-- Địa điểm, dịch vụ MẪU quanh Đà Lạt để thử tính năng "gần đây".
-- Tên là tên giả, chỉ dùng để phát triển. Xoá file này khi chạy thật.
-- =============================================================
SET NOCOUNT ON;

DECLARE @DaLat INT = (SELECT Id FROM dbo.Locations_vch WHERE Slug = 'da-lat');

IF @DaLat IS NOT NULL
BEGIN
    MERGE dbo.Places_vch AS t
    USING (VALUES
        (CAST(1 AS TINYINT), N'[Mẫu] Khách sạn Đồi Thông',     'mau-khach-san-doi-thong',    N'Khu vực hồ Tuyền Lâm, Đà Lạt', 11.8960, 108.4280, CAST(4 AS TINYINT), 1200000, 2500000),
        (CAST(1 AS TINYINT), N'[Mẫu] Resort Mặt Hồ',           'mau-resort-mat-ho',          N'Khu vực hồ Tuyền Lâm, Đà Lạt', 11.8905, 108.4190, CAST(5 AS TINYINT), 3500000, 7000000),
        (CAST(1 AS TINYINT), N'[Mẫu] Homestay Sương Mai',      'mau-homestay-suong-mai',     N'Trung tâm Đà Lạt',             11.9420, 108.4380, NULL,               450000,  800000),
        (CAST(2 AS TINYINT), N'[Mẫu] Quán Lẩu Gà Lá É',        'mau-quan-lau-ga-la-e',       N'Trung tâm Đà Lạt',             11.9395, 108.4420, NULL,               150000,  300000),
        (CAST(2 AS TINYINT), N'[Mẫu] Cà phê Bên Hồ',           'mau-ca-phe-ben-ho',          N'Khu vực hồ Tuyền Lâm, Đà Lạt', 11.8940, 108.4250, NULL,               40000,   90000),
        (CAST(3 AS TINYINT), N'[Mẫu] Tour chèo SUP hồ Tuyền Lâm', 'mau-tour-cheo-sup-tuyen-lam', N'Bến thuyền hồ Tuyền Lâm',  11.8930, 108.4235, NULL,               350000,  500000)
    ) AS s (Type, Name, Slug, Address, Lat, Lng, StarRating, PriceFrom, PriceTo)
    ON t.Slug = s.Slug
    WHEN NOT MATCHED THEN
        INSERT (Type, Name, Slug, Address, LocationId, GeoPoint, StarRating, PriceFrom, PriceTo)
        VALUES (s.Type, s.Name, s.Slug, s.Address, @DaLat, geography::Point(s.Lat, s.Lng, 4326), s.StarRating, s.PriceFrom, s.PriceTo);
END
GO
-- >>> seed/0004_categories.sql
INSERT dbo.Categories_vch (Name, Slug, Description, SortOrder)
SELECT s.Name, s.Slug, s.Description, s.SortOrder
FROM (VALUES
    (N'Điểm đến', 'diem-den', N'Từ những miền đất quen đến các điểm dừng chân ít người biết.', 10),
    (N'Ẩm thực', 'am-thuc', N'Những câu chuyện về món ăn, người nấu và hương vị địa phương.', 20),
    (N'Trải nghiệm', 'trai-nghiem', N'Những cách mới để khám phá thiên nhiên, văn hóa và con người.', 30),
    (N'Cẩm nang', 'cam-nang', N'Lịch trình, cách di chuyển và kinh nghiệm chuẩn bị cho chuyến đi.', 40),
    (N'Ở đâu', 'o-dau', N'Gợi ý lưu trú và những chốn nghỉ chân đáng nhớ.', 50)
) AS s (Name, Slug, Description, SortOrder)
WHERE NOT EXISTS (SELECT 1 FROM dbo.Categories_vch c WHERE c.Slug = s.Slug);
GO
-- >>> seed/0005_review_categories.sql
INSERT dbo.Categories_vch (Name, Slug, Description, SortOrder, IsReviewCategory)
SELECT s.Name, s.Slug, s.Description, s.SortOrder, 1
FROM (VALUES
    (N'Công nghệ', 'cong-nghe', N'Thiết bị và phụ kiện cho công việc, học tập và giải trí.', 10),
    (N'Gia dụng', 'gia-dung', N'Đồ dùng hữu ích cho căn bếp và không gian sống.', 20),
    (N'Làm đẹp', 'lam-dep', N'Sản phẩm chăm sóc cá nhân và làm đẹp.', 30),
    (N'Đời sống', 'doi-song', N'Đồ dùng thường ngày và những món đáng cân nhắc.', 40)
) AS s (Name, Slug, Description, SortOrder)
WHERE NOT EXISTS (SELECT 1 FROM dbo.Categories_vch c WHERE c.Slug = s.Slug);
GO
