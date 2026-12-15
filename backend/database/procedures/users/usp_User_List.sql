-- Danh sách người dùng cho màn quản trị, có tìm kiếm và phân trang.
-- Cột TotalCount lặp lại trên mỗi dòng = tổng số dòng khớp điều kiện.
CREATE OR ALTER PROCEDURE dbo.usp_User_List
    @Search   NVARCHAR(256) = NULL,
    @Page     INT = 1,
    @PageSize INT = 20
AS
BEGIN
    SET NOCOUNT ON;

    IF @Page < 1 SET @Page = 1;
    IF @PageSize NOT BETWEEN 1 AND 100 SET @PageSize = 20;
    IF @Search = N'' SET @Search = NULL;

    SELECT
        u.Id, u.Email, u.DisplayName, u.IsActive, u.CreatedAt, u.LastLoginAt,
        (SELECT STRING_AGG(r.Code, ',') WITHIN GROUP (ORDER BY r.Id)
         FROM dbo.UserRoles_vch ur
         JOIN dbo.Roles_vch r ON r.Id = ur.RoleId
         WHERE ur.UserId = u.Id) AS Roles,
        COUNT(*) OVER () AS TotalCount
    FROM dbo.Users_vch u
    WHERE @Search IS NULL
       OR u.Email LIKE N'%' + @Search + N'%'
       OR u.DisplayName LIKE N'%' + @Search + N'%'
    ORDER BY u.Id DESC
    OFFSET (@Page - 1) * @PageSize ROWS
    FETCH NEXT @PageSize ROWS ONLY;
END
