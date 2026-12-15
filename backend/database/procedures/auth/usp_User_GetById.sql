-- Lấy thông tin công khai của một tài khoản (không có PasswordHash).
CREATE OR ALTER PROCEDURE dbo.usp_User_GetById
    @UserId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Id, Email, DisplayName, AvatarUrl, IsActive, CreatedAt, LastLoginAt
    FROM dbo.Users_vch
    WHERE Id = @UserId;
END
