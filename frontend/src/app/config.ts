// Đọc cấu hình từ biến môi trường của Vite (file .env.*).
// Mặc định gọi API qua đường dẫn tương đối /api/v1: khi dev đi qua proxy của Vite,
// khi chạy thật đi qua nginx, nên không cần biết địa chỉ API.
export const config = {
  apiUrl: import.meta.env.VITE_API_URL ?? '/api/v1',
};
