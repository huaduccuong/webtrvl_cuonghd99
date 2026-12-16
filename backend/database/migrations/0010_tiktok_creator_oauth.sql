CREATE TABLE dbo.TikTokCreatorOAuth_vch (
    AppKey NVARCHAR(128) NOT NULL PRIMARY KEY,
    StateHash CHAR(64) NOT NULL,
    ExpiresAt DATETIME2 NOT NULL
);

CREATE TABLE dbo.TikTokCreatorTokens_vch (
    AppKey NVARCHAR(128) NOT NULL PRIMARY KEY,
    ProtectedTokens NVARCHAR(MAX) NOT NULL
);
GO
CREATE OR ALTER PROCEDURE dbo.TikTokCreatorOAuth_Start @AppKey NVARCHAR(128), @StateHash CHAR(64)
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
END;
GO
CREATE OR ALTER PROCEDURE dbo.TikTokCreatorOAuth_Consume @AppKey NVARCHAR(128), @StateHash CHAR(64)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE dbo.TikTokCreatorOAuth_vch
        WHERE AppKey = @AppKey AND StateHash = @StateHash AND ExpiresAt > SYSUTCDATETIME();
    SELECT @@ROWCOUNT;
END;
GO
CREATE OR ALTER PROCEDURE dbo.TikTokCreatorTokens_Read @AppKey NVARCHAR(128), @ForUpdate BIT = 0
AS
BEGIN
    IF @ForUpdate = 1
        SELECT ProtectedTokens FROM dbo.TikTokCreatorTokens_vch WITH (UPDLOCK, HOLDLOCK) WHERE AppKey = @AppKey;
    ELSE
        SELECT ProtectedTokens FROM dbo.TikTokCreatorTokens_vch WHERE AppKey = @AppKey;
END;
GO
CREATE OR ALTER PROCEDURE dbo.TikTokCreatorTokens_Save @AppKey NVARCHAR(128), @ProtectedTokens NVARCHAR(MAX)
AS
BEGIN
    SET XACT_ABORT ON;
    BEGIN TRAN;
    UPDATE dbo.TikTokCreatorTokens_vch WITH (UPDLOCK, SERIALIZABLE)
        SET ProtectedTokens = @ProtectedTokens WHERE AppKey = @AppKey;
    IF @@ROWCOUNT = 0
        INSERT dbo.TikTokCreatorTokens_vch (AppKey, ProtectedTokens) VALUES (@AppKey, @ProtectedTokens);
    COMMIT;
END;
