-- =============================================================
-- Địa điểm, dịch vụ MẪU quanh Đà Lạt để thử tính năng "gần đây".
-- Tên là tên giả, chỉ dùng để phát triển. Xoá file này khi chạy thật.
-- =============================================================
SET NOCOUNT ON;

DECLARE @DaLat INT = (SELECT Id FROM dbo.Locations_vch WHERE Slug = 'da-lat');

IF @DaLat IS NOT NULL
BEGIN
    MERGE dbo.Places_vch AS t
    USING (VALUES
        (CAST(1 AS TINYINT), N'[Mẫu] Khách sạn Đồi Thông',     'mau-khach-san-doi-thong',    N'Khu vực hồ Tuyền Lâm, Đà Lạt', 11.8960, 108.4280, CAST(4 AS TINYINT), 1200000, 2500000),
        (CAST(1 AS TINYINT), N'[Mẫu] Resort Mặt Hồ',           'mau-resort-mat-ho',          N'Khu vực hồ Tuyền Lâm, Đà Lạt', 11.8905, 108.4190, CAST(5 AS TINYINT), 3500000, 7000000),
        (CAST(1 AS TINYINT), N'[Mẫu] Homestay Sương Mai',      'mau-homestay-suong-mai',     N'Trung tâm Đà Lạt',             11.9420, 108.4380, NULL,               450000,  800000),
        (CAST(2 AS TINYINT), N'[Mẫu] Quán Lẩu Gà Lá É',        'mau-quan-lau-ga-la-e',       N'Trung tâm Đà Lạt',             11.9395, 108.4420, NULL,               150000,  300000),
        (CAST(2 AS TINYINT), N'[Mẫu] Cà phê Bên Hồ',           'mau-ca-phe-ben-ho',          N'Khu vực hồ Tuyền Lâm, Đà Lạt', 11.8940, 108.4250, NULL,               40000,   90000),
        (CAST(3 AS TINYINT), N'[Mẫu] Tour chèo SUP hồ Tuyền Lâm', 'mau-tour-cheo-sup-tuyen-lam', N'Bến thuyền hồ Tuyền Lâm',  11.8930, 108.4235, NULL,               350000,  500000)
    ) AS s (Type, Name, Slug, Address, Lat, Lng, StarRating, PriceFrom, PriceTo)
    ON t.Slug = s.Slug
    WHEN NOT MATCHED THEN
        INSERT (Type, Name, Slug, Address, LocationId, GeoPoint, StarRating, PriceFrom, PriceTo)
        VALUES (s.Type, s.Name, s.Slug, s.Address, @DaLat, geography::Point(s.Lat, s.Lng, 4326), s.StarRating, s.PriceFrom, s.PriceTo);
END
