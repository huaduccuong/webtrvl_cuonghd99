CREATE TABLE dbo.ArticleTranslations (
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
);
