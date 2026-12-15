-- Đổi refresh token cũ lấy token mới (mỗi token chỉ dùng được một lần).
-- Token đã dùng rồi mà bị gửi lại sau 30 giây: coi như bị đánh cắp, thu hồi mọi phiên của người đó.
CREATE OR ALTER PROCEDURE dbo.usp_RefreshToken_Rotate
    @TokenHash    CHAR(64),
    @NewTokenHash CHAR(64),
    @NewExpiresAt DATETIME2(3)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @UserId BIGINT, @ExpiresAt DATETIME2(3), @RevokedAt DATETIME2(3);

    SELECT @UserId = UserId, @ExpiresAt = ExpiresAt, @RevokedAt = RevokedAt
    FROM dbo.RefreshTokens_vch
    WHERE TokenHash = @TokenHash;

    IF @UserId IS NULL
        THROW 50401, N'Phiên đăng nhập không hợp lệ', 1;

    IF @RevokedAt IS NOT NULL
    BEGIN
        IF DATEDIFF(SECOND, @RevokedAt, SYSUTCDATETIME()) > 30
            UPDATE dbo.RefreshTokens_vch
            SET RevokedAt = SYSUTCDATETIME()
            WHERE UserId = @UserId AND RevokedAt IS NULL;

        THROW 50401, N'Phiên đăng nhập đã bị thu hồi, vui lòng đăng nhập lại', 1;
    END

    IF @ExpiresAt < SYSUTCDATETIME()
        THROW 50401, N'Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Users_vch WHERE Id = @UserId AND IsActive = 1)
        THROW 50403, N'Tài khoản đã bị khoá', 1;

    BEGIN TRAN;
        UPDATE dbo.RefreshTokens_vch
        SET RevokedAt = SYSUTCDATETIME(), ReplacedByHash = @NewTokenHash
        WHERE TokenHash = @TokenHash;

        INSERT dbo.RefreshTokens_vch (UserId, TokenHash, ExpiresAt)
        VALUES (@UserId, @NewTokenHash, @NewExpiresAt);
    COMMIT;

    SELECT @UserId AS UserId;
END
