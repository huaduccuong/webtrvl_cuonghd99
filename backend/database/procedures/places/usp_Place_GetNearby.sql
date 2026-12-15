-- Tìm khách sạn, dịch vụ quanh một toạ độ, sắp theo khoảng cách.
-- @Type NULL = mọi loại; 1 khách sạn, 2 nhà hàng, 3 tour, 4 thuê xe, 5 điểm tham quan.
CREATE OR ALTER PROCEDURE dbo.usp_Place_GetNearby
    @Lat      FLOAT,
    @Lng      FLOAT,
    @RadiusKm FLOAT   = 5,
    @Type     TINYINT = NULL,
    @Top      INT     = 20
AS
BEGIN
    SET NOCOUNT ON;

    IF @RadiusKm <= 0 OR @RadiusKm > 100 SET @RadiusKm = 5;
    IF @Top NOT BETWEEN 1 AND 100 SET @Top = 20;

    DECLARE @P GEOGRAPHY = geography::Point(@Lat, @Lng, 4326);

    SELECT TOP (@Top)
        Id, Type, Name, Slug, Address, StarRating, PriceFrom, PriceTo, BookingUrl,
        GeoPoint.Lat AS Latitude, GeoPoint.Long AS Longitude,
        ROUND(GeoPoint.STDistance(@P) / 1000.0, 1) AS DistanceKm
    FROM dbo.Places_vch
    WHERE IsActive = 1
      AND (@Type IS NULL OR Type = @Type)
      AND GeoPoint.STDistance(@P) <= @RadiusKm * 1000
    ORDER BY GeoPoint.STDistance(@P);
END
