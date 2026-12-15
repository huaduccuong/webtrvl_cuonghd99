DROP INDEX IX_Articles_List ON dbo.Articles;
ALTER TABLE dbo.Articles DROP CONSTRAINT FK_Articles_Locations;
ALTER TABLE dbo.Articles ALTER COLUMN LocationId INT NULL;
ALTER TABLE dbo.Articles WITH CHECK ADD CONSTRAINT FK_Articles_Locations
    FOREIGN KEY (LocationId) REFERENCES dbo.Locations(Id);
CREATE INDEX IX_Articles_List ON dbo.Articles (Status, LocationId, PublishedAt DESC);

ALTER TABLE dbo.Articles ADD ReviewJson NVARCHAR(MAX) NULL
    CONSTRAINT CK_Articles_ReviewJson CHECK (ISJSON(ReviewJson) = 1);
ALTER TABLE dbo.ArticleRevisions ADD ReviewJson NVARCHAR(MAX) NULL;
ALTER TABLE dbo.Categories ADD IsReviewCategory BIT NOT NULL
    CONSTRAINT DF_Categories_IsReviewCategory DEFAULT (0);
