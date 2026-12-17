# Quy tắc tạo bài review hằng ngày cho Dấu Chân

## Mỗi lần chạy

- Dùng ngày hiện tại theo giờ Việt Nam (`Asia/Ho_Chi_Minh`). Lịch Codex chạy lúc 09:00 mỗi ngày. Tạo tối đa một bài cho ngày đó.
- Kiểm tra `review-drafts/YYYY-MM-DD.json` trước khi chọn đề tài. Nếu tệp hôm nay đã có, giữ nguyên bài. Nếu có kết nối quản trị đã được cấp quyền, kiểm tra xem bài đó đã được lưu trên Dấu Chân chưa và chỉ đồng bộ bản nháp còn thiếu.
- Đọc bài gần nhất trong `review-drafts/` và xem các review gần đây trên Dấu Chân khi truy cập được. Chọn một sản phẩm khác và một nhu cầu mua sắm khác với bài gần nhất. Ưu tiên luân phiên giữa các chuyên mục sản phẩm phù hợp, chẳng hạn đồ gia dụng, công nghệ và phụ kiện. Nếu chưa có lịch sử, bắt đầu với một sản phẩm có đủ nguồn và ảnh.

## Nghiên cứu và viết bài

- Tìm và mở nguồn trên Internet về đúng tên, model và phiên bản đang viết. Dùng ít nhất hai nguồn độc lập về nội dung, trong đó có ít nhất một bài đánh giá hoặc phản hồi của người dùng. Dùng trang hãng để đối chiếu thông số. Nếu các nguồn mâu thuẫn, ghi rõ điểm chưa xác minh hoặc bỏ chi tiết đó.
- Viết bằng tiếng Việt thân thiện, câu ngắn và dễ đọc. Mở bài bằng tình huống hoặc câu hỏi mua hàng cụ thể. Nêu ưu điểm, hạn chế, ai sẽ dùng tốt và ai nên cân nhắc lựa chọn khác. Gắn nhận xét với nguồn hoặc tình huống sử dụng thực tế. Chỉ kể trải nghiệm trực tiếp khi thật sự có trải nghiệm đó.
- Điền link, tên nguồn và ghi chú cho các nhận định quan trọng vào `review.sources`. Nếu nêu giá hoặc ưu đãi, ghi nơi và ngày kiểm tra. Chỉ điền `review.offers` khi có link affiliate được cấp và đã đối chiếu điều kiện. Nếu không có ưu đãi đã xác minh, dùng `[]`.
- Khi chưa đủ nguồn hoặc ảnh, tìm một sản phẩm khác. Nếu vẫn chưa thể hoàn thiện, báo lý do trong kết quả chạy và thử lại theo lịch tiếp theo.

## Ảnh minh họa

- Dùng 2–3 ảnh khác nhau trong thân bài, mỗi ảnh là một khối `image` kèm `caption` mô tả chi tiết hoặc tình huống sử dụng. Có thể dùng lại một trong các ảnh làm bìa. Ảnh phải hiển thị được và tránh trùng góc minh họa.
- Dùng ảnh do dự án sở hữu, ảnh có quyền sử dụng hoặc ảnh minh họa tự tạo. Ghi nguồn và tác giả theo điều khoản sử dụng ảnh. Gắn nhãn “Ảnh minh họa” cho ảnh tự tạo và dùng ảnh thực tế đã xác minh khi mô tả đặc điểm nhận diện của đúng model. Chỉ dùng URL ảnh HTTP(S) trực tiếp, truy cập được và được phép nhúng, hoặc tải lên qua công cụ quản trị đã được cấp quyền. Với URL tương đối do API tải ảnh trả về, ghép với địa chỉ trang đã được cấp quyền trước khi dùng trong JSON.

## Lưu bài

- Lưu đúng một JSON UTF-8 tại `review-drafts/YYYY-MM-DD.json` trong thư mục dự án. Dùng tên tệp theo ngày và slug `review-hang-ngay-YYYY-MM-DD` để các lần chạy lại nhận ra cùng một bài. Tạo tệp theo cách không ghi đè tệp đã có. Kiểm tra nội dung và mở thử các URL ảnh trước khi lưu.
- Dùng định dạng của `frontend/src/features/admin/articles/ReviewImportDialog.tsx`. JSON có `title`, `slug`, `summary`, `coverImageUrl`, `review` và `content`. `review` gồm `productName`, `sources` và `offers`. Mỗi nguồn có `title`, `url`, `note` khi cần. Mảng `content` gồm `introduction`, `pros`, `cons`, `verdict` với trường `text`, cộng 2–3 khối `image` có `url` và `caption`. Mỗi mục đánh giá chính xuất hiện một lần. Có thể thêm khối `heading`, `paragraph` hoặc `tip` nếu bài cần.
- Nếu có địa chỉ quản trị và kết nối đã được cấp quyền `article.manage`, chọn `categoryId` của chuyên mục review đang hoạt động. Kiểm tra slug qua danh sách quản trị `GET /api/v1/admin/articles?reviewOnly=true`. Khi chưa có slug của ngày đó, gửi JSON kèm `categoryId` qua `POST /api/v1/admin/articles` để lưu nháp, rồi xác nhận ID trả về. Nếu kết quả tạo chưa rõ, kiểm tra lại slug trước khi gửi lại. Giữ bài ở trạng thái nháp để người biên tập duyệt.
- Nếu không có quyền hoặc API chưa dùng được, giữ JSON để biên tập viên nhập tại **Quản trị → Bài viết → Viết bài review → Nhập JSON**. Báo ngày, chủ đề, đường dẫn tệp và ID bản nháp nếu đã lưu trên Dấu Chân. Nếu chỉ lưu được tệp, nêu rõ trong kết quả chạy.
