INSERT dbo.Categories_vch (Name, Slug, Description, SortOrder)
SELECT s.Name, s.Slug, s.Description, s.SortOrder
FROM (VALUES
    (N'Điểm đến', 'diem-den', N'Từ những miền đất quen đến các điểm dừng chân ít người biết.', 10),
    (N'Ẩm thực', 'am-thuc', N'Những câu chuyện về món ăn, người nấu và hương vị địa phương.', 20),
    (N'Trải nghiệm', 'trai-nghiem', N'Những cách mới để khám phá thiên nhiên, văn hóa và con người.', 30),
    (N'Cẩm nang', 'cam-nang', N'Lịch trình, cách di chuyển và kinh nghiệm chuẩn bị cho chuyến đi.', 40),
    (N'Ở đâu', 'o-dau', N'Gợi ý lưu trú và những chốn nghỉ chân đáng nhớ.', 50)
) AS s (Name, Slug, Description, SortOrder)
WHERE NOT EXISTS (SELECT 1 FROM dbo.Categories_vch c WHERE c.Slug = s.Slug);
