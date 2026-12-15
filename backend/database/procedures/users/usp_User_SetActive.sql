-- Khoá hoặc mở khoá tài khoản. Khoá thì thu hồi luôn mọi phiên đăng nhập.
CREATE OR ALTER PROCEDURE dbo.usp_User_SetActive
    @UserId   BIGINT,
    @IsActive BIT,
    @ActorId  BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Users_vch WHERE Id = @UserId)
        THROW 50404, N'Người dùng không tồn tại', 1;

    IF @UserId = @ActorId AND @IsActive = 0
        THROW 50400, N'Không thể tự khoá tài khoản của chính mình', 1;

    BEGIN TRAN;
        UPDATE dbo.Users_vch SET IsActive = @IsActive WHERE Id = @UserId;

        IF @IsActive = 0
            UPDATE dbo.RefreshTokens_vch
            SET RevokedAt = SYSUTCDATETIME()
            WHERE UserId = @UserId AND RevokedAt IS NULL;
    COMMIT;
END
