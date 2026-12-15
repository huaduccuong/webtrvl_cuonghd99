CREATE OR ALTER PROCEDURE dbo.usp_HomeLayout_Save
    @SectionsJson NVARCHAR(MAX),
    @Revision INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Saved TABLE (SectionsJson NVARCHAR(MAX), Revision INT);
    UPDATE dbo.HomeLayouts_vch
    SET SectionsJson = @SectionsJson, Revision = Revision + 1
    OUTPUT inserted.SectionsJson, inserted.Revision INTO @Saved
    WHERE Id = 1 AND Revision = @Revision;
    IF @@ROWCOUNT = 0
        THROW 50409, N'Bố cục đã được cập nhật ở phiên khác. Hãy tải lại trang.', 1;
    SELECT SectionsJson, Revision FROM @Saved;
END
