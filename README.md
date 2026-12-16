# Dấu Chân · Review sản phẩm và voucher

Dấu Chân có trang đọc review sản phẩm và khu quản trị bài viết, nguồn tham khảo, link affiliate Shopee và TikTok Shop. Các đường dẫn bài du lịch hiện có tiếp tục phục vụ độc giả.

## Luồng review sản phẩm

- Tại `/admin/bai-viet/moi`, nhập tên sản phẩm, nội dung và nguồn tham khảo. Có thể lưu nháp, xem trước, xuất bản hoặc đưa bài về nháp và lưu trữ. Bài review công khai cần nội dung và ít nhất một nguồn.
- Trong mục **Voucher và link affiliate**, dán link affiliate được cấp. Thêm điều kiện, nguồn ưu đãi và thời gian bắt đầu hoặc kết thúc theo nhu cầu. Link mua thường có thể để trống thời hạn. Ưu đãi có hạn xuất hiện ở `/voucher` khi đã bắt đầu và chưa hết hạn.
- `/review` hỗ trợ tìm theo tiêu đề và tên sản phẩm. Trang đọc hiển thị nguồn và thông báo hoa hồng khi có link tiếp thị. Các bài mẫu từ nguồn nhà sản xuất dùng cấu hình `Seed__CreateSampleArticle` và không gắn mã hoặc link affiliate mẫu.
- API quản trị nhận đối tượng `review` gồm `productName`, `sources` (`title`, `url`, `note`) và `offers` (`marketplace`, `title`, `affiliateUrl`, `code`, `terms`, `sourceUrl`, `startsAt`, `endsAt`). Thời điểm gửi theo ISO 8601 có độ lệch múi giờ. `POST /api/v1/admin/articles` tạo nháp. `PUT /api/v1/admin/articles/{id}` sửa bài với `rowVer`; bật xuất bản cần quyền tương ứng. Có thể dùng các điểm vào này để nối công cụ tạo bài và nhập ưu đãi trong tương lai.

## Bộ sưu tập TikTok Shop

Mở **Quản trị → Bộ sưu tập TikTok**. **Ngành hàng TikTok Shop** lọc sản phẩm trên sàn theo mã ngành hàng, với từ khóa tùy chọn. **Chuyên mục lưu trên Dấu Chân** xác định nơi lưu bộ sưu tập. **Mở link mua TikTok Shop** dùng link chi tiết sản phẩm do nguồn trả về. **Viết review** mở trình soạn bài và thêm link gốc vào nguồn tham khảo.

Cấu hình nguồn trên máy chủ:

- Đặt `TikTokCatalog__AppKey` và `TikTokCatalog__AppSecret` trong môi trường máy chủ. Trong Partner Center, đặt Redirect URL là `https://www.sieunhieuvoucher.io.vn/api/v1/tiktok/oauth/callback` và kiểm tra scope `creator.affiliate_collaboration.read` đã được kích hoạt.
- Sau khi triển khai, quản trị viên có quyền quản lý người dùng bấm **Kết nối TikTok Shop** trong bộ sưu tập và xác nhận trên TikTok bằng tài khoản nhà sáng tạo tại Việt Nam. Máy chủ mã hóa token trong SQL Server và làm mới khi cần. Giữ thư mục khóa `App_Data/data-protection` giữa các lần triển khai và giới hạn quyền đọc thư mục cho tài khoản chạy ứng dụng. `TikTokCatalog__CreatorAccessToken` vẫn dùng được cho các bản cài đã cấu hình thủ công. Nguồn trả các sản phẩm thuộc chương trình hợp tác mở trong Sàn sản phẩm affiliate.
- Đặt thêm `TikTokCatalog__SellerAccessToken` và `TikTokCatalog__ShopCipher` của một cửa hàng TikTok Shop Việt Nam được ủy quyền để tải cây ngành hàng tiếng Việt. Nếu chưa kết nối cây ngành hàng, có thể nhập mã TikTok đã biết trực tiếp.
- `TikTokCatalog__AccessTradeToken` là cấu hình tùy chọn cho tìm kiếm chỉ theo từ khóa. Khi chọn mã ngành hàng, website dùng API TikTok Shop. Có thể dùng **Thêm bằng link** trước khi kết nối nguồn.

Số sao, số đánh giá và model hoặc biến thể được đối chiếu khi duyệt.

## Tính năng biên tập kế thừa

### Quản lý trang chủ và tạo bài

Trong trình soạn bài, ảnh bìa và khối ảnh nhận URL hoặc một tệp JPEG, PNG hay WebP tối đa 4 MB. API chỉ cho người có quyền `article.manage` tải lên, giới hạn 12 yêu cầu trong 10 phút mỗi tài khoản và xử lý một tệp cùng lúc. Ảnh hợp lệ được chuyển thành WebP, bỏ metadata và thu cạnh dài về tối đa 1.600 px.

Ảnh tải lên nằm trong `App_Data/article-images`, với giới hạn 2.000 ảnh hoặc 512 MiB. Thư mục này được giữ khi deploy VinaHost và cần được sao lưu riêng với database. Sau khi tải lên, nhấn **Lưu bài viết** để gắn URL vào bài. Thay hoặc xóa ảnh khỏi bài chưa tự xóa tệp trên hosting vì tệp có thể được dùng ở bài khác.

- **Quản trị → Chuyên mục** để tạo, sắp xếp và bật tắt danh mục. Mỗi danh mục có đường dẫn mở danh sách bài, và danh mục sản phẩm đang hiển thị có nút tạo review.
- **Quản trị → Bố cục trang chủ** để thêm, ẩn và đổi thứ tự ảnh bìa, danh mục, review nổi bật, review mới hoặc bài theo danh mục. Mỗi nhóm bài có giới hạn số bài. Dùng **Xem trước** để kiểm tra, rồi **Lưu và áp dụng** để cập nhật trang chủ. Cấu hình nằm ở `dbo.HomeLayouts_vch`. Vai trò có quyền `article.publish` mới được sửa bố cục.
- **Quản trị → Bài viết → Viết bài review → Nhập JSON** để đưa dữ liệu AI vào trình soạn. Có JSON mẫu ngay trong hộp thoại. Sau khi nhập, chọn danh mục và kiểm tra nội dung trước khi lưu nháp hoặc dùng thao tác xuất bản.

Script `backend/database/seed/0006_demo_product_reviews.sql` thêm sáu bài minh họa có slug bắt đầu bằng `demo-` khi database đã có tài khoản quản trị đang hoạt động. Các bài sử dụng tình huống giả định và ảnh Unsplash có ghi nguồn trong bài. Chạy lại seed giữ nguyên bài đã có, kể cả bài demo đã được sửa hoặc chuyển sang lưu trữ.

### Cấu trúc review và nhập nội dung từ công cụ AI

Mỗi review nằm trong một dòng của `dbo.Articles_vch`. `Id` là mã bài, còn `CategoryId` liên kết danh mục sản phẩm. Tên sản phẩm và ưu đãi theo thời hạn tiếp tục dùng `ReviewJson`.

| Cột SQL | Dữ liệu | Loại khối qua API |
| --- | --- | --- |
| `Introduction`, `Pros`, `Cons`, `Verdict` | Văn bản, để NULL để ẩn mục | `introduction`, `pros`, `cons`, `verdict`, mỗi mục có `text` |
| `GalleryImagesJson` | Mảng có `url`, `caption` tùy chọn | `image` |
| `VideosJson` | Mảng có `youtubeId`, `caption` tùy chọn | `video` |
| `AffiliateLinksJson` | Mảng có `url` HTTP(S) và `text` là nhãn nút mua | `affiliate` |
| `SourcesJson` | Mảng có `title`, `url`, `note` tùy chọn | Gửi trong `review.sources` |
| `ExtraSectionsJson` | Mảng khối có `type` như `heading`, `paragraph`, `tip` và `text` | Các khối bổ sung trong `content` |

Trang đọc hiển thị các mục đánh giá chính, rồi đến mục bổ sung, ảnh, video và link mua. Thứ tự trong mỗi danh sách được giữ nguyên. Nút affiliate có thông báo hoa hồng. Voucher vẫn nhập trong mục **Voucher và link affiliate**.

Để công cụ AI tạo bài mới, gọi `POST /api/v1/admin/articles` với tài khoản có quyền `article.manage`. Truyền `categoryId`, `title`, `review` và mảng `content` theo bảng trên. API tạo nháp, trả về ID và phiên bản chỉnh sửa. Khi sửa, lấy phiên bản hiện tại bằng `GET /api/v1/admin/articles/{id}` rồi gửi `PUT` với `rowVer`. Dùng luồng xuất bản riêng sau khi kiểm tra nội dung và nguồn.

Nếu công cụ đã có quyền ghi SQL, có thể cập nhật từng cột theo `Id`. Ví dụ, sửa `Pros` và `AffiliateLinksJson` mà không ảnh hưởng các mục khác. Dùng tham số SQL và ghi cả các thay đổi liên quan trong một lệnh. Trang tiếng Việt lấy dữ liệu mới ở lần tải tiếp theo. Sửa SQL trực tiếp bỏ qua kiểm tra nội dung và lịch sử phiên bản của API. Bản dịch đã xuất bản giữ nội dung riêng.

## Phân tích hiện trạng và kế hoạch chức năng

| Mảng | Có trong phiên bản này | Giai đoạn tiếp theo |
| --- | --- | --- |
| Trang chủ | Bài nổi bật do biên tập viên chọn, tin mới, bài đọc nhiều theo tổng lượt xem, lối tắt đến khu vực | Xếp thứ tự bài nổi bật, bố trí các cụm bài theo chuyên mục, thống kê lượt xem theo thời gian |
| Chuyên mục và tìm kiếm | Chuyên mục có đường dẫn riêng, lọc theo khu vực, tìm theo tiêu đề có dấu hoặc không dấu, phân trang, sắp xếp theo lượt xem | Trang tác giả, trang thẻ, tìm toàn văn và gợi ý truy vấn |
| Trang bài | Ảnh bìa, mục lục, bài liên quan, chia sẻ theo ngôn ngữ, bản dịch do tòa soạn xuất bản, lịch sử cập nhật và địa điểm gần đó | Siêu dữ liệu SEO riêng cho từng bài, Open Graph, sitemap, RSS |
| Tài khoản độc giả | Đăng ký, đăng nhập, lưu bài theo tài khoản, chấm điểm, bình luận, trả lời và thích | Quên mật khẩu, báo cáo vi phạm, thông báo trong tài khoản |
| Khu quản trị | Tổng quan, tìm và lọc bài, soạn theo khối, xem trước, xuất bản bản gốc và bản dịch, lưu trữ, quản lý chuyên mục, gỡ bình luận và phân quyền | Duyệt bài giữa nhiều vai trò, hẹn giờ đăng, thư viện và tải ảnh, quản trị thẻ, điểm đến và dịch vụ |
| Thành phần dùng chung | Header, điều hướng và menu mobile, tìm kiếm nhanh bằng phím `/`, thẻ tin, ảnh dự phòng khi tải lỗi, trạng thái tải/lỗi/rỗng, thông báo thao tác | Kiểm thử tự động cho các luồng truy cập và phát hành |

Điều hướng và nhịp đọc lấy cảm hứng từ [VnExpress](https://vnexpress.net/). Phân cấp tin chính, tin phụ và các cụm nội dung tham khảo [The Guardian](https://www.theguardian.com/international). Cách dành diện tích phát hành nổi bật cho tin do tòa soạn chọn tham khảo [chia sẻ của nhóm thiết kế sản phẩm The New York Times](https://uxdx.com/session/transforming-the-new-york-times-empowering-evolution-through-ux1/).

### Kiến trúc hiện tại

- **Frontend:** React Router định tuyến và kiểm tra quyền. TanStack Query quản lý dữ liệu và cache. Vite phục vụ giao diện khi phát triển, nginx phục vụ gói tĩnh khi triển khai. Các component biên tập và những trang ít truy cập được tải theo route.
- **API:** ASP.NET Core nhận request, xác thực JWT và kiểm tra policy. Lớp Application điều phối nghiệp vụ, xử lý từ khóa tiếng Việt và chuẩn hóa đường dẫn. Lớp Data ánh xạ các kết quả stored procedure bằng Dapper.
- **SQL Server:** Migration `0002_editorial.sql` mở rộng bảng chuyên mục và bài viết hiện có. Phiên bản biên tập tách khỏi bộ đếm lượt xem, bình luận và đánh giá. Bài đã lưu dùng bảng `Bookmarks` có khóa theo tài khoản và bài viết. `Media`, `Reports` và `Notifications` đã có bảng, chức năng quản lý tương ứng nằm trong kế hoạch tiếp theo.
- **Vận hành:** Database có script gộp để chạy bằng SSMS và script phân lớp để API tự chạy migration. Dữ liệu bài biên tập mẫu mặc định chỉ được tạo theo cấu hình Development. Gói NuGet hiện có cảnh báo về `Microsoft.OpenApi` và `System.Security.Cryptography.Pkcs` khi build.

### Hình ảnh và chữ

Ảnh trang chủ review được tạo bằng công cụ ImageGen tích hợp và lưu tại [cover.webp](frontend/public/images/reviews/cover.webp). Prompt yêu cầu ảnh tĩnh vật tỉ lệ 3:2 với tai nghe chụp tai màu kem, máy espresso bằng kim loại, tách cà phê và loa xanh nhạt trên bục đất nung. Ánh nắng tạo bóng rõ, nền cam ấm và bố cục chừa khoảng cắt ảnh. Ảnh không có chữ hoặc logo.

Sáu ảnh WebP trong [frontend/public/images/editorial](frontend/public/images/editorial) được tạo bằng ImageGen tích hợp. Prompt ảnh bìa yêu cầu ảnh Tràng An chụp từ cao, sông xanh uốn giữa núi đá vôi và sương sáng. Prompt bộ ảnh yêu cầu lưới ảnh biên tập chân thực về Tràng An, phố đèn lồng Hội An, đèo Hà Giang, biển Phú Quốc, phở Hà Nội và rừng thông Đà Lạt. Ảnh được dùng để minh họa các bài mẫu. Phông Lora đi kèm [giấy phép SIL Open Font License](frontend/public/fonts/lora-LICENSE.txt).

## Đa ngôn ngữ

- Giao diện độc giả hỗ trợ tiếng Việt, Anh, Nhật, Hàn, Trung giản thể và Thái. Bộ chọn ngôn ngữ nằm ở đầu trang. Website chỉ hiện gợi ý cho người chưa chọn, và ghi nhớ lựa chọn trên trình duyệt.
- Gợi ý ưu tiên quốc gia được proxy tin cậy cung cấp, sau đó dùng múi giờ, vùng và danh sách ngôn ngữ của trình duyệt. Với quốc gia chưa có ngôn ngữ tương ứng, độc giả vẫn có thể chọn một trong các ngôn ngữ đang hỗ trợ.
- Trong trình soạn thảo, lưu bài gốc tiếng Việt rồi mở **Quản lý bản dịch**. Chọn ngôn ngữ, nhập hoặc tạo nội dung, xem trước và lưu nháp. Người có quyền xuất bản có thể công khai từng ngôn ngữ sau khi bài gốc đã xuất bản. Nháp mới không ghi đè bản dịch đang công khai. Khi bài gốc đổi phiên bản, trang đọc ghi chú nếu bản dịch còn dựa trên phiên bản cũ.
- Liên kết như `/bai-viet/ninh-binh-nhung-ngay-cham?lang=en` mở đúng ngôn ngữ được chia sẻ. Nếu chưa có bản dịch công khai, độc giả được báo và thấy bản gốc. Tìm kiếm tra cả bài gốc và bản dịch công khai trong ngôn ngữ đang chọn.
- Từ điển, bộ chọn và định dạng dùng chung trong `frontend/src/common/i18n`. Danh sách ngôn ngữ phía API nằm trong `ArticleLocales.cs`. Migration `0003_article_translations.sql` lưu riêng nháp và nội dung đã công khai. Dữ liệu Development có bài Ninh Bình bằng cả sáu ngôn ngữ và một số bài khác bằng tiếng Anh.

### Gợi ý theo quốc gia từ proxy

Đặt `Localization__CountryHeader` thành tên header hai ký tự quốc gia do hạ tầng tạo, ví dụ `X-Visitor-Country`. Đặt `Localization__TrustedProxyAddresses__0` và các chỉ mục tiếp theo thành IP của từng proxy trực tiếp nối với API. Proxy phải xóa giá trị cùng tên do khách gửi và tự tạo lại nó từ dữ liệu địa lý của hạ tầng. API chỉ đọc header khi IP kết nối trực tiếp nằm trong danh sách này. Trên localhost chưa có cấu hình đó, gợi ý dựa trên trình duyệt.

### Dịch tự động

Đặt `Translation__Endpoint` thành URL đầy đủ của API LibreTranslate, ví dụ `http://127.0.0.1:5000/translate` nếu tự chạy dịch vụ trên cùng máy. Đặt `Translation__ApiKey` nếu máy chủ dịch yêu cầu. Các cặp ngôn ngữ cần có mô hình trên máy chủ LibreTranslate. Khi biên tập viên bấm **Dịch tự động**, API gửi văn bản từ bài gốc đã lưu để tạo nội dung xem trước. Bản dịch vẫn cần được lưu và xuất bản trong tòa soạn. Có thể nhập bản dịch thủ công khi chưa kết nối dịch vụ. [Tài liệu API LibreTranslate](https://docs.libretranslate.com/api/operations/translate/)

## Công nghệ

| Phần | Công nghệ | Thư mục |
| --- | --- | --- |
| Frontend | React 19 + Vite + TypeScript, React Router, TanStack Query, Ant Design, Tailwind CSS | [`frontend/`](frontend) |
| Backend | ASP.NET Core (.NET 10), Dapper gọi stored procedure, JWT | [`backend/`](backend) |
| Database | SQL Server 2019 trở lên, logic nghiệp vụ nằm trong stored procedure | [`backend/database/`](backend/database) |

## Chạy trên máy (lần đầu)

Cần cài sẵn: [.NET 10 SDK](https://dotnet.microsoft.com/download), [Node.js 22+](https://nodejs.org), và **một** trong hai: SQL Server 2019 đã cài trên máy, hoặc Docker Desktop.

### Bước 1: Chuẩn bị SQL Server 2019

**Cách A: chạy SQL Server 2019 bằng Docker** (không phải cài gì thêm)

```bash
docker compose up -d
```

SQL Server chạy ở `localhost,1433`, tài khoản `sa`, mật khẩu `TravelSite@2026`. Chuỗi kết nối trong `backend/src/TravelSite.Api/appsettings.Development.json` đã khớp sẵn.

**Cách B: dùng SQL Server 2019 đã cài trên Windows.** Sửa `ConnectionStrings:Default` trong `appsettings.Development.json`:

```jsonc
// Đăng nhập bằng tài khoản Windows, bản cài mặc định
"Default": "Server=localhost;Database=TravelSite;Trusted_Connection=True;TrustServerCertificate=True"

// Bản SQL Server Express (tên instance SQLEXPRESS)
"Default": "Server=localhost\\SQLEXPRESS;Database=TravelSite;Trusted_Connection=True;TrustServerCertificate=True"
```

Không cần tự tạo database: **API tự tạo database `TravelSite`, toàn bộ bảng, stored procedure và dữ liệu mẫu ở lần chạy đầu tiên.**
Muốn tạo tay trong SSMS thì mở [`backend/database/create_database.sql`](backend/database/create_database.sql) và bấm F5.

### Bước 2: Chạy backend

```bash
cd backend
dotnet run --project src/TravelSite.Api
```

API chạy ở `http://localhost:5080`. Lần đầu chạy sẽ tạo sẵn:

- Tài khoản admin: **admin@travelsite.local / Admin@12345** (đổi ngay khi đưa lên mạng)
- Các chuyên mục sản phẩm và du lịch, dữ liệu điểm đến và bài minh họa theo cấu hình seed

Thử API bằng file [`TravelSite.Api.http`](backend/src/TravelSite.Api/TravelSite.Api.http) (Visual Studio, hoặc VS Code với extension REST Client).
Mở bằng IDE: file `backend/TravelSite.sln` với Visual Studio 2026, Rider, hoặc VS Code + C# Dev Kit.

### Bước 3: Chạy frontend

```bash
cd frontend
npm install
npm run dev
```

Mở `http://localhost:5173`. Vite tự chuyển các request `/api` sang backend ở cổng 5080.

Trang quản trị ở `http://localhost:5173/admin`. Khi thử luồng phân quyền, hãy dùng tài khoản quản trị Development và một tài khoản độc giả riêng.

## Đăng nhập và phân quyền

- Access token (JWT, 15 phút) chỉ giữ trong bộ nhớ trình duyệt. Refresh token (30 ngày) nằm trong cookie `httpOnly`, JavaScript không đọc được.
- Hết hạn access token thì frontend tự gọi `/auth/refresh` rồi gửi lại request, người dùng không phải đăng nhập lại.
- Database chỉ lưu bản băm SHA-256 của refresh token. Mỗi refresh token dùng một lần; bị dùng lại thì toàn bộ phiên của người đó bị thu hồi.

| Quyền | User | Moderator | Editor | Admin |
| --- | --- | --- | --- | --- |
| Lưu bài, bình luận, chấm điểm | ✓ | ✓ | ✓ | ✓ |
| `comment.moderate`: xoá bình luận của người khác | | ✓ | | ✓ |
| `article.manage`: tạo, sửa bài | | | ✓ | ✓ |
| `article.publish`: xuất bản, gỡ bài, quản lý chuyên mục | | | ✓ | ✓ |
| `place.manage`: quyền dành cho quản lý khách sạn, dịch vụ | | | ✓ | ✓ |
| `user.manage`: khoá tài khoản, gán vai trò | | | | ✓ |

Quyền được kiểm tra ở **3 tầng**: frontend ẩn màn hình và nút (`RequirePermission`, `Can`), API chặn bằng policy (`[Authorize(Policy = ...)]`), stored procedure kiểm tra quyền sở hữu (ví dụ chỉ chủ bình luận mới được xoá).

**Thêm một quyền mới**, ví dụ `report.handle`:

1. Thêm vào `backend/database/seed/0001_roles_permissions.sql` (bảng `Permissions` và ma trận gán cho vai trò).
2. Thêm hằng số vào `Permissions` trong `backend/src/TravelSite.Application/Common/Common.cs`. Policy cùng tên được tạo tự động.
3. Thêm vào `P` trong `frontend/src/features/auth/permissions.ts`.
4. Dùng: `[Authorize(Policy = Permissions.ReportHandle)]` ở controller, `<RequirePermission perm={P.ReportHandle} />` ở route.

## Làm việc với database

### Quy ước đặt tên bảng SQL Server

Dự án có 23 bảng nghiệp vụ và bảng theo dõi migration `dbo.SchemaVersions_vch`. Bản nâng cấp đổi tên các bảng trong schema `dbo`, tên PascalCase và hậu tố `_vch`. Bảng nghiệp vụ thường dùng danh từ số nhiều như `Users_vch`, `Articles_vch`, `Comments_vch`. Bảng liên kết ghép tên hai thực thể, chẳng hạn `UserRoles_vch` và `ArticleTags_vch`.

- Mọi bảng mới do dự án quản lý, kể cả bảng liên kết và bảng kỹ thuật, dùng mẫu `dbo.<TênBảngPascalCase>_vch`. Hậu tố `_vch` luôn viết thường và xuất hiện đúng một lần ở cuối tên.
- Dùng danh từ tiếng Anh mô tả dữ liệu. Ví dụ `dbo.Vouchers_vch` cho bảng voucher và `dbo.ArticleVouchers_vch` cho bảng liên kết bài viết với voucher.
- Dùng tên đầy đủ `dbo.…_vch` trong migration, khóa ngoại, truy vấn, stored procedure và script seed tham chiếu bảng mới. Quy ước này áp dụng cho tên bảng.
- Migration `0005_suffix_tables_vch.sql` đổi tên các bảng nghiệp vụ và giữ dữ liệu. Trình chạy migration đổi tên bảng lịch sử trước khi đọc lịch sử cũ.

| Muốn | Làm |
| --- | --- |
| Thêm hoặc sửa stored procedure | Tạo hoặc sửa file trong `backend/database/procedures/<module>/`. API chạy lại `CREATE OR ALTER` mỗi lần khởi động |
| Thêm bảng, cột, chỉ mục | Tạo file migration **mới** `backend/database/migrations/0009_ten_thay_doi.sql`. Không sửa file đã chạy: mỗi migration chỉ chạy một lần, lịch sử nằm trong `dbo.SchemaVersions_vch` |
| Thêm dữ liệu khởi tạo | Thêm file vào `backend/database/seed/`, viết sao cho chạy lại nhiều lần không bị trùng (dùng `MERGE` hoặc `IF NOT EXISTS`) |
| Cập nhật file `create_database.sql` | `cd backend/database && python build_create_script.py` |

Stored procedure báo lỗi nghiệp vụ bằng `THROW 50xxx`, với `xxx` là mã HTTP: `THROW 50404, N'Bài viết không tồn tại', 1;` sẽ thành HTTP 404 kèm câu thông báo đó. Middleware `ExceptionMiddleware` lo việc chuyển đổi.

### Chuyển database sang server khác

Trong `backend/database/tools/`:

- `xuat-db.bat`: double-click để xuất toàn bộ database (cấu trúc và dữ liệu) vào thư mục `sql-backup` nằm cạnh thư mục dự án. Tạo 2 file:
  - `.bacpac`: nhập được vào SQL Server 2019, 2022 và Azure SQL. **Dùng file này khi chuyển server.**
  - `.bak`: khôi phục nhanh, nhưng chỉ vào SQL Server cùng phiên bản hoặc mới hơn (file từ SQL 2022 không vào được SQL 2019).
- `nhap-db.bat "đường_dẫn_file" [server] [tên_database]`: nhập file vào server mới (kéo thả file vào script cũng được). Dùng tài khoản SQL thì đặt biến `SQL_USER`, `SQL_PASS` trước khi chạy.

File backup có dữ liệu thật, đã được loại khỏi git (`*.bak`, `*.bacpac`).

## Cấu trúc thư mục

```
backend/
├── TravelSite.sln
├── database/                    # toàn bộ SQL: migrations, procedures, seed
└── src/
    ├── TravelSite.Api/          # Controllers, JWT, phân quyền, middleware
    ├── TravelSite.Application/  # Service nghiệp vụ, đăng nhập, seed admin
    └── TravelSite.Data/         # Repository: Dapper gọi stored procedure; tự dựng database
frontend/
└── src/
    ├── app/                     # router (route + quyền), providers, config
    ├── api/http.ts              # axios: gắn token, tự refresh
    ├── components/guards/       # RequireAuth, RequirePermission, Can
    ├── layouts/                 # PublicLayout, AdminLayout
    ├── features/                # auth, articles, comments, ratings, places, account, admin
    └── pages/                   # HomePage, 403, 404
```

Chiều phụ thuộc backend: `Api → Application → Data`.

## Đưa lên server

- `frontend/Dockerfile`: build ra file tĩnh, nginx phục vụ và chuyển `/api` sang container `api`.
- `backend/src/TravelSite.Api/Dockerfile`: build từ thư mục `backend`.
- Biến môi trường bắt buộc khi chạy thật: `ConnectionStrings__Default`, `Jwt__Secret` (tối thiểu 32 ký tự, ngẫu nhiên), `Seed__AdminEmail`, `Seed__AdminPassword`.
- Nên cho API kết nối bằng tài khoản SQL riêng chỉ có quyền chạy procedure: `GRANT EXECUTE ON SCHEMA::dbo TO travel_api;`

### VinaHost WH2

Mỗi lần push vào `main`, workflow **Deploy to VinaHost** trên GitHub Actions build React, publish ASP.NET Core 10 và gửi bản Release lên `sieunhieuvoucher.io.vn` qua FTPS. Có thể chạy lại trong **Actions → Deploy to VinaHost → Run workflow**.

Tài khoản FTPS chỉ truy cập thư mục web và dùng hai GitHub Actions secrets `VINA_FTPS_USERNAME` và `VINA_FTPS_PASSWORD`. IIS giữ cấu hình `web.config`, `appsettings.json` và database production. Workflow kiểm tra mã commit đang chạy, `/health` và API bài viết qua HTTPS. Nếu kiểm tra thất bại, workflow khôi phục tệp bản trước. Các migration SQL đã áp dụng vẫn được giữ.

### MonsterASP.NET Free

Tạo website ASP.NET Core 10 và một database SQL Server trong Control Panel. Đóng gói giao diện tĩnh vào API bằng hai lệnh chạy từ thư mục gốc:

```powershell
npm --prefix frontend run build
dotnet publish backend/src/TravelSite.Api/TravelSite.Api.csproj -c Release --self-contained false -p:UseAppHost=false -p:PublishFrontend=true -o "$env:TEMP/DauChan-MonsterASP"
```

Tệp `web.config`, DLL, thư mục `database` và thư mục `wwwroot` của bản publish nằm ở thư mục gốc của gói ZIP. Upload và giải nén gói đó vào `wwwroot` của website.

Trong **Scripting → Environment variables**, đặt `ConnectionStrings__Default` bằng chuỗi kết nối database của host, `Database__CreateIfMissing=false`, `Jwt__Secret` bằng một giá trị ngẫu nhiên riêng và `Seed__AdminEmail` cùng `Seed__AdminPassword` nếu cần tạo tài khoản quản trị đầu tiên. API dùng database đã được cấp và tự áp dụng các migration. Đặt `Seed__CreateSampleArticle=true` nếu muốn nạp các bài minh họa vào bản demo mới. Bật HTTPS trong Control Panel trước khi sử dụng đăng nhập quản trị. [Triển khai bằng ZIP](https://help.monsterasp.net/websites/deploy/zip-file) · [Biến môi trường trên MonsterASP.NET](https://help.monsterasp.net/websites/configuration/environment-variables)

## Kiểm tra trước khi phát hành

- Chạy `dotnet build backend/TravelSite.sln` và `npm run build` trong `frontend`.
- Xác nhận khách đọc được bài xuất bản, lưu bài yêu cầu đăng nhập, bài nháp và bài lưu trữ không xuất hiện công khai.
- Thử lọc theo khu vực và chuyên mục, tìm tiếng Việt không dấu, mở bản xem trước và đối chiếu với bài công khai sau khi xuất bản.
- Đăng nhập lần lượt bằng độc giả, kiểm duyệt viên và biên tập viên để kiểm tra quyền ở cả giao diện lẫn API.
