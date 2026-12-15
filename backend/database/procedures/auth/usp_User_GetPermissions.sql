-- Danh sách mã quyền của một người dùng (gộp từ mọi vai trò của họ).
CREATE OR ALTER PROCEDURE dbo.usp_User_GetPermissions
    @UserId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT DISTINCT p.Code
    FROM dbo.UserRoles_vch ur
    JOIN dbo.RolePermissions_vch rp ON rp.RoleId = ur.RoleId
    JOIN dbo.Permissions_vch p      ON p.Id = rp.PermissionId
    WHERE ur.UserId = @UserId;
END
