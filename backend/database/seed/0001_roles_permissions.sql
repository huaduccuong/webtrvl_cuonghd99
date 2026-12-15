-- =============================================================
-- Vai trò, quyền và bảng gán quyền mặc định.
-- Chạy lại nhiều lần vẫn an toàn (chỉ thêm cái còn thiếu).
-- =============================================================
SET NOCOUNT ON;

MERGE dbo.Roles_vch AS t
USING (VALUES
    ('user',      N'Người dùng'),
    ('moderator', N'Kiểm duyệt viên'),
    ('editor',    N'Biên tập viên'),
    ('admin',     N'Quản trị viên')
) AS s (Code, Name)
ON t.Code = s.Code
WHEN NOT MATCHED THEN INSERT (Code, Name) VALUES (s.Code, s.Name);

MERGE dbo.Permissions_vch AS t
USING (VALUES
    ('article.manage',   N'Tạo, sửa bài viết'),
    ('article.publish',  N'Xuất bản, gỡ bài viết'),
    ('place.manage',     N'Quản lý khách sạn, dịch vụ'),
    ('comment.moderate', N'Kiểm duyệt bình luận'),
    ('user.manage',      N'Quản lý người dùng, phân quyền')
) AS s (Code, Name)
ON t.Code = s.Code
WHEN NOT MATCHED THEN INSERT (Code, Name) VALUES (s.Code, s.Name);

-- Ma trận vai trò - quyền
MERGE dbo.RolePermissions_vch AS t
USING (
    SELECT r.Id AS RoleId, p.Id AS PermissionId
    FROM (VALUES
        ('moderator', 'comment.moderate'),
        ('editor',    'article.manage'),
        ('editor',    'article.publish'),
        ('editor',    'place.manage'),
        ('admin',     'article.manage'),
        ('admin',     'article.publish'),
        ('admin',     'place.manage'),
        ('admin',     'comment.moderate'),
        ('admin',     'user.manage')
    ) AS m (RoleCode, PermissionCode)
    JOIN dbo.Roles_vch r       ON r.Code = m.RoleCode
    JOIN dbo.Permissions_vch p ON p.Code = m.PermissionCode
) AS s
ON t.RoleId = s.RoleId AND t.PermissionId = s.PermissionId
WHEN NOT MATCHED THEN INSERT (RoleId, PermissionId) VALUES (s.RoleId, s.PermissionId);
