CREATE TABLE dbo.TikTokCollection_vch (
    CategoryId INT NOT NULL,
    ProductKey NVARCHAR(250) NOT NULL,
    ProductJson NVARCHAR(MAX) NOT NULL CHECK (ISJSON(ProductJson) = 1),
    SavedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT PK_TikTokCollection PRIMARY KEY (CategoryId, ProductKey),
    CONSTRAINT FK_TikTokCollection_Category FOREIGN KEY (CategoryId) REFERENCES dbo.Categories_vch(Id)
);
GO
CREATE OR ALTER PROCEDURE dbo.TikTokCollection_List @CategoryId INT
AS
SELECT ProductJson FROM dbo.TikTokCollection_vch WHERE CategoryId = @CategoryId ORDER BY SavedAt DESC;
GO
CREATE OR ALTER PROCEDURE dbo.TikTokCollection_Save @CategoryId INT, @ProductKey NVARCHAR(250), @ProductJson NVARCHAR(MAX)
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
END;
GO
CREATE OR ALTER PROCEDURE dbo.TikTokCollection_Remove @CategoryId INT, @ProductKey NVARCHAR(250)
AS
DELETE dbo.TikTokCollection_vch WHERE CategoryId = @CategoryId AND ProductKey = @ProductKey;
