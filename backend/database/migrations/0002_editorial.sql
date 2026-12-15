ALTER TABLE dbo.Categories ADD
    Description NVARCHAR(300) NULL,
    SortOrder INT NOT NULL CONSTRAINT DF_Categories_SortOrder DEFAULT (100),
    IsActive BIT NOT NULL CONSTRAINT DF_Categories_IsActive DEFAULT (1);

ALTER TABLE dbo.Articles ADD
    IsFeatured BIT NOT NULL CONSTRAINT DF_Articles_IsFeatured DEFAULT (0),
    EditVersion BIGINT NOT NULL CONSTRAINT DF_Articles_EditVersion DEFAULT (1);

CREATE INDEX IX_Articles_Editorial ON dbo.Articles (Status, IsFeatured DESC, PublishedAt DESC, Id DESC);
CREATE INDEX IX_Articles_Category ON dbo.Articles (CategoryId, Status, PublishedAt DESC, Id DESC);
