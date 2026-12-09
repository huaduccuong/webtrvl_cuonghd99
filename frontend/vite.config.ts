import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import tailwindcss from '@tailwindcss/vite';

export default defineConfig({
  plugins: [react(), tailwindcss()],
  server: {
    port: 5173,
    // Khi chạy dev, mọi request /api được chuyển sang API C# ở cổng 5080.
    // Trình duyệt thấy frontend và API cùng một địa chỉ nên cookie đăng nhập hoạt động, không cần CORS.
    proxy: {
      '/api': { target: 'http://localhost:5080', changeOrigin: true },
    },
  },
});
