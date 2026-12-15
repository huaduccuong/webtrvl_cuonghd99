-- Đăng ký tài khoản mới và gán vai trò mặc định.
-- Mật khẩu đã được C# băm trước khi gửi xuống, procedure không bao giờ thấy mật khẩu thô.
CREATE OR ALTER PROCEDURE dbo.usp_User_Create
    @Email        NVARCHAR(256),
    @PasswordHash NVARCHAR(500),
    @DisplayName  NVARCHAR(100),
    @RoleCode     VARCHAR(50) = 'user'
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF EXISTS (SELECT 1 FROM dbo.Users_vch WHERE Email = @Email)
        THROW 50409, N'Email này đã được sử dụng', 1;

    DECLARE @RoleId INT = (SELECT Id FROM dbo.Roles_vch WHERE Code = @RoleCode);
    IF @RoleId IS NULL
        THROW 50400, N'Vai trò không hợp lệ', 1;

    DECLARE @UserId BIGINT;

    BEGIN TRAN;
        INSERT dbo.Users_vch (Email, PasswordHash, DisplayName)
        VALUES (@Email, @PasswordHash, @DisplayName);

        SET @UserId = SCOPE_IDENTITY();

        INSERT dbo.UserRoles_vch (UserId, RoleId) VALUES (@UserId, @RoleId);
    COMMIT;

    SELECT @UserId AS Id;
END
