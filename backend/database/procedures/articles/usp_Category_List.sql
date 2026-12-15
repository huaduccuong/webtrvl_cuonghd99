CREATE OR ALTER PROCEDURE dbo.usp_Category_List
    @IncludeInactive BIT = 0,
    @Slug VARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Name, Slug, Description, SortOrder, IsActive, IsReviewCategory
    FROM dbo.Categories_vch
    WHERE (@IncludeInactive = 1 OR IsActive = 1) AND (@Slug IS NULL OR Slug = @Slug)
    ORDER BY SortOrder, Id;
END
