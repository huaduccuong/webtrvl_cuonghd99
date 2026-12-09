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
IF OBJECT_ID(N'dbo.SchemaVersions', N'U') IS NULL
    CREATE TABLE dbo.SchemaVersions (
        ScriptName NVARCHAR(255) NOT NULL CONSTRAINT PK_SchemaVersions PRIMARY KEY,
        AppliedAt  DATETIME2(3)  NOT NULL CONSTRAINT DF_SchemaVersions_AppliedAt DEFAULT (SYSUTCDATETIME())
    );
GO
-- >>> migrations/0001_create_tables.sql
IF NOT EXISTS (SELECT 1 FROM dbo.SchemaVersions WHERE ScriptName = N'migrations/0001_create_tables.sql')
BEGIN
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
    INSERT dbo.SchemaVersions (ScriptName) VALUES (N'migrations/0001_create_tables.sql');
END
GO
-- >>> procedures/articles/usp_Article_GetBySlug.sql
-- Chi tiết bài viết cho trang công khai. Trả về 3 bảng kết quả:
--   1. Bài viết   2. Khách sạn, dịch vụ gắn với bài   3. Thẻ
-- Luôn trả đủ 3 bảng (rỗng nếu không thấy bài) để C# đọc ổn định.
CREATE OR ALTER PROCEDURE dbo.usp_Article_GetBySlug
    @Slug         VARCHAR(200),
    @IncludeDraft BIT = 0,
    @CountView    BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Id BIGINT;
    SELECT @Id = Id
    FROM dbo.Articles
    WHERE Slug = @Slug AND (@IncludeDraft = 1 OR Status = 1);

    IF @Id IS NOT NULL AND @CountView = 1
        UPDATE dbo.Articles SET ViewCount = ViewCount + 1 WHERE Id = @Id;

    -- 1. Bài viết
    SELECT
        a.Id, a.Slug, a.Title, a.Summary, a.ContentJson, a.CoverImageUrl, a.Status, a.Version,
        a.PublishedAt, a.LastUpdatedAt, a.LastReviewedAt,
        a.RatingAvg, a.RatingCount, a.CommentCount, a.ViewCount,
        a.GeoPoint.Lat AS Latitude, a.GeoPoint.Long AS Longitude,
        l.Id AS LocationId, l.Name AS LocationName, l.Slug AS LocationSlug,
        u.DisplayName AS AuthorName
    FROM dbo.Articles a
    JOIN dbo.Locations l ON l.Id = a.LocationId
    JOIN dbo.Users u     ON u.Id = a.AuthorId
    WHERE a.Id = @Id;

    -- 2. Khách sạn, dịch vụ gắn với bài
    SELECT
        p.Id, p.Type, p.Name, p.Slug, p.Address, p.StarRating, p.PriceFrom, p.PriceTo, p.BookingUrl,
        ap.Relation, ap.DistanceKm, ap.Note
    FROM dbo.ArticlePlaces ap
    JOIN dbo.Places p ON p.Id = ap.PlaceId
    WHERE ap.ArticleId = @Id AND p.IsActive = 1
    ORDER BY ap.Position, ap.DistanceKm;

    -- 3. Thẻ
    SELECT t.Name, t.Slug
    FROM dbo.ArticleTags at
    JOIN dbo.Tags t ON t.Id = at.TagId
    WHERE at.ArticleId = @Id
    ORDER BY t.Name;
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
        a.Id, a.Slug, a.Title, a.Summary, a.ContentJson, a.CoverImageUrl,
        a.LocationId, a.GeoPoint.Lat AS Latitude, a.GeoPoint.Long AS Longitude,
        a.Status, a.Version, a.PublishedAt, a.LastUpdatedAt, a.RowVer
    FROM dbo.Articles a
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
    FROM dbo.ArticleRevisions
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
    @LocationId    INT,
    @Latitude      FLOAT          = NULL,
    @Longitude     FLOAT          = NULL,
    @EditorId      BIGINT,
    @ChangeNote    NVARCHAR(500)  = NULL,
    @IsPublicNote  BIT            = 0,
    @RowVer        BINARY(8)      = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF ISJSON(@ContentJson) <> 1
        THROW 50400, N'Nội dung bài viết không đúng định dạng JSON', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Locations WHERE Id = @LocationId)
        THROW 50400, N'Khu vực không tồn tại', 1;

    IF EXISTS (SELECT 1 FROM dbo.Articles WHERE Slug = @Slug AND (@Id IS NULL OR Id <> @Id))
        THROW 50409, N'Đường dẫn (slug) này đã được dùng cho bài khác', 1;

    IF @Id IS NOT NULL AND @RowVer IS NULL
        THROW 50400, N'Thiếu RowVer khi sửa bài viết', 1;

    DECLARE @Geo GEOGRAPHY = NULL;
    IF @Latitude IS NOT NULL AND @Longitude IS NOT NULL
        SET @Geo = geography::Point(@Latitude, @Longitude, 4326);

    DECLARE @Version INT;

    BEGIN TRAN;

    IF @Id IS NULL
    BEGIN
        INSERT dbo.Articles (Slug, Title, TitleUnaccent, Summary, ContentJson, CoverImageUrl, LocationId, GeoPoint, AuthorId)
        VALUES (@Slug, @Title, @TitleUnaccent, @Summary, @ContentJson, @CoverImageUrl, @LocationId, @Geo, @EditorId);

        SET @Id = SCOPE_IDENTITY();
        SET @Version = 1;
    END
    ELSE
    BEGIN
        UPDATE dbo.Articles
        SET Slug          = @Slug,
            Title         = @Title,
            TitleUnaccent = @TitleUnaccent,
            Summary       = @Summary,
            ContentJson   = @ContentJson,
            CoverImageUrl = @CoverImageUrl,
            LocationId    = @LocationId,
            GeoPoint      = @Geo,
            LastUpdatedAt = SYSUTCDATETIME(),
            @Version      = Version = Version + 1
        WHERE Id = @Id AND RowVer = @RowVer;

        IF @@ROWCOUNT = 0
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.Articles WHERE Id = @Id)
                THROW 50404, N'Bài viết không tồn tại', 1;

            THROW 50409, N'Bài đã có người khác sửa. Hãy tải lại trang trước khi lưu.', 1;
        END
    END

    INSERT dbo.ArticleRevisions (ArticleId, Version, Title, ContentJson, EditorId, ChangeNote, IsPublicNote)
    VALUES (@Id, @Version, @Title, @ContentJson, @EditorId, @ChangeNote, @IsPublicNote);

    COMMIT;

    SELECT Id, Slug, Version, RowVer
    FROM dbo.Articles
    WHERE Id = @Id;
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
    SELECT @Geo = GeoPoint FROM dbo.Articles WHERE Id = @ArticleId;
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

    IF EXISTS (SELECT 1 FROM @Items i WHERE NOT EXISTS (SELECT 1 FROM dbo.Places p WHERE p.Id = i.PlaceId))
        THROW 50400, N'Có địa điểm không tồn tại', 1;

    BEGIN TRAN;
        DELETE dbo.ArticlePlaces WHERE ArticleId = @ArticleId;

        INSERT dbo.ArticlePlaces (ArticleId, PlaceId, Relation, DistanceKm, Note, Position)
        SELECT
            @ArticleId, i.PlaceId, i.Relation,
            CASE WHEN @Geo IS NULL THEN NULL ELSE ROUND(p.GeoPoint.STDistance(@Geo) / 1000.0, 1) END,
            i.Note, i.Position
        FROM @Items i
        JOIN dbo.Places p ON p.Id = i.PlaceId;
    COMMIT;
END
GO
-- >>> procedures/articles/usp_Article_SetStatus.sql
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

    INSERT dbo.RefreshTokens (UserId, TokenHash, ExpiresAt)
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

    UPDATE dbo.RefreshTokens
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
    FROM dbo.RefreshTokens
    WHERE TokenHash = @TokenHash;

    IF @UserId IS NULL
        THROW 50401, N'Phiên đăng nhập không hợp lệ', 1;

    IF @RevokedAt IS NOT NULL
    BEGIN
        IF DATEDIFF(SECOND, @RevokedAt, SYSUTCDATETIME()) > 30
            UPDATE dbo.RefreshTokens
            SET RevokedAt = SYSUTCDATETIME()
            WHERE UserId = @UserId AND RevokedAt IS NULL;

        THROW 50401, N'Phiên đăng nhập đã bị thu hồi, vui lòng đăng nhập lại', 1;
    END

    IF @ExpiresAt < SYSUTCDATETIME()
        THROW 50401, N'Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Id = @UserId AND IsActive = 1)
        THROW 50403, N'Tài khoản đã bị khoá', 1;

    BEGIN TRAN;
        UPDATE dbo.RefreshTokens
        SET RevokedAt = SYSUTCDATETIME(), ReplacedByHash = @NewTokenHash
        WHERE TokenHash = @TokenHash;

        INSERT dbo.RefreshTokens (UserId, TokenHash, ExpiresAt)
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

    IF EXISTS (SELECT 1 FROM dbo.Users WHERE Email = @Email)
        THROW 50409, N'Email này đã được sử dụng', 1;

    DECLARE @RoleId INT = (SELECT Id FROM dbo.Roles WHERE Code = @RoleCode);
    IF @RoleId IS NULL
        THROW 50400, N'Vai trò không hợp lệ', 1;

    DECLARE @UserId BIGINT;

    BEGIN TRAN;
        INSERT dbo.Users (Email, PasswordHash, DisplayName)
        VALUES (@Email, @PasswordHash, @DisplayName);

        SET @UserId = SCOPE_IDENTITY();

        INSERT dbo.UserRoles (UserId, RoleId) VALUES (@UserId, @RoleId);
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
    FROM dbo.Users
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
    FROM dbo.Users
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
    FROM dbo.UserRoles ur
    JOIN dbo.RolePermissions rp ON rp.RoleId = ur.RoleId
    JOIN dbo.Permissions p      ON p.Id = rp.PermissionId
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
    FROM dbo.UserRoles ur
    JOIN dbo.Roles r ON r.Id = ur.RoleId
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

    UPDATE dbo.Users SET LastLoginAt = SYSUTCDATETIME() WHERE Id = @UserId;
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

    IF NOT EXISTS (SELECT 1 FROM dbo.Articles WHERE Id = @ArticleId AND Status = 1)
        THROW 50404, N'Bài viết không tồn tại', 1;

    IF LEN(LTRIM(RTRIM(@Content))) = 0
        THROW 50400, N'Nội dung bình luận không được để trống', 1;

    DECLARE @RootId BIGINT = NULL, @ReplyToUser BIGINT = NULL;

    IF @ParentId IS NOT NULL
    BEGIN
        SELECT @RootId = COALESCE(ParentId, Id), @ReplyToUser = UserId
        FROM dbo.Comments
        WHERE Id = @ParentId AND ArticleId = @ArticleId AND Status = 1;

        IF @RootId IS NULL
            THROW 50404, N'Bình luận cần trả lời không tồn tại', 1;
    END

    DECLARE @Id BIGINT;

    BEGIN TRAN;
        INSERT dbo.Comments (ArticleId, UserId, ParentId, Content)
        VALUES (@ArticleId, @UserId, @RootId, @Content);

        SET @Id = SCOPE_IDENTITY();

        UPDATE dbo.Articles SET CommentCount = CommentCount + 1 WHERE Id = @ArticleId;

        IF @RootId IS NOT NULL
            UPDATE dbo.Comments SET ReplyCount = ReplyCount + 1 WHERE Id = @RootId;

        IF @ReplyToUser IS NOT NULL AND @ReplyToUser <> @UserId
            INSERT dbo.Notifications (UserId, Type, PayloadJson)
            VALUES (@ReplyToUser, 1, CONCAT(N'{"articleId":', @ArticleId, N',"commentId":', @Id, N'}'));
    COMMIT;

    -- Trả về bình luận vừa tạo để frontend hiện ngay
    SELECT
        c.Id, c.ParentId, c.Content, c.Status, c.LikeCount, c.ReplyCount, c.CreatedAt, c.EditedAt,
        u.Id AS UserId, u.DisplayName, u.AvatarUrl,
        CAST(0 AS BIT) AS LikedByMe
    FROM dbo.Comments c
    JOIN dbo.Users u ON u.Id = c.UserId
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
    FROM dbo.Comments
    WHERE Id = @CommentId;

    IF @OwnerId IS NULL OR @Status = 3
        THROW 50404, N'Bình luận không tồn tại', 1;

    IF @OwnerId <> @UserId AND @CanModerate = 0
        THROW 50403, N'Bạn không có quyền xoá bình luận này', 1;

    BEGIN TRAN;
        UPDATE dbo.Comments SET Status = 3 WHERE Id = @CommentId;

        IF @Status = 1
        BEGIN
            UPDATE dbo.Articles SET CommentCount = CommentCount - 1
            WHERE Id = @ArticleId AND CommentCount > 0;

            IF @ParentId IS NOT NULL
                UPDATE dbo.Comments SET ReplyCount = ReplyCount - 1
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
    FROM dbo.Comments c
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
        CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.CommentReactions cr
                               WHERE cr.CommentId = c.Id AND cr.UserId = @ViewerId)
                  THEN 1 ELSE 0 END AS BIT) AS LikedByMe
    FROM dbo.Comments c
    JOIN @Roots r       ON r.Id = c.Id
    JOIN dbo.Users u    ON u.Id = c.UserId
    ORDER BY c.Id DESC;

    -- 2. Câu trả lời
    SELECT
        c.Id, c.ParentId, c.Content, c.Status, c.LikeCount, c.ReplyCount, c.CreatedAt, c.EditedAt,
        u.Id AS UserId, u.DisplayName, u.AvatarUrl,
        CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.CommentReactions cr
                               WHERE cr.CommentId = c.Id AND cr.UserId = @ViewerId)
                  THEN 1 ELSE 0 END AS BIT) AS LikedByMe
    FROM dbo.Comments c
    JOIN @Roots r    ON r.Id = c.ParentId
    JOIN dbo.Users u ON u.Id = c.UserId
    WHERE c.Status = 1
    ORDER BY c.Id ASC;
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

    IF NOT EXISTS (SELECT 1 FROM dbo.Comments WHERE Id = @CommentId AND Status = 1)
        THROW 50404, N'Bình luận không tồn tại', 1;

    DECLARE @Liked BIT;

    BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM dbo.CommentReactions WITH (UPDLOCK, SERIALIZABLE)
                   WHERE CommentId = @CommentId AND UserId = @UserId)
        BEGIN
            DELETE dbo.CommentReactions WHERE CommentId = @CommentId AND UserId = @UserId;
            UPDATE dbo.Comments SET LikeCount = LikeCount - 1 WHERE Id = @CommentId AND LikeCount > 0;
            SET @Liked = 0;
        END
        ELSE
        BEGIN
            INSERT dbo.CommentReactions (CommentId, UserId) VALUES (@CommentId, @UserId);
            UPDATE dbo.Comments SET LikeCount = LikeCount + 1 WHERE Id = @CommentId;
            SET @Liked = 1;
        END
    COMMIT;

    SELECT LikeCount, @Liked AS LikedByMe
    FROM dbo.Comments
    WHERE Id = @CommentId;
END
GO
-- >>> procedures/locations/usp_Location_List.sql
-- Toàn bộ khu vực (vùng và điểm đến); frontend tự dựng thành cây theo ParentId.
CREATE OR ALTER PROCEDURE dbo.usp_Location_List
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Id, ParentId, Name, Slug, Type, Latitude, Longitude
    FROM dbo.Locations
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
    FROM dbo.Places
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
        (SELECT r2.Score FROM dbo.Ratings r2 WHERE r2.ArticleId = a.Id AND r2.UserId = @UserId) AS MyScore,
        ISNULL(SUM(CASE WHEN r.Score = 1 THEN 1 ELSE 0 END), 0) AS Star1,
        ISNULL(SUM(CASE WHEN r.Score = 2 THEN 1 ELSE 0 END), 0) AS Star2,
        ISNULL(SUM(CASE WHEN r.Score = 3 THEN 1 ELSE 0 END), 0) AS Star3,
        ISNULL(SUM(CASE WHEN r.Score = 4 THEN 1 ELSE 0 END), 0) AS Star4,
        ISNULL(SUM(CASE WHEN r.Score = 5 THEN 1 ELSE 0 END), 0) AS Star5
    FROM dbo.Articles a
    LEFT JOIN dbo.Ratings r ON r.ArticleId = a.Id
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

    IF NOT EXISTS (SELECT 1 FROM dbo.Articles WHERE Id = @ArticleId AND Status = 1)
        THROW 50404, N'Bài viết không tồn tại', 1;

    BEGIN TRAN;
        UPDATE dbo.Ratings WITH (UPDLOCK, SERIALIZABLE)
        SET Score = @Score, UpdatedAt = SYSUTCDATETIME()
        WHERE ArticleId = @ArticleId AND UserId = @UserId;

        IF @@ROWCOUNT = 0
            INSERT dbo.Ratings (ArticleId, UserId, Score) VALUES (@ArticleId, @UserId, @Score);

        UPDATE a
        SET RatingCount = s.Cnt,
            RatingAvg   = s.AvgScore
        FROM dbo.Articles a
        CROSS APPLY (
            SELECT COUNT(*) AS Cnt,
                   CAST(ISNULL(AVG(CAST(r.Score AS DECIMAL(5,2))), 0) AS DECIMAL(3,2)) AS AvgScore
            FROM dbo.Ratings r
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
         FROM dbo.RolePermissions rp
         JOIN dbo.Permissions p ON p.Id = rp.PermissionId
         WHERE rp.RoleId = r.Id) AS Permissions
    FROM dbo.Roles r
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
         FROM dbo.UserRoles ur
         JOIN dbo.Roles r ON r.Id = ur.RoleId
         WHERE ur.UserId = u.Id) AS Roles,
        COUNT(*) OVER () AS TotalCount
    FROM dbo.Users u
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

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Id = @UserId)
        THROW 50404, N'Người dùng không tồn tại', 1;

    IF @UserId = @ActorId AND @IsActive = 0
        THROW 50400, N'Không thể tự khoá tài khoản của chính mình', 1;

    BEGIN TRAN;
        UPDATE dbo.Users SET IsActive = @IsActive WHERE Id = @UserId;

        IF @IsActive = 0
            UPDATE dbo.RefreshTokens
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

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Id = @UserId)
        THROW 50404, N'Người dùng không tồn tại', 1;

    DECLARE @Codes TABLE (Code VARCHAR(50) PRIMARY KEY);

    INSERT @Codes (Code)
    SELECT DISTINCT LTRIM(RTRIM(value))
    FROM STRING_SPLIT(@RoleCodes, ',')
    WHERE LTRIM(RTRIM(value)) <> '';

    IF NOT EXISTS (SELECT 1 FROM @Codes)
        THROW 50400, N'Người dùng phải có ít nhất một vai trò', 1;

    IF EXISTS (SELECT 1 FROM @Codes c WHERE NOT EXISTS (SELECT 1 FROM dbo.Roles r WHERE r.Code = c.Code))
        THROW 50400, N'Có vai trò không tồn tại', 1;

    IF @UserId = @ActorId AND NOT EXISTS (SELECT 1 FROM @Codes WHERE Code = 'admin')
        THROW 50400, N'Không thể tự bỏ quyền admin của chính mình', 1;

    BEGIN TRAN;
        DELETE dbo.UserRoles WHERE UserId = @UserId;

        INSERT dbo.UserRoles (UserId, RoleId)
        SELECT @UserId, r.Id
        FROM dbo.Roles r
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

MERGE dbo.Roles AS t
USING (VALUES
    ('user',      N'Người dùng'),
    ('moderator', N'Kiểm duyệt viên'),
    ('editor',    N'Biên tập viên'),
    ('admin',     N'Quản trị viên')
) AS s (Code, Name)
ON t.Code = s.Code
WHEN NOT MATCHED THEN INSERT (Code, Name) VALUES (s.Code, s.Name);

MERGE dbo.Permissions AS t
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
MERGE dbo.RolePermissions AS t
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
    JOIN dbo.Roles r       ON r.Code = m.RoleCode
    JOIN dbo.Permissions p ON p.Code = m.PermissionCode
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

MERGE dbo.Locations AS t
USING (VALUES
    (N'Miền Bắc',                 'mien-bac',  1, NULL, NULL, 1),
    (N'Miền Trung và Tây Nguyên', 'mien-trung', 1, NULL, NULL, 2),
    (N'Miền Nam',                 'mien-nam',  1, NULL, NULL, 3)
) AS s (Name, Slug, Type, Latitude, Longitude, SortOrder)
ON t.Slug = s.Slug
WHEN NOT MATCHED THEN
    INSERT (Name, Slug, Type, Latitude, Longitude, SortOrder)
    VALUES (s.Name, s.Slug, s.Type, s.Latitude, s.Longitude, s.SortOrder);

MERGE dbo.Locations AS t
USING (
    SELECT d.Name, d.Slug, CAST(2 AS TINYINT) AS Type, d.Latitude, d.Longitude, d.SortOrder, p.Id AS ParentId
    FROM (VALUES
        (N'Hà Nội',            'ha-noi',      'mien-bac',   21.028500, 105.854200, 1),
        (N'Sa Pa',             'sa-pa',       'mien-bac',   22.336400, 103.843800, 2),
        (N'Hạ Long',           'ha-long',     'mien-bac',   20.910100, 107.183900, 3),
        (N'Huế',               'hue',         'mien-trung', 16.463700, 107.590900, 1),
        (N'Đà Nẵng',           'da-nang',     'mien-trung', 16.054400, 108.202200, 2),
        (N'Hội An',            'hoi-an',      'mien-trung', 15.880100, 108.338000, 3),
        (N'Nha Trang',         'nha-trang',   'mien-trung', 12.238800, 109.196700, 4),
        (N'Đà Lạt',            'da-lat',      'mien-trung', 11.940400, 108.458300, 5),
        (N'TP. Hồ Chí Minh',   'tp-ho-chi-minh', 'mien-nam', 10.776900, 106.700900, 1),
        (N'Phú Quốc',          'phu-quoc',    'mien-nam',   10.289900, 103.984000, 2),
        (N'Cần Thơ',           'can-tho',     'mien-nam',   10.045200, 105.746900, 3)
    ) AS d (Name, Slug, ParentSlug, Latitude, Longitude, SortOrder)
    JOIN dbo.Locations p ON p.Slug = d.ParentSlug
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

DECLARE @DaLat INT = (SELECT Id FROM dbo.Locations WHERE Slug = 'da-lat');

IF @DaLat IS NOT NULL
BEGIN
    MERGE dbo.Places AS t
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
