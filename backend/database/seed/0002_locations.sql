-- =============================================================
-- Khu vực mẫu: 3 vùng và các điểm đến du lịch.
-- Chạy lại nhiều lần vẫn an toàn.
-- =============================================================
SET NOCOUNT ON;

MERGE dbo.Locations_vch AS t
USING (VALUES
    (N'Miền Bắc',                 'mien-bac',  1, NULL, NULL, 1),
    (N'Miền Trung và Tây Nguyên', 'mien-trung', 1, NULL, NULL, 2),
    (N'Miền Nam',                 'mien-nam',  1, NULL, NULL, 3)
) AS s (Name, Slug, Type, Latitude, Longitude, SortOrder)
ON t.Slug = s.Slug
WHEN NOT MATCHED THEN
    INSERT (Name, Slug, Type, Latitude, Longitude, SortOrder)
    VALUES (s.Name, s.Slug, s.Type, s.Latitude, s.Longitude, s.SortOrder);

MERGE dbo.Locations_vch AS t
USING (
    SELECT d.Name, d.Slug, CAST(2 AS TINYINT) AS Type, d.Latitude, d.Longitude, d.SortOrder, p.Id AS ParentId
    FROM (VALUES
        (N'Hà Nội',            'ha-noi',      'mien-bac',   21.028500, 105.854200, 1),
        (N'Sa Pa',             'sa-pa',       'mien-bac',   22.336400, 103.843800, 2),
        (N'Hạ Long',           'ha-long',     'mien-bac',   20.910100, 107.183900, 3),
        (N'Ninh Bình',         'ninh-binh',   'mien-bac',   20.250600, 105.974500, 4),
        (N'Hà Giang',          'ha-giang',    'mien-bac',   22.823300, 104.983600, 5),
        (N'Huế',               'hue',         'mien-trung', 16.463700, 107.590900, 1),
        (N'Đà Nẵng',           'da-nang',     'mien-trung', 16.054400, 108.202200, 2),
        (N'Hội An',            'hoi-an',      'mien-trung', 15.880100, 108.338000, 3),
        (N'Nha Trang',         'nha-trang',   'mien-trung', 12.238800, 109.196700, 4),
        (N'Đà Lạt',            'da-lat',      'mien-trung', 11.940400, 108.458300, 5),
        (N'TP. Hồ Chí Minh',   'tp-ho-chi-minh', 'mien-nam', 10.776900, 106.700900, 1),
        (N'Phú Quốc',          'phu-quoc',    'mien-nam',   10.289900, 103.984000, 2),
        (N'Cần Thơ',           'can-tho',     'mien-nam',   10.045200, 105.746900, 3)
    ) AS d (Name, Slug, ParentSlug, Latitude, Longitude, SortOrder)
    JOIN dbo.Locations_vch p ON p.Slug = d.ParentSlug
) AS s
ON t.Slug = s.Slug
WHEN NOT MATCHED THEN
    INSERT (ParentId, Name, Slug, Type, Latitude, Longitude, SortOrder)
    VALUES (s.ParentId, s.Name, s.Slug, s.Type, s.Latitude, s.Longitude, s.SortOrder);
