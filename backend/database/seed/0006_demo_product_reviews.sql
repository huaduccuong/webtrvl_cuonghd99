-- Bài minh họa đã xuất bản theo yêu cầu. Slug riêng để giữ nguyên bài thật và các chỉnh sửa sau này.
DECLARE @DemoEditor BIGINT;
SELECT TOP (1) @DemoEditor = u.Id
FROM dbo.Users_vch u
JOIN dbo.UserRoles_vch ur ON ur.UserId = u.Id
JOIN dbo.Roles_vch r ON r.Id = ur.RoleId
WHERE u.IsActive = 1 AND r.Code = 'admin'
ORDER BY u.Id;

IF @DemoEditor IS NOT NULL
BEGIN
    DECLARE @Examples TABLE (
        Slug VARCHAR(200), CategorySlug VARCHAR(100), Product NVARCHAR(200), Title NVARCHAR(300),
        Summary NVARCHAR(1000), Pros NVARCHAR(500), Cons NVARCHAR(500), Verdict NVARCHAR(500),
        PhotoId VARCHAR(100), PhotoCredit NVARCHAR(200), PhotoPage NVARCHAR(1000), Featured BIT
    );
    INSERT @Examples VALUES
        ('demo-ban-phim-gon', 'cong-nghe', N'Line 75', N'Bàn phím 75% cho bàn làm việc nhỏ',
         N'Minh họa cách cân nhắc giữa kích thước, phím tắt và tiếng gõ khi chọn bàn phím.',
         N'Bố cục gọn chừa thêm chỗ rê chuột. Hàng phím chức năng vẫn đủ để thao tác nhanh.',
         N'Cần làm quen với vị trí các phím điều hướng. Nên thử tiếng gõ trước khi dùng ở văn phòng.',
         N'Ưu tiên thử bố cục và độ cao phím nếu bạn gõ nhiều giờ mỗi ngày.',
         '1743862558324-64de6d680fbb', N'Huy Phan · Unsplash', N'https://unsplash.com/photos/uWbDlEjGfE4', 1),
        ('demo-ca-phe-pha-tay', 'gia-dung', N'Drip 02', N'Bắt đầu pha cà phê thủ công với một chiếc phễu',
         N'Minh họa một bộ pha cơ bản cho góc cà phê tại nhà và những thao tác cần tập trước.',
         N'Bộ dụng cụ ít chi tiết, dễ cất. Người pha có thể thử nhiều cách rót và ghi lại kết quả.',
         N'Nên dự trù giấy lọc đúng cỡ. Kết quả dễ thay đổi nếu dùng lượng nước hoặc cỡ xay khác nhau.',
         N'Phù hợp với một góc pha nhỏ nếu bạn thích tự điều chỉnh công thức.',
         '1741908494446-23d1550a1bca', N'William Figueroa · Unsplash', N'https://unsplash.com/photos/PIRNODAC1WA', 1),
        ('demo-tui-cham-soc', 'lam-dep', N'Pocket Care', N'Xếp đồ chăm sóc cá nhân cho chuyến đi ngắn',
         N'Minh họa cách chọn bao bì dễ mang và chia đồ theo các bước sử dụng.',
         N'Chai nhỏ giúp giảm đồ mang theo. Bao bì dễ nhận diện giúp tìm nhanh trong túi.',
         N'Nên kiểm tra nắp và nhãn trước khi mang đi. Sắp xếp sao cho chai dễ rò rỉ nằm trong ngăn riêng.',
         N'Lập danh sách theo những món bạn thực sự dùng hằng ngày rồi chọn dung tích phù hợp.',
         '1738721796968-bc0c4a55960d', N'Tuan Nguyen · Unsplash', N'https://unsplash.com/photos/C5M8S9WuSjE', 1),
        ('demo-binh-nuoc-ban-lam-viec', 'doi-song', N'Desk Bottle', N'Chọn bình nước cho bàn làm việc',
         N'Minh họa các điểm thực tế nên kiểm tra, từ độ vừa tay tới khả năng tháo nắp để rửa.',
         N'Dáng thon giúp tiết kiệm chỗ. Miệng mở rộng dễ đổ nước và đưa cọ vào vệ sinh.',
         N'Nên thử mở nắp bằng một tay và đo chiều cao nếu thường cất bình trong ngăn thấp.',
         N'Kiểm tra kích thước và các chi tiết vệ sinh trước khi quyết định mẫu.',
         '1755436612558-7bf6831716c5', N'Ảnh góc làm việc · Unsplash', N'https://unsplash.com/photos/PR2PkoORG-4', 0),
        ('demo-ke-cham-soc-nho', 'lam-dep', N'Routine Tray', N'Giữ góc chăm sóc cá nhân gọn với một khay nhỏ',
         N'Minh họa cách chọn kích thước và bề mặt khay để xếp sản phẩm thường dùng.',
         N'Các món sử dụng thường xuyên được gom về một chỗ. Bề mặt phẳng dễ lau sau khi dùng.',
         N'Khay nông không cố định được chai cao. Nên đo chiều sâu kệ trước khi chọn.',
         N'Một chiếc khay vừa chỗ đặt sẽ hữu ích hơn việc cố xếp toàn bộ sản phẩm lên cùng một mặt.',
         '1718490953028-021d352b14fd', N'Ela De Pure · Unsplash', N'https://unsplash.com/photos/BKlMCsx6Lmc', 0),
        ('demo-binh-pha-thuy-tinh', 'gia-dung', N'Glass Server', N'Bình pha cà phê thủy tinh có dễ dùng hằng ngày?',
         N'Minh họa những chi tiết nên quan sát khi chọn bình rót cho góc bếp nhỏ.',
         N'Thành trong suốt giúp nhìn lượng nước. Miệng rót rộng thuận tiện khi tráng rửa.',
         N'Kiểm tra phần tay cầm và hướng dẫn vệ sinh. Cần có chỗ cất để hạn chế va đập.',
         N'Thử cầm và rót trước khi chọn nếu ưu tiên sự thoải mái khi dùng thường xuyên.',
         '1783206695068-abca15414cca', N'Madeline Liu · Unsplash', N'https://unsplash.com/photos/etL0cJaacYo', 0);

    DECLARE @Slug VARCHAR(200), @Product NVARCHAR(200), @Title NVARCHAR(300), @Summary NVARCHAR(1000),
            @Pros NVARCHAR(500), @Cons NVARCHAR(500), @Verdict NVARCHAR(500), @PhotoId VARCHAR(100),
            @Credit NVARCHAR(200), @PhotoPage NVARCHAR(1000), @Featured BIT, @CategoryId INT;
    DECLARE @Cover NVARCHAR(1000), @Review NVARCHAR(MAX), @Content NVARCHAR(MAX);
    DECLARE @Saved TABLE (Id BIGINT, Slug VARCHAR(200), Version INT, RowVer BINARY(8));
    DECLARE @ArticleId BIGINT, @RowVer BINARY(8);

    DECLARE examples CURSOR LOCAL FAST_FORWARD FOR
        SELECT s.Slug, s.Product, s.Title, s.Summary, s.Pros, s.Cons, s.Verdict,
               s.PhotoId, s.PhotoCredit, s.PhotoPage, s.Featured, c.Id
        FROM @Examples s
        JOIN dbo.Categories_vch c ON c.Slug = s.CategorySlug AND c.IsReviewCategory = 1 AND c.IsActive = 1
        WHERE NOT EXISTS (SELECT 1 FROM dbo.Articles_vch a WHERE a.Slug = s.Slug);
    OPEN examples;
    FETCH NEXT FROM examples INTO @Slug, @Product, @Title, @Summary, @Pros, @Cons, @Verdict,
        @PhotoId, @Credit, @PhotoPage, @Featured, @CategoryId;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @Cover = CONCAT(N'https://images.unsplash.com/photo-', @PhotoId, N'?auto=format&fit=crop&w=1200&h=800&q=80');
        SET @Review = (
            SELECT @Product AS productName, JSON_QUERY(N'[]') AS offers,
                JSON_QUERY((SELECT @Credit AS title, @PhotoPage AS url,
                    N'Nguồn ảnh minh họa. Bài không đánh giá sản phẩm xuất hiện trong ảnh.' AS note FOR JSON PATH)) AS sources
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
        );
        SET @Content = (
            SELECT type, body AS text FROM (VALUES
                (1, 'introduction', N'Bài minh họa dùng sản phẩm giả định để trình bày mẫu review, không phải kết quả thử nghiệm hoặc khuyến nghị mua.'),
                (2, 'pros', @Pros), (3, 'cons', @Cons), (4, 'verdict', @Verdict)
            ) b(position, type, body) ORDER BY position FOR JSON PATH
        );
        DELETE FROM @Saved;
        INSERT @Saved
        EXEC dbo.usp_Article_Save @Slug=@Slug, @Title=@Title, @TitleUnaccent=@Slug,
            @Summary=@Summary, @ContentJson=@Content, @CoverImageUrl=@Cover, @EditorId=@DemoEditor,
            @CategoryId=@CategoryId, @IsFeatured=@Featured, @ReviewJson=@Review;
        SELECT @ArticleId=Id, @RowVer=RowVer FROM @Saved;
        EXEC dbo.usp_Article_SetStatus @Id=@ArticleId, @Status=1, @EditorId=@DemoEditor, @RowVer=@RowVer;
        FETCH NEXT FROM examples INTO @Slug, @Product, @Title, @Summary, @Pros, @Cons, @Verdict,
            @PhotoId, @Credit, @PhotoPage, @Featured, @CategoryId;
    END;
    CLOSE examples;
    DEALLOCATE examples;
END;
