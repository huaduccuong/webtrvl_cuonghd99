import { isAxiosError } from 'axios';
import type { ErrorResponse } from '../types/api';

/** Lấy câu thông báo lỗi tiếng Việt từ API, hoặc câu mặc định. */
export function getErrorMessage(error: unknown, fallback = 'Có lỗi xảy ra, vui lòng thử lại'): string {
  if (isAxiosError<ErrorResponse>(error)) {
    if (error.response?.data?.message) return error.response.data.message;
    if (error.response?.status === 401) return 'Bạn cần đăng nhập để thực hiện thao tác này';
    if (error.response?.status === 403) return 'Bạn không có quyền thực hiện thao tác này';
    if (!error.response) return 'Không kết nối được tới máy chủ';
  }
  return fallback;
}
