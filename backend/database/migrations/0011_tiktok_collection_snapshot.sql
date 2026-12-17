CREATE OR ALTER PROCEDURE dbo.TikTokCollection_Save
    @CategoryId INT, @ProductKey NVARCHAR(250), @ProductJson NVARCHAR(MAX)
AS
BEGIN
    SET XACT_ABORT ON;
    BEGIN TRAN;
    UPDATE dbo.TikTokCollection_vch WITH (UPDLOCK, SERIALIZABLE)
        SET ProductJson = CASE
            WHEN JSON_QUERY(@ProductJson, '$.Snapshot') IS NULL
                AND JSON_QUERY(ProductJson, '$.Snapshot') IS NOT NULL
            THEN JSON_MODIFY(@ProductJson, '$.Snapshot', JSON_QUERY(ProductJson, '$.Snapshot'))
            ELSE @ProductJson
        END
        WHERE CategoryId = @CategoryId AND ProductKey = @ProductKey;
    IF @@ROWCOUNT = 0
        INSERT dbo.TikTokCollection_vch (CategoryId, ProductKey, ProductJson) VALUES (@CategoryId, @ProductKey, @ProductJson);
    COMMIT;
END;
GO
