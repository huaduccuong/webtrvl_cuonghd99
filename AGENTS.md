# Hướng dẫn làm việc với dự án Dấu Chân

## Tạo bản nháp review sản phẩm bằng API và SQL

- Khi người dùng yêu cầu viết review kèm sản phẩm TikTok Shop, chạy qua API và CLI đã được cấp quyền. Không điều khiển Chrome hoặc màn hình người dùng để nhập liệu.
- Tìm sản phẩm bằng TikToday, bỏ trùng theo mã sản phẩm, so sánh lượt bán trong tập kết quả và kiểm tra chi tiết trước khi viết. Kiểm chứng quy cách bằng nguồn công khai khi có. Ghi nguồn TikToday và ngày tra cứu cho các số liệu.
- Dùng định dạng khối nội dung của trình soạn bài. Lưu bản nháp qua API quản trị hoặc `dbo.usp_Article_Save` nếu đã được phép dùng SQL. Kiểm tra slug trước khi tạo, xác nhận trạng thái nháp và đường dẫn biên tập sau khi lưu. Để trống ưu đãi affiliate khi người dùng tự bổ sung link.
- Lấy bí mật từ nguồn cấu hình đã được cấp quyền và giữ trong bộ nhớ. Chỉ xuất trạng thái hoặc loại lỗi đã lọc. Không đưa cả tệp cấu hình, nội dung lỗi có giá trị nhạy cảm, khóa hoặc token vào nhật ký hay dữ liệu bài viết.

## Responsive là yêu cầu bắt buộc

- Mọi trang, thành phần giao diện hoặc luồng thao tác được thêm hay sửa phải hoạt động trên điện thoại, máy tính bảng và desktop. Quy tắc áp dụng cho trang công khai, khu vực tài khoản và khu vực quản trị.
- Ưu tiên bố cục linh hoạt. Cho phép nội dung xuống dòng, ảnh và video co theo khung, và các cột chuyển thành hàng khi cần. Không để trang cuộn ngang hoặc để nội dung bị cắt vì chiều rộng cố định.
- Trên điện thoại, phải giữ đủ thông tin và thao tác chính. Bảng rộng cần có chế độ thẻ hoặc cách xem phù hợp. Nếu bản chất dữ liệu cần cuộn ngang, giới hạn cuộn trong vùng bảng và giữ thao tác chính dễ tìm.
- Kiểm tra menu, biểu mẫu, nút, bộ lọc, phân trang và hộp thoại bằng thao tác chạm. Đặt vùng chạm khoảng 44 × 44 CSS px cho nút chính và nút chỉ có biểu tượng. Kiểm tra nhãn dài, ảnh, lỗi nhập liệu và nội dung do người dùng tạo.
- Trước khi hoàn tất thay đổi giao diện, chạy build frontend và thử các màn hình cùng thao tác bị ảnh hưởng ở chiều rộng 320, 390, 768 và 1280 CSS px. Kiểm tra cả hộp thoại và trạng thái tải, rỗng hoặc lỗi nếu chúng bị ảnh hưởng. Báo rõ những kiểm tra chưa thực hiện được.
