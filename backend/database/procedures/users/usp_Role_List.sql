-- Danh sách vai trò kèm các quyền của từng vai trò.
CREATE OR ALTER PROCEDURE dbo.usp_Role_List
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        r.Id, r.Code, r.Name,
        (SELECT STRING_AGG(p.Code, ',') WITHIN GROUP (ORDER BY p.Id)
         FROM dbo.RolePermissions rp
         JOIN dbo.Permissions p ON p.Id = rp.PermissionId
         WHERE rp.RoleId = r.Id) AS Permissions
    FROM dbo.Roles r
    ORDER BY r.Id;
END
