-- Danh sách mã vai trò của một người dùng.
CREATE OR ALTER PROCEDURE dbo.usp_User_GetRoles
    @UserId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT r.Code
    FROM dbo.UserRoles_vch ur
    JOIN dbo.Roles_vch r ON r.Id = ur.RoleId
    WHERE ur.UserId = @UserId
    ORDER BY r.Id;
END
