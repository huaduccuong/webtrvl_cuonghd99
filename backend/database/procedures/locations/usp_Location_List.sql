-- Toàn bộ khu vực (vùng và điểm đến); frontend tự dựng thành cây theo ParentId.
CREATE OR ALTER PROCEDURE dbo.usp_Location_List
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Id, ParentId, Name, Slug, Type, Latitude, Longitude
    FROM dbo.Locations_vch
    ORDER BY Type, SortOrder, Name;
END
