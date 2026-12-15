-- Ghi lại thời điểm đăng nhập gần nhất.
CREATE OR ALTER PROCEDURE dbo.usp_User_UpdateLastLogin
    @UserId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.Users_vch SET LastLoginAt = SYSUTCDATETIME() WHERE Id = @UserId;
END
