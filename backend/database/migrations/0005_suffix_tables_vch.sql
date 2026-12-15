-- Giữ nguyên dữ liệu, khóa ngoại và chỉ mục khi đổi tên bảng.
DECLARE @Tables TABLE (Name sysname PRIMARY KEY);
INSERT @Tables (Name) VALUES
    (N'Users'),
    (N'RefreshTokens'),
    (N'Roles'),
    (N'Permissions'),
    (N'RolePermissions'),
    (N'UserRoles'),
    (N'Locations'),
    (N'Media'),
    (N'Categories'),
    (N'Tags'),
    (N'Articles'),
    (N'ArticleTags'),
    (N'ArticleRevisions'),
    (N'ArticleMedia'),
    (N'Places'),
    (N'ArticlePlaces'),
    (N'Ratings'),
    (N'Comments'),
    (N'CommentReactions'),
    (N'Bookmarks'),
    (N'Reports'),
    (N'Notifications'),
    (N'ArticleTranslations');

DECLARE @Name sysname, @OldName nvarchar(517), @NewName sysname;
DECLARE tables_to_rename CURSOR LOCAL FAST_FORWARD FOR SELECT Name FROM @Tables;
OPEN tables_to_rename;
FETCH NEXT FROM tables_to_rename INTO @Name;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @OldName = N'dbo.' + QUOTENAME(@Name);
    SET @NewName = @Name + N'_vch';

    IF OBJECT_ID(@OldName, N'U') IS NULL OR OBJECT_ID(N'dbo.' + QUOTENAME(@NewName)) IS NOT NULL
        THROW 50000, N'Trạng thái bảng không khớp trước migration đổi tên.', 1;

    EXEC sys.sp_rename @objname = @OldName, @newname = @NewName, @objtype = N'OBJECT';
    FETCH NEXT FROM tables_to_rename INTO @Name;
END;
CLOSE tables_to_rename;
DEALLOCATE tables_to_rename;
