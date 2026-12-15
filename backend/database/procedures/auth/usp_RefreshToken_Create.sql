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
