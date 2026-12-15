CREATE OR ALTER PROCEDURE dbo.usp_Category_Save
    @Id INT = NULL,
    @Name NVARCHAR(100),
    @Slug VARCHAR(100),
    @Description NVARCHAR(300) = NULL,
    @SortOrder INT,
    @IsActive BIT,
    @IsReviewCategory BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        IF @Id IS NULL
            INSERT dbo.Categories_vch (Name, Slug, Description, SortOrder, IsActive, IsReviewCategory)
            OUTPUT inserted.Id, inserted.Name, inserted.Slug, inserted.Description, inserted.SortOrder, inserted.IsActive, inserted.IsReviewCategory
            VALUES (@Name, @Slug, @Description, @SortOrder, @IsActive, COALESCE(@IsReviewCategory, 0));
        ELSE
        BEGIN
            -- Giữ nguyên slug khi đổi tên để đường dẫn đã chia sẻ tiếp tục hoạt động.
            UPDATE dbo.Categories_vch
            SET Name = @Name, Description = @Description, SortOrder = @SortOrder, IsActive = @IsActive,
                IsReviewCategory = COALESCE(@IsReviewCategory, IsReviewCategory)
            OUTPUT inserted.Id, inserted.Name, inserted.Slug, inserted.Description, inserted.SortOrder, inserted.IsActive, inserted.IsReviewCategory
            WHERE Id = @Id;
            IF @@ROWCOUNT = 0
                THROW 50404, N'Không tìm thấy chuyên mục', 1;
        END
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 50409, N'Đường dẫn chuyên mục đã được sử dụng', 1;
        THROW;
    END CATCH;
END
