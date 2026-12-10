# TravelSite: website review du lịch

Website review địa điểm du lịch: bài viết có ảnh, video, khách sạn và dịch vụ gợi ý quanh đó; người dùng chấm điểm, bình luận và trả lời nhau. Bài viết được cập nhật liên tục, có nhật ký thay đổi.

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
- 11 điểm đến, 6 địa điểm mẫu quanh Đà Lạt và 1 bài viết mẫu

Thử API bằng file [`TravelSite.Api.http`](backend/src/TravelSite.Api/TravelSite.Api.http) (Visual Studio, hoặc VS Code với extension REST Client).
Mở bằng IDE: file `backend/TravelSite.sln` với Visual Studio 2026, Rider, hoặc VS Code + C# Dev Kit.

### Bước 3: Chạy frontend

```bash
cd frontend
npm install
npm run dev
```

Mở `http://localhost:5173`. Vite tự chuyển các request `/api` sang backend ở cổng 5080.

## Đăng nhập và phân quyền

- Access token (JWT, 15 phút) chỉ giữ trong bộ nhớ trình duyệt. Refresh token (30 ngày) nằm trong cookie `httpOnly`, JavaScript không đọc được.
- Hết hạn access token thì frontend tự gọi `/auth/refresh` rồi gửi lại request, người dùng không phải đăng nhập lại.
- Database chỉ lưu bản băm SHA-256 của refresh token. Mỗi refresh token dùng một lần; bị dùng lại thì toàn bộ phiên của người đó bị thu hồi.

| Quyền | User | Moderator | Editor | Admin |
| --- | --- | --- | --- | --- |
| Đọc, bình luận, chấm điểm (chỉ cần đăng nhập) | ✓ | ✓ | ✓ | ✓ |
| `comment.moderate`: xoá bình luận của người khác | | ✓ | | ✓ |
| `article.manage`: tạo, sửa bài | | | ✓ | ✓ |
| `article.publish`: xuất bản, gỡ bài | | | ✓ | ✓ |
| `place.manage`: quản lý khách sạn, dịch vụ | | | ✓ | ✓ |
| `user.manage`: khoá tài khoản, gán vai trò | | | | ✓ |

Quyền được kiểm tra ở **3 tầng**: frontend ẩn màn hình và nút (`RequirePermission`, `Can`), API chặn bằng policy (`[Authorize(Policy = ...)]`), stored procedure kiểm tra quyền sở hữu (ví dụ chỉ chủ bình luận mới được xoá).

**Thêm một quyền mới**, ví dụ `report.handle`:

1. Thêm vào `backend/database/seed/0001_roles_permissions.sql` (bảng `Permissions` và ma trận gán cho vai trò).
2. Thêm hằng số vào `Permissions` trong `backend/src/TravelSite.Application/Common/Common.cs`. Policy cùng tên được tạo tự động.
3. Thêm vào `P` trong `frontend/src/features/auth/permissions.ts`.
4. Dùng: `[Authorize(Policy = Permissions.ReportHandle)]` ở controller, `<RequirePermission perm={P.ReportHandle} />` ở route.

## Làm việc với database

| Muốn | Làm |
| --- | --- |
| Thêm hoặc sửa stored procedure | Tạo hoặc sửa file trong `backend/database/procedures/<module>/`. API chạy lại `CREATE OR ALTER` mỗi lần khởi động |
| Thêm bảng, cột, chỉ mục | Tạo file migration **mới** `backend/database/migrations/0002_ten_thay_doi.sql`. Không sửa file đã chạy: mỗi migration chỉ chạy một lần, lịch sử nằm trong `dbo.SchemaVersions` |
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

## Việc tiếp theo

- Màn quản lý khách sạn, dịch vụ và gắn vào bài viết (API `PUT /api/v1/admin/articles/{id}/places` đã có)
- Tải ảnh lên (bảng `Media` đã có), màn kiểm duyệt bình luận và báo cáo vi phạm
- Lưu bài, thông báo (bảng `Bookmarks`, `Notifications` đã có)
- Unit test, integration test
