INSERT dbo.Categories_vch (Name, Slug, Description, SortOrder, IsReviewCategory)
SELECT s.Name, s.Slug, s.Description, s.SortOrder, 1
FROM (VALUES
    (N'Công nghệ', 'cong-nghe', N'Thiết bị và phụ kiện cho công việc, học tập và giải trí.', 10),
    (N'Gia dụng', 'gia-dung', N'Đồ dùng hữu ích cho căn bếp và không gian sống.', 20),
    (N'Làm đẹp', 'lam-dep', N'Sản phẩm chăm sóc cá nhân và làm đẹp.', 30),
    (N'Đời sống', 'doi-song', N'Đồ dùng thường ngày và những món đáng cân nhắc.', 40)
) AS s (Name, Slug, Description, SortOrder)
WHERE NOT EXISTS (SELECT 1 FROM dbo.Categories_vch c WHERE c.Slug = s.Slug);
