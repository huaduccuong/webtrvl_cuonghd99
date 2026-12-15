# Hướng dẫn làm việc với dự án Dấu Chân

## Responsive là yêu cầu bắt buộc

- Mọi trang, thành phần giao diện hoặc luồng thao tác được thêm hay sửa phải hoạt động trên điện thoại, máy tính bảng và desktop. Quy tắc áp dụng cho trang công khai, khu vực tài khoản và khu vực quản trị.
- Ưu tiên bố cục linh hoạt. Cho phép nội dung xuống dòng, ảnh và video co theo khung, và các cột chuyển thành hàng khi cần. Không để trang cuộn ngang hoặc để nội dung bị cắt vì chiều rộng cố định.
- Trên điện thoại, phải giữ đủ thông tin và thao tác chính. Bảng rộng cần có chế độ thẻ hoặc cách xem phù hợp. Nếu bản chất dữ liệu cần cuộn ngang, giới hạn cuộn trong vùng bảng và giữ thao tác chính dễ tìm.
- Kiểm tra menu, biểu mẫu, nút, bộ lọc, phân trang và hộp thoại bằng thao tác chạm. Đặt vùng chạm khoảng 44 × 44 CSS px cho nút chính và nút chỉ có biểu tượng. Kiểm tra nhãn dài, ảnh, lỗi nhập liệu và nội dung do người dùng tạo.
- Trước khi hoàn tất thay đổi giao diện, chạy build frontend và thử các màn hình cùng thao tác bị ảnh hưởng ở chiều rộng 320, 390, 768 và 1280 CSS px. Kiểm tra cả hộp thoại và trạng thái tải, rỗng hoặc lỗi nếu chúng bị ảnh hưởng. Báo rõ những kiểm tra chưa thực hiện được.
