-- =============================================================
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
CREATE INDEX IX_Notifications_User ON dbo.Notifications (UserId, ReadAt, CreatedAt DESC);
