-- Gán lại toàn bộ vai trò cho một người dùng.
-- @RoleCodes: danh sách mã cách nhau bởi dấu phẩy, ví dụ 'user,editor'.
CREATE OR ALTER PROCEDURE dbo.usp_User_SetRoles
    @UserId    BIGINT,
    @RoleCodes NVARCHAR(500),
    @ActorId   BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Users_vch WHERE Id = @UserId)
        THROW 50404, N'Người dùng không tồn tại', 1;

    DECLARE @Codes TABLE (Code VARCHAR(50) PRIMARY KEY);

    INSERT @Codes (Code)
    SELECT DISTINCT LTRIM(RTRIM(value))
    FROM STRING_SPLIT(@RoleCodes, ',')
    WHERE LTRIM(RTRIM(value)) <> '';

    IF NOT EXISTS (SELECT 1 FROM @Codes)
        THROW 50400, N'Người dùng phải có ít nhất một vai trò', 1;

    IF EXISTS (SELECT 1 FROM @Codes c WHERE NOT EXISTS (SELECT 1 FROM dbo.Roles_vch r WHERE r.Code = c.Code))
        THROW 50400, N'Có vai trò không tồn tại', 1;

    IF @UserId = @ActorId AND NOT EXISTS (SELECT 1 FROM @Codes WHERE Code = 'admin')
        THROW 50400, N'Không thể tự bỏ quyền admin của chính mình', 1;

    BEGIN TRAN;
        DELETE dbo.UserRoles_vch WHERE UserId = @UserId;

        INSERT dbo.UserRoles_vch (UserId, RoleId)
        SELECT @UserId, r.Id
        FROM dbo.Roles_vch r
        JOIN @Codes c ON c.Code = r.Code;
    COMMIT;
END
