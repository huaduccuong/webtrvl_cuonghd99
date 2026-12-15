-- Lấy tài khoản theo email để đăng nhập (có PasswordHash cho C# so khớp).
CREATE OR ALTER PROCEDURE dbo.usp_User_GetByEmail
    @Email NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Id, Email, PasswordHash, DisplayName, AvatarUrl, IsActive
    FROM dbo.Users_vch
    WHERE Email = @Email;
END
