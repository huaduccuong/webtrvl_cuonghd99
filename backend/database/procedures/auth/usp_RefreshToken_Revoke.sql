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
