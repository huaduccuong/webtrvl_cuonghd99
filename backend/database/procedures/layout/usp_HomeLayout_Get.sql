CREATE OR ALTER PROCEDURE dbo.usp_HomeLayout_Get
AS
BEGIN
    SET NOCOUNT ON;
    SELECT SectionsJson, Revision FROM dbo.HomeLayouts_vch WHERE Id = 1;
END
