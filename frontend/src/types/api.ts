// Kiểu dữ liệu dùng chung khi làm việc với API.

export interface PagedResult<T> {
  items: T[];
  total: number;
  page: number;
  pageSize: number;
}

/** API luôn trả lỗi dạng { status, message } */
export interface ErrorResponse {
  status: number;
  message: string;
}
